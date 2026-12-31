import CryptoKit
import Foundation
import KiraKanitCore
import Observation
import Security

public struct KiraKanitServerConfig: Sendable {
    public static let defaultBaseURLString = "https://kirakanit.kutluhangil.dev"
    public let baseURL: URL

    public init(baseURL: URL) {
        self.baseURL = baseURL
    }

    public static func current() -> KiraKanitServerConfig {
        let env = ProcessInfo.processInfo.environment
        let info = Bundle.main.infoDictionary
        let raw = env["KIRAKANIT_API_BASE_URL"]
            ?? (info?["KIRAKANIT_API_BASE_URL"] as? String)
            ?? defaultBaseURLString
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if let parsed = URL(string: trimmed), parsed.scheme?.lowercased() == "https" {
            return KiraKanitServerConfig(baseURL: parsed)
        }
        var comps = URLComponents()
        comps.scheme = "https"
        comps.host = "kirakanit.kutluhangil.dev"
        let fallback = comps.url ?? URL(fileURLWithPath: "/")
        return KiraKanitServerConfig(baseURL: fallback)
    }
}

public struct CloudSession: Codable, Equatable, Sendable {
    public let accessToken: String
    public let userId: String
    public let email: String

    public init(accessToken: String, userId: String, email: String) {
        self.accessToken = accessToken
        self.userId = userId
        self.email = email
    }
}

public enum KeychainSessionStore {
    private static let service = "dev.kutluhangil.kirakanit.auth"
    private static let account = "server-session-v1"
    private static let launchedBeforeKey = "dev.kutluhangil.kirakanit.hasLaunchedBefore"

    /// Ensures Keychain items left over from a prior uninstall do not silently re-authenticate on a clean install.
    public static func clearIfCleanInstall() {
        let defaults = UserDefaults.standard
        if !defaults.bool(forKey: launchedBeforeKey) {
            clear()
            defaults.set(true, forKey: launchedBeforeKey)
        }
    }

    @discardableResult
    public static func save(_ session: CloudSession) -> Bool {
        guard let data = try? JSONEncoder().encode(session) else { return false }
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ]
        SecItemDelete(query as CFDictionary)
        var attrs = query
        attrs[kSecValueData] = data
        attrs[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        let status = SecItemAdd(attrs as CFDictionary, nil)
        return status == errSecSuccess
    }

    public static func load() -> CloudSession? {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account,
            kSecReturnData: true,
            kSecMatchLimit: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data else { return nil }
        return try? JSONDecoder().decode(CloudSession.self, from: data)
    }

    public static func clear() {
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ]
        SecItemDelete(query as CFDictionary)
    }
}

public enum ServerClientError: Error, LocalizedError {
    case notSignedIn
    case missingLocalFile
    case demoReportNotSyncable
    case incompleteUploads(failedCount: Int)
    case httpFailure(statusCode: Int, message: String)
    case missingMedia(ids: [String])

    public var errorDescription: String? {
        switch self {
        case .notSignedIn:
            return L.errorNotSignedIn
        case .missingLocalFile:
            return L.errorMissingFile
        case .demoReportNotSyncable:
            return L.errorDemoShare
        case .incompleteUploads(let count):
            return L.errorIncompleteUploads(count)
        case .httpFailure(let code, let msg):
            if code == 401 {
                return L.errorSessionExpired
            }
            return msg.isEmpty ? L.errorServer(code) : msg
        case .missingMedia(let ids):
            return L.errorIncompleteUploads(ids.count)
        }
    }
}

public enum EmailValidation {
    public static func isValid(_ raw: String) -> Bool {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count <= 254, !trimmed.contains(" ") else { return false }
        let parts = trimmed.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, parts[1].contains(".") else { return false }
        let domainParts = parts[1].split(separator: ".", omittingEmptySubsequences: false)
        return domainParts.allSatisfy { !$0.isEmpty } && (domainParts.last?.count ?? 0) >= 2
    }
}

public enum AppleNonceHelper {
    public static func randomNonceString(length: Int = 32) -> String {
        var bytes = [UInt8](repeating: 0, count: length)
        _ = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        return bytes.map { String(format: "%02x", $0) }.joined()
    }

    public static func sha256(_ input: String) -> String {
        let digest = SHA256.hash(data: Data(input.utf8))
        return digest.map { String(format: "%02x", $0) }.joined()
    }
}

