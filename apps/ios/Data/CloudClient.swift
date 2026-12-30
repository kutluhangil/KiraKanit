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
        let url = URL(string: raw.trimmingCharacters(in: .whitespacesAndNewlines))
            ?? URL(string: defaultBaseURLString)!
        return KiraKanitServerConfig(baseURL: url)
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

    public static func save(_ session: CloudSession) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        let query: [CFString: Any] = [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ]
        SecItemDelete(query as CFDictionary)
        var attrs = query
        attrs[kSecValueData] = data
        attrs[kSecAttrAccessible] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(attrs as CFDictionary, nil)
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
    case httpFailure(statusCode: Int, message: String)

    public var errorDescription: String? {
        switch self {
        case .notSignedIn: return "Web onay paylaşımı için Ayarlar'dan e-posta kodu veya Apple ile giriş yapın."
        case .missingLocalFile: return "Yerel medya dosyası bulunamadı."
        case .demoReportNotSyncable: return "Örnek tutanak yalnızca önizleme içindir; gerçek paylaşım için kendi mülkünüzü ekleyin."
        case .httpFailure(let code, let msg): return "Sunucu hatası (\(code)): \(msg)"
        }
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
}

@MainActor
@Observable
public final class CloudAuthManager {
    public var session: CloudSession?
    public var isBusy = false
    public var statusMessage: String?

    public var isSignedIn: Bool { session != nil }

    public init() {
        self.session = KeychainSessionStore.load()
    }

