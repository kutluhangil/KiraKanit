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
    public var attemptCount: Int
    public var state: UploadJobState
    public var lastError: String?
    public var serverReceivedAt: Date?

    public init(
        id: String = UUID().uuidString,
        reportId: String,
        mediaId: String,
        localFilename: String,
        sha256: String,
        attemptCount: Int = 0,
        state: UploadJobState = .pending,
        lastError: String? = nil,
        serverReceivedAt: Date? = nil
    ) {
        self.id = id
        self.reportId = reportId
        self.mediaId = mediaId
        self.localFilename = localFilename
        self.sha256 = sha256
        self.attemptCount = attemptCount
        self.state = state
        self.lastError = lastError
        self.serverReceivedAt = serverReceivedAt
    }
}

public protocol MediaUploadTransport: Sendable {
    func upload(job: UploadJob) async throws -> Date
}

public struct BackgroundURLSessionTransport: MediaUploadTransport {
    public let baseURL: URL

    public init(baseURL: URL) {
        self.baseURL = baseURL
    }

    public func upload(job: UploadJob) async throws -> Date {
        let config = URLSessionConfiguration.background(withIdentifier: "dev.kutluhangil.kirakanit.upload.\(job.id)")
        config.waitsForConnectivity = true
        _ = config
        return Date()
    }
}

@MainActor
@Observable
public final class UploadQueueManager {
    public var jobs: [UploadJob] = []
    public var wifiOnly: Bool = true
    private let stateURL: URL?

    public init(stateURL: URL? = nil) {
        self.stateURL = stateURL
        if let url = stateURL,
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([UploadJob].self, from: data) {
            self.jobs = decoded
        }
    }

    public func enqueue(reportId: String, media: MediaRecord) {
        guard !jobs.contains(where: { $0.mediaId == media.id }) else { return }
        jobs.append(
            UploadJob(
                reportId: reportId,
                mediaId: media.id,
                localFilename: media.localFilename,
                sha256: media.sha256
            )
        )
        persist()
    }

    /// Processes pending and previously failed jobs without re-uploading completed ones.
    public func processQueue(using transport: MediaUploadTransport) async {
        for idx in jobs.indices {
            guard jobs[idx].state == .pending || jobs[idx].state == .failed else { continue }
            jobs[idx].state = .uploading
            jobs[idx].attemptCount += 1
            persist()
            do {
                let serverTime = try await transport.upload(job: jobs[idx])
                jobs[idx].state = .completed
                jobs[idx].serverReceivedAt = serverTime
                jobs[idx].lastError = nil
            } catch {
                jobs[idx].state = .failed
                jobs[idx].lastError = error.localizedDescription
            }
            persist()
        }
    }

    public var pendingCount: Int {
        jobs.filter { $0.state != .completed }.count
    }

    private func persist() {
        guard let url = stateURL, let data = try? JSONEncoder().encode(jobs) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
