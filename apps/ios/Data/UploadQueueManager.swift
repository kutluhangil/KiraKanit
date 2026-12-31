import Foundation
import KiraKanitCore
import Observation

public enum UploadJobState: String, Codable, Sendable {
    case pending
    case uploading
    case failed
    case completed
}

public struct UploadJob: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let reportId: String
    public let mediaId: String
    public let localFilename: String
    public let sha256: String
    public var ownerUserId: String?
    public var attemptCount: Int
    public var state: UploadJobState
    public var lastError: String?
    public var lastHttpStatus: Int?
    public var serverReceivedAt: Date?

    public init(
        id: String = UUID().uuidString,
        reportId: String,
        mediaId: String,
        localFilename: String,
        sha256: String,
        ownerUserId: String? = nil,
        attemptCount: Int = 0,
        state: UploadJobState = .pending,
        lastError: String? = nil,
        lastHttpStatus: Int? = nil,
        serverReceivedAt: Date? = nil
    ) {
        self.id = id
        self.reportId = reportId
        self.mediaId = mediaId
        self.localFilename = localFilename
        self.sha256 = sha256
        self.ownerUserId = ownerUserId
        self.attemptCount = attemptCount
        self.state = state
        self.lastError = lastError
        self.lastHttpStatus = lastHttpStatus
        self.serverReceivedAt = serverReceivedAt
    }
}

public protocol MediaUploadTransport: Sendable {
    func upload(job: UploadJob) async throws -> Date
}

@MainActor
@Observable
public final class UploadQueueManager {
    public static let maxAttempts = 5

    public var jobs: [UploadJob] = []
    public var wifiOnly: Bool = true
    public private(set) var isProcessing: Bool = false
    private let stateURL: URL?

    public init(stateURL: URL? = nil) {
        self.stateURL = stateURL
        if let url = stateURL, FileManager.default.fileExists(atPath: url.path) {
            if let data = try? Data(contentsOf: url),
               var decoded = try? JSONDecoder().decode([UploadJob].self, from: data) {
                // Recover jobs interrupted mid-upload by app termination/crash
                for idx in decoded.indices where decoded[idx].state == .uploading {
                    decoded[idx].state = .pending
                }
                self.jobs = decoded
                persist()
            } else {
                // Preserve corrupt queue file rather than silently discarding evidence
                let backup = url.deletingLastPathComponent().appendingPathComponent(
                    "kirakanit-upload-queue-corrupt-\(Int(Date().timeIntervalSince1970)).json"
                )
                try? FileManager.default.copyItem(at: url, to: backup)
                self.jobs = []
            }
        }
    }

    public func enqueue(reportId: String, media: MediaRecord, ownerUserId: String? = nil) {
        guard !media.localFilename.isEmpty else { return }
        if let existingIdx = jobs.firstIndex(where: { $0.mediaId == media.id }) {
            if jobs[existingIdx].state == .failed {
                jobs[existingIdx].state = .pending
                jobs[existingIdx].attemptCount = 0
                jobs[existingIdx].lastError = nil
                persist()
            }
            return
        }
        jobs.append(
            UploadJob(
                reportId: reportId,
                mediaId: media.id,
                localFilename: media.localFilename,
                sha256: media.sha256,
                ownerUserId: ownerUserId
            )
        )
        persist()
    }

    public func removeJobs(forMediaId mediaId: String) {
        let before = jobs.count
        jobs.removeAll { $0.mediaId == mediaId }
        if jobs.count != before { persist() }
    }

    public func removeJobs(forReportId reportId: String) {
        let before = jobs.count
        jobs.removeAll { $0.reportId == reportId }
        if jobs.count != before { persist() }
    }

    /// Processes pending and previously failed jobs without re-uploading completed ones.
    /// Uses stable job IDs and a re-entrancy lock so concurrent clearAll()/enqueue() never crashes.
    public func processQueue(
        using transport: MediaUploadTransport,
        currentUserId: String? = nil,
        onCompleted: ((UploadJob, Date) -> Void)? = nil
    ) async {
        guard !isProcessing else { return }
        isProcessing = true
        defer { isProcessing = false }

        let targetIds = jobs
            .filter { job in
                (job.state == .pending || job.state == .failed) &&
                job.attemptCount < Self.maxAttempts &&
                (job.ownerUserId == nil || currentUserId == nil || job.ownerUserId == currentUserId)
            }
            .map(\.id)

        for jobId in targetIds {
            guard let idx = jobs.firstIndex(where: { $0.id == jobId }) else { continue }
            guard jobs[idx].state == .pending || jobs[idx].state == .failed else { continue }

            jobs[idx].state = .uploading
            jobs[idx].attemptCount += 1
            let snapshot = jobs[idx]
            persist()

            do {
                let serverTime = try await transport.upload(job: snapshot)
                guard let doneIdx = jobs.firstIndex(where: { $0.id == jobId }) else { continue }
                jobs[doneIdx].state = .completed
                jobs[doneIdx].serverReceivedAt = serverTime
                jobs[doneIdx].lastError = nil
                jobs[doneIdx].lastHttpStatus = nil
                let completedJob = jobs[doneIdx]
                persist()
                onCompleted?(completedJob, serverTime)
            } catch {
                guard let failIdx = jobs.firstIndex(where: { $0.id == jobId }) else { continue }
                jobs[failIdx].state = .failed
                jobs[failIdx].lastError = error.localizedDescription
                if case let ServerClientError.httpFailure(code, _) = error {
                    jobs[failIdx].lastHttpStatus = code
                }
                if isPermanentError(error) {
                    jobs[failIdx].attemptCount = Self.maxAttempts
                }
                persist()
            }
        }
    }

    public func hasIncompleteJobs(forReportId reportId: String) -> Bool {
        jobs.contains { $0.reportId == reportId && $0.state != .completed }
    }

    public func clearAll() {
        jobs = []
        if let url = stateURL {
            try? FileManager.default.removeItem(at: url)
        }
    }

    public var pendingCount: Int {
        jobs.filter { $0.state != .completed }.count
    }

    private func isPermanentError(_ error: Error) -> Bool {
        if let srvErr = error as? ServerClientError {
            switch srvErr {
            case .missingLocalFile, .notSignedIn, .demoReportNotSyncable:
                return true
            case .httpFailure(let code, _):
                return [400, 401, 403, 404, 409, 413, 415, 422].contains(code)
            case .incompleteUploads, .missingMedia:
                return false
            }
        }
        return false
    }

    private func persist() {
        guard let url = stateURL, let data = try? JSONEncoder().encode(jobs) else { return }
        try? data.write(to: url, options: [.atomic, .completeFileProtectionUnlessOpen])
    }
}