    public func sendEmailOtp(email: String) async {
        let cleaned = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard cleaned.contains("@") else {
            statusMessage = "Geçerli bir e-posta adresi girin."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            let config = KiraKanitServerConfig.current()
            var req = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/auth/otp"))
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: ["email": cleaned])
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
                    ?? String(data: data, encoding: .utf8) ?? ""
                throw ServerClientError.httpFailure(statusCode: code, message: msg)
            }
            statusMessage = "Tek kullanımlık giriş kodu e-postanıza gönderildi."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    public func verifyEmailOtp(email: String, code: String) async {
        let cleaned = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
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
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
                    ?? String(data: data, encoding: .utf8) ?? ""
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
            statusMessage = "Giriş yapıldı: \(newSession.email)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    public func signInWithApple(idToken: String) async {
        isBusy = true
        defer { isBusy = false }
        do {
            let config = KiraKanitServerConfig.current()
            var req = URLRequest(url: config.baseURL.appendingPathComponent("api/v1/auth/apple"))
            req.httpMethod = "POST"
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: ["id_token": idToken])
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
                    ?? String(data: data, encoding: .utf8) ?? ""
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
            statusMessage = "Apple ile giriş yapıldı."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    public func signOut() {
        session = nil
        KeychainSessionStore.clear()
        statusMessage = "Oturum kapatıldı."
    }

    public func deleteCloudAccount() async -> Bool {
        guard let current = session else {
            signOut()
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
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
                    ?? String(data: data, encoding: .utf8) ?? ""
                throw ServerClientError.httpFailure(statusCode: status, message: msg)
            }
            signOut()
            statusMessage = "Sunucu hesabı ve tüm kayıtlar kalıcı olarak silindi."
            return true
        } catch {
            statusMessage = error.localizedDescription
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

    public init(
        config: KiraKanitServerConfig = .current(),
        accessToken: String,
        mediaDirectoryURL: URL
    ) {
        self.config = config
        self.accessToken = accessToken
        self.mediaDirectoryURL = mediaDirectoryURL
    }

    public func upload(job: UploadJob) async throws -> Date {
        let localURL = mediaDirectoryURL.appendingPathComponent(job.localFilename)
        guard FileManager.default.fileExists(atPath: localURL.path) else {
            throw ServerClientError.missingLocalFile
        }
        let rawData = try Data(contentsOf: localURL)
        let endpoint = config.baseURL.appendingPathComponent("api/v1/media/upload")

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(job.reportId, forHTTPHeaderField: "x-kirakanit-report-id")
        request.setValue(job.localFilename, forHTTPHeaderField: "x-kirakanit-filename")
        request.setValue(job.sha256, forHTTPHeaderField: "x-kirakanit-sha256")
        request.setValue(job.localFilename.hasSuffix(".mp4") ? "video/mp4" : "image/jpeg", forHTTPHeaderField: "Content-Type")

        let (respData, response) = try await URLSession.shared.upload(for: request, from: rawData)
        guard let http = response as? HTTPURLResponse else {
            throw ServerClientError.httpFailure(statusCode: 0, message: "Geçersiz HTTP yanıtı")
        }
        guard (200...299).contains(http.statusCode) else {
            let msg = (try? JSONDecoder().decode(ErrorBody.self, from: respData))?.error
                ?? String(data: respData, encoding: .utf8) ?? ""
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
        session: CloudSession,
        recipientEmail: String?
    ) async throws -> ShareLinkResponse {
        guard UUID(uuidString: report.id) != nil else {
            throw ServerClientError.demoReportNotSyncable
        }

        let config = KiraKanitServerConfig.current()
        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        // 1. Upload pending original media files with server SHA-256 verification
        let transport = ServerMediaTransport(
            config: config,
            accessToken: session.accessToken,
            mediaDirectoryURL: store.mediaDirectoryURL
        )
        for room in report.rooms {
            for media in room.media where !media.uploaded && !media.localFilename.isEmpty {
                uploadQueue.enqueue(reportId: report.id, media: media)
            }
        }
        await uploadQueue.processQueue(using: transport) { job, serverDate in
            store.markMediaUploaded(reportId: job.reportId, mediaId: job.mediaId, serverReceivedAt: serverDate)
        }

        let latest = store.reports.first(where: { $0.id == report.id }) ?? report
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
                [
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
                    "damages": rm.damages.map { d -> [String: Any] in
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
                [
                    "id": m.id,
                    "kind": m.kind.rawValue,
                    "value": m.value,
                    "subscriber_no": m.subscriberNo
                ]
            }
        ]
        let syncBody = try JSONSerialization.data(withJSONObject: syncPayload)
        try await postJson(
            url: config.baseURL.appendingPathComponent("api/v1/reports/sync"),
            body: syncBody,
            accessToken: session.accessToken
        )

        // 3. Create 7-day counterparty invite link
        let counterpartyId = latest.parties.first(where: { $0.role != .tenant })?.id
        var shareDict: [String: Any] = [
            "report_id": latest.id,
            "manifest_sha256": manifest
        ]
        if let counterpartyId { shareDict["party_id"] = counterpartyId }
        if let email = recipientEmail?.trimmingCharacters(in: .whitespacesAndNewlines), email.contains("@") {
            shareDict["recipient_email"] = email
        }
        let shareBody = try JSONSerialization.data(withJSONObject: shareDict)
        let shareRespData = try await postJson(
            url: config.baseURL.appendingPathComponent("api/v1/reports/share"),
            body: shareBody,
            accessToken: session.accessToken
        )
        return try JSONDecoder().decode(ShareLinkResponse.self, from: shareRespData)
    }

    @MainActor
    public static func refreshReportStatus(
        reportId: String,
        store: KiraKanitStore,
        session: CloudSession
    ) async throws -> RemoteReportStatusResponse {
        let config = KiraKanitServerConfig.current()
        let url = config.baseURL.appendingPathComponent("api/v1/reports/\(reportId)/status")
        var req = URLRequest(url: url)
        req.httpMethod = "GET"
        req.setValue("Bearer \(session.accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
                ?? String(data: data, encoding: .utf8) ?? ""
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
                partyName: item.verified_email,
                decision: item.decision,
                note: item.note,
                verifiedEmail: item.verified_email,
                ipPrefix: item.ip_prefix,
                manifestSha256: item.manifest_sha256,
                decidedAt: iso.date(from: item.decided_at) ?? isoSimple.date(from: item.decided_at) ?? Date()
            )
        }
        store.applyRemoteStatus(
            reportId: reportId,
            status: mappedStatus,
            lockedAt: lockedDate,
            approvals: mappedApprovals
        )
        return decoded
    }

    public static func buildWhatsAppShareText(report: InspectionReport, shareURL: String) -> String {
        let shortHash = String((report.manifestSha256 ?? report.computeCurrentManifest()).prefix(12))
        return """
        KiraKanıt · \(report.kind.labelTR) (v\(report.version))
        Mülk: \(report.propertyLabel) (\(report.city))
        Parmak izi: #\(shortHash)
        Uygulama indirmeden inceleyip onaylamak için: \(shareURL)
        """
    }

    @discardableResult
    private static func postJson(url: URL, body: Data, accessToken: String) async throws -> Data {
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.httpBody = body
        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let msg = (try? JSONDecoder().decode(ErrorBody.self, from: data))?.error
                ?? String(data: data, encoding: .utf8) ?? ""
            throw ServerClientError.httpFailure(statusCode: code, message: msg)
        }
        return data
    }
}