private struct AuthResponse: Decodable {
    struct UserPayload: Decodable {
        let id: String
        let email: String
    }
    let access_token: String
    let user: UserPayload
}

private struct ErrorBody: Decodable {
    let error: String?
    let missing_media: [String]?
}

@MainActor
@Observable
public final class CloudAuthManager {
    public var session: CloudSession?
    public var isBusy = false
    public var statusMessage: String?

    public var isSignedIn: Bool { session != nil }

    private static let apiSession: URLSession = {
        let cfg = URLSessionConfiguration.default
        cfg.timeoutIntervalForRequest = 30
        cfg.timeoutIntervalForResource = 60
        cfg.waitsForConnectivity = false
        return URLSession(configuration: cfg)
    }()

    public init(checkCleanInstall: Bool = true) {
        if checkCleanInstall {
            KeychainSessionStore.clearIfCleanInstall()
        }
        self.session = KeychainSessionStore.load()
    }

    public func handleUnauthorized() {
        session = nil
        KeychainSessionStore.clear()
        statusMessage = L.errorSessionExpired
    }

    @discardableResult
    public func sendEmailOtp(email: String) async -> Bool {
        let cleaned = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard EmailValidation.isValid(cleaned) else {
            statusMessage = L.errorEmailInvalid
            return false
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let config = KiraKanitServerConfig.current()
            var req = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/auth/otp"))
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: ["email": cleaned])
            let (data, response) = try await Self.apiSession.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? ""
                throw ServerClientError.httpFailure(statusCode: code, message: msg)
            }
            statusMessage = L.authCodeSent
            return true
        } catch {
            statusMessage = error.localizedDescription
            return false
        }
    }

    @discardableResult
    public func verifyEmailOtp(email: String, code: String) async -> Bool {
        let cleaned = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        guard EmailValidation.isValid(cleaned), trimmedCode.count == 6 else {
            statusMessage = L.errorCodeRequired
            return false
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let config = KiraKanitServerConfig.current()
            var req = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/auth/verify"))
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: [
                "email": cleaned,
                "code": trimmedCode
            ])
            let (data, response) = try await Self.apiSession.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? ""
                throw ServerClientError.httpFailure(statusCode: status, message: msg)
            }
            let decoded = try JSONDecoder().decode(AuthResponse.self, from: data)
            let newSession = CloudSession(
                accessToken: decoded.access_token,
                userId: decoded.user.id,
                email: decoded.user.email
            )
            session = newSession
            KeychainSessionStore.save(newSession)
            statusMessage = L.authSignedIn(newSession.email)
            return true
        } catch {
            statusMessage = error.localizedDescription
            return false
        }
    }

    @discardableResult
    public func signInWithApple(idToken: String, rawNonce: String?, authorizationCode: String?) async -> Bool {
        isBusy = true
        defer { isBusy = false }
        do {
            let config = KiraKanitServerConfig.current()
            var req = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/auth/apple"))
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            var payload: [String: Any] = ["id_token": idToken]
            if let rawNonce { payload["nonce"] = rawNonce }
            if let authorizationCode { payload["authorization_code"] = authorizationCode }
            req.httpBody = try JSONSerialization.data(withJSONObject: payload)
            let (data, response) = try await Self.apiSession.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? ""
                throw ServerClientError.httpFailure(statusCode: status, message: msg)
            }
            let decoded = try JSONDecoder().decode(AuthResponse.self, from: data)
            let newSession = CloudSession(
                accessToken: decoded.access_token,
                userId: decoded.user.id,
                email: decoded.user.email
            )
            session = newSession
            KeychainSessionStore.save(newSession)
            statusMessage = L.authSignedInApple
            return true
        } catch {
            statusMessage = error.localizedDescription
            return false
        }
    }

    public func signOut() async {
        let token = session?.accessToken
        session = nil
        KeychainSessionStore.clear()
        statusMessage = L.authSignedOut

        // Best-effort server-side session revocation
        if let token {
            let config = KiraKanitServerConfig.current()
            var req = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/auth/logout"))
            req.httpMethod = "POST"
            req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            _ = try? await Self.apiSession.data(for: req)
        }
    }

    /// Deletes cloud account and server media. Returns `false` if the user is signed in and
    /// server deletion fails (caller MUST NOT silently destroy local records when cloud deletion fails).
    public func deleteCloudAccount() async -> Bool {
        guard let current = session else {
            return true
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let config = KiraKanitServerConfig.current()
            var req = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/auth/delete"))
            req.httpMethod = "POST"
            req.setValue("Bearer \(current.accessToken)", forHTTPHeaderField: "Authorization")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let (data, response) = try await Self.apiSession.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                if status == 401 {
                    handleUnauthorized()
                }
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? ""
                throw ServerClientError.httpFailure(statusCode: status, message: msg)
            }
            session = nil
            KeychainSessionStore.clear()
            statusMessage = L.authAccountDeleted
            return true
        } catch {
            statusMessage = L.errorAccountDelete(error.localizedDescription)
            return false
        }
    }
}

private struct MediaUploadResponse: Decodable {
    let storage_path: String
    let sha256: String
    let received_at_server: String
}

public struct ServerMediaTransport: MediaUploadTransport {
    public let config: KiraKanitServerConfig
    public let accessToken: String
    public let mediaDirectoryURL: URL
    public let wifiOnly: Bool

    public init(
        config: KiraKanitServerConfig = .current(),
        accessToken: String,
        mediaDirectoryURL: URL,
        wifiOnly: Bool = false
    ) {
        self.config = config
        self.accessToken = accessToken
        self.mediaDirectoryURL = mediaDirectoryURL
        self.wifiOnly = wifiOnly
    }

    public func upload(job: UploadJob) async throws -> Date {
        let localURL = mediaDirectoryURL.appendingPathComponent(job.localFilename)
        guard FileManager.default.fileExists(atPath: localURL.path) else {
            throw ServerClientError.missingLocalFile
        }
        let endpoint = config.baseURL.appendingPathComponent("api/v1/media/upload")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.allowsExpensiveNetworkAccess = !wifiOnly
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(job.reportId, forHTTPHeaderField: "x-kirakanit-report-id")
        request.setValue(job.localFilename, forHTTPHeaderField: "x-kirakanit-filename")
        request.setValue(job.sha256, forHTTPHeaderField: "x-kirakanit-sha256")
        request.setValue(
            job.localFilename.lowercased().hasSuffix(".mp4") ? "video/mp4" : "image/jpeg",
            forHTTPHeaderField: "Content-Type"
        )

        // Stream directly from disk to avoid loading 50 MB video files into RAM
        let (respData, response) = try await URLSession.shared.upload(for: request, fromFile: localURL)
        guard let http = response as? HTTPURLResponse else {
            throw ServerClientError.httpFailure(statusCode: 0, message: "")
        }
        guard (200...299).contains(http.statusCode) else {
            let msg = (try? JSONDecoder().decode(ErrorBody.self, from: respData))?.error ?? ""
            throw ServerClientError.httpFailure(statusCode: http.statusCode, message: msg)
        }
        if let decoded = try? JSONDecoder().decode(MediaUploadResponse.self, from: respData) {
            let iso = ISO8601DateFormatter()
            iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let d = iso.date(from: decoded.received_at_server) { return d }
            iso.formatOptions = [.withInternetDateTime]
            if let d = iso.date(from: decoded.received_at_server) { return d }
        }
        return Date()
    }
}

public struct ShareLinkResponse: Decodable, Sendable {
    public let share_url: String
    public let expires_at: String
    public let manifest_sha256: String
}

public struct RemoteReportStatusResponse: Decodable, Sendable {
    public struct RemoteApprovalItem: Decodable, Sendable {
        public let id: String
        public let decision: String
        public let note: String?
        public let verified_email: String
        public let party_name: String?
        public let ip_prefix: String
        public let manifest_sha256: String
        public let decided_at: String
    }

    public let report_id: String
    public let status: String
    public let locked_at: String?
    public let manifest_sha256: String?
    public let version: Int
    public let approvals: [RemoteApprovalItem]
}

public enum CloudSyncService {
    @MainActor
    public static func syncAndCreateShareLink(
        report: InspectionReport,
        store: KiraKanitStore,
        uploadQueue: UploadQueueManager,
        authManager: CloudAuthManager,
        session: CloudSession,
        recipientEmail: String?,
        recipientPartyId: String?
    ) async throws -> ShareLinkResponse {
        do {
            return try await syncAndCreateLink(
                report: report, store: store, uploadQueue: uploadQueue, authManager: authManager,
                session: session, recipientEmail: recipientEmail, recipientPartyId: recipientPartyId
            )
        } catch ServerClientError.missingMedia(let ids) {
            // Uploaded earlier under another account, or that account was deleted: send those files again.
            ids.forEach { uploadQueue.removeJobs(forMediaId: $0) }
            store.markMediaNotUploaded(reportId: report.id, mediaIds: Set(ids))
            return try await syncAndCreateLink(
                report: store.reports.first { $0.id == report.id } ?? report, store: store, uploadQueue: uploadQueue,
                authManager: authManager, session: session, recipientEmail: recipientEmail, recipientPartyId: recipientPartyId
            )
        }
    }

    @MainActor
    private static func syncAndCreateLink(
        report: InspectionReport,
        store: KiraKanitStore,
        uploadQueue: UploadQueueManager,
        authManager: CloudAuthManager,
        session: CloudSession,
        recipientEmail: String?,
        recipientPartyId: String?
    ) async throws -> ShareLinkResponse {
        guard UUID(uuidString: report.id) != nil else {
            throw ServerClientError.demoReportNotSyncable
        }

        let config = KiraKanitServerConfig.current()
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        // 1. Upload pending original media files with server SHA-256 verification (allow cellular for user-initiated share)
        let transport = ServerMediaTransport(
            config: config,
            accessToken: session.accessToken,
            mediaDirectoryURL: store.mediaDirectoryURL,
            wifiOnly: false
        )
        for room in report.rooms {
            for media in room.media where !media.uploaded && !media.localFilename.isEmpty {
                uploadQueue.enqueue(reportId: report.id, media: media, ownerUserId: session.userId)
            }
        }
        await uploadQueue.processQueue(using: transport, currentUserId: session.userId) { job, serverDate in
            store.markMediaUploaded(reportId: job.reportId, mediaId: job.mediaId, serverReceivedAt: serverDate)
        }

        if uploadQueue.jobs.contains(where: { $0.reportId == report.id && $0.lastHttpStatus == 401 }) {
            authManager.handleUnauthorized()
            throw ServerClientError.httpFailure(statusCode: 401, message: "")
        }

        let latest = store.reports.first(where: { $0.id == report.id }) ?? report
        let unuploadedCount = latest.rooms.flatMap(\.media).filter { !$0.localFilename.isEmpty && !$0.uploaded }.count
        if unuploadedCount > 0 {
            throw ServerClientError.incompleteUploads(failedCount: unuploadedCount)
        }

        let manifest = latest.computeCurrentManifest()

        // 2. Sync full report payload in one atomic server transaction
        let syncPayload: [String: Any] = [
            "property": [
                "id": latest.propertyId,
                "label": latest.propertyLabel,
                "address_text": latest.addressText,
                "city": latest.city,
                "floor_unit": latest.floorUnit
            ],
            "report": [
                "id": latest.id,
                "kind": latest.kind.rawValue,
                "based_on": latest.basedOnReportId as Any,
                "version": latest.version,
                "status": latest.status.rawValue,
                "manifest_sha256": manifest,
                "key_count": latest.keyCount,
                "fixtures": latest.fixtures,
                "tr_details": latest.turkeyDetails.toDictionary()
            ],
            "parties": latest.parties.map { p -> [String: Any] in
                [
                    "id": p.id,
                    "name": p.name,
                    "role": p.role.rawValue,
                    "contact_hint": p.contactHint
                ]
            },
            "rooms": latest.rooms.map { rm -> [String: Any] in
                let roomMediaIds = Set(rm.media.map(\.id))
                return [
                    "id": rm.id,
                    "name": rm.name,
                    "sort": rm.sort,
                    "media": rm.media.map { m -> [String: Any] in
                        var dict: [String: Any] = [
                            "id": m.id,
                            "step_key": m.stepKey,
                            "kind": m.kind,
                            "local_filename": m.localFilename,
                            "sha256": m.sha256,
                            "captured_at_device": iso.string(from: m.capturedAtDevice),
                            "width": m.width,
                            "height": m.height
                        ]
                        if let srv = m.receivedAtServer {
                            dict["received_at_server"] = iso.string(from: srv)
                        }
                        return dict
                    },
                    "damages": rm.damages.filter { roomMediaIds.contains($0.mediaId) }.map { d -> [String: Any] in
                        [
                            "id": d.id,
                            "media_id": d.mediaId,
                            "shape": [
                                "centerX": d.circle.centerX,
                                "centerY": d.circle.centerY,
                                "radius": d.circle.radius
                            ],
                            "note": d.note,
                            "severity": d.severity.rawValue,
                            "existed_at_move_in": d.existedAtMoveIn
                        ]
                    }
                ]
            },
            "meters": latest.meters.map { m -> [String: Any] in
                var dict: [String: Any] = [
                    "id": m.id,
                    "kind": m.kind.rawValue,
                    "value": m.value,
                    "subscriber_no": m.subscriberNo
                ]
                if let mid = m.mediaId { dict["media_id"] = mid }
                return dict
            }
        ]
        let syncBody = try JSONSerialization.data(withJSONObject: syncPayload)
        do {
            try await postJson(
                url: config.baseURL.appendingPathComponent("api/v1/reports/sync"),
                body: syncBody,
                accessToken: session.accessToken
            )
        } catch let ServerClientError.httpFailure(code, _) where code == 401 {
            authManager.handleUnauthorized()
            throw ServerClientError.httpFailure(statusCode: 401, message: "")
        }

        // 3. Create 7-day counterparty invite link
        var shareDict: [String: Any] = [
            "report_id": latest.id,
            "manifest_sha256": manifest
        ]
        if let recipientPartyId { shareDict["party_id"] = recipientPartyId }
        if let email = recipientEmail?.trimmingCharacters(in: .whitespacesAndNewlines), EmailValidation.isValid(email) {
            shareDict["recipient_email"] = email.lowercased()
        }
        let shareBody = try JSONSerialization.data(withJSONObject: shareDict)
        let shareRespData: Data
        do {
            shareRespData = try await postJson(
                url: config.baseURL.appendingPathComponent("api/v1/reports/share"),
                body: shareBody,
                accessToken: session.accessToken
            )
        } catch let ServerClientError.httpFailure(code, _) where code == 401 {
            authManager.handleUnauthorized()
            throw ServerClientError.httpFailure(statusCode: 401, message: "")
        }
        let decoded = try JSONDecoder().decode(ShareLinkResponse.self, from: shareRespData)
        store.markReportSent(reportId: latest.id, manifestSha256: decoded.manifest_sha256, sentContent: latest.contentFingerprint())
        return decoded
    }

    @MainActor
    public static func refreshReportStatus(
        reportId: String,
        store: KiraKanitStore,
        authManager: CloudAuthManager,
        session: CloudSession
    ) async throws -> Bool {
        let config = KiraKanitServerConfig.current()
        let url = config.baseURL.appendingPathComponent("api/v1/reports/\(reportId)/status")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.timeoutInterval = 30
        req.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            if code == 401 {
                authManager.handleUnauthorized()
            }
            let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error ?? ""
            throw ServerClientError.httpFailure(statusCode: code, message: msg)
        }
        let decoded = try JSONDecoder().decode(RemoteReportStatusResponse.self, from: data)
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoSimple = ISO8601DateFormatter()
        isoSimple.formatOptions = [.withInternetDateTime]

        let mappedStatus = ReportStatus(rawValue: decoded.status) ?? .sent
        let lockedDate = decoded.locked_at.flatMap { iso.date(from: $0) ?? isoSimple.date(from: $0) }
        let mappedApprovals = decoded.approvals.map { item in
            ApprovalRecord(
                id: item.id,
                partyName: item.party_name.flatMap { $0.isEmpty ? nil : $0 } ?? item.verified_email,
                decision: item.decision,
                note: item.note,
                verifiedEmail: item.verified_email,
                ipPrefix: item.ip_prefix,
                manifestSha256: item.manifest_sha256,
                decidedAt: iso.date(from: item.decided_at) ?? isoSimple.date(from: item.decided_at) ?? Date()
            )
        }
        return store.applyRemoteStatus(
            reportId: reportId,
            status: mappedStatus,
            lockedAt: lockedDate,
            approvals: mappedApprovals
        )
    }

    public static func buildWhatsAppShareText(report: InspectionReport, shareURL: String) -> String {
        let shortHash = String((report.manifestSha256 ?? report.computeCurrentManifest()).prefix(12))
        return L.shareMessage(report.kind.label, report.propertyLabel, shortHash, shareURL)
    }

    @discardableResult
    private static func postJson(url: URL, body: Data, accessToken: String) async throws -> Data {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.timeoutInterval = 30
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let body = try? JSONDecoder().decode(ErrorBody.self, from: data)
            if let missing = body?.missing_media { throw ServerClientError.missingMedia(ids: missing) }
            throw ServerClientError.httpFailure(statusCode: code, message: body?.error ?? "")
        }
        return data
    }
}
