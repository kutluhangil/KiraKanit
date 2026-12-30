import Foundation
import KiraKanitCore
import Observation
import Security

public struct SupabaseConfig: Sendable {
    public let projectURL: URL
    public let anonKey: String

    public init?(projectURLString: String?, anonKey: String?) {
        guard let urlStr = projectURLString?.trimmingCharacters(in: .whitespacesAndNewlines),
              !urlStr.isEmpty,
              !urlStr.hasPrefix("$("),
              let url = URL(string: urlStr),
              let key = anonKey?.trimmingCharacters(in: .whitespacesAndNewlines),
              !key.isEmpty,
              !key.hasPrefix("$(")
        else { return nil }
        self.projectURL = url
        self.anonKey = key
    }

    public static func fromEnvironment() -> SupabaseConfig? {
        let env = ProcessInfo.processInfo.environment
        let info = Bundle.main.infoDictionary
        let urlStr = env["SUPABASE_URL"] ?? (info?["SUPABASE_URL"] as? String)
        let key = env["SUPABASE_ANON_KEY"] ?? (info?["SUPABASE_ANON_KEY"] as? String)
        return SupabaseConfig(projectURLString: urlStr, anonKey: key)
    }
}

public struct SupabaseSession: Codable, Equatable, Sendable {
    public let accessToken: String
    public let refreshToken: String
    public let userId: String
    public let email: String

    public init(accessToken: String, refreshToken: String, userId: String, email: String) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        self.userId = userId
        self.email = email
    }
}

public enum KeychainSessionStore {
    private static let service = "dev.kutluhangil.kirakanit.auth"
    private static let account = "supabase-session-v1"

    public static func save(_ session: SupabaseSession) {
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

    public static func load() -> SupabaseSession? {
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
        return try? JSONDecoder().decode(SupabaseSession.self, from: data)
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

public enum SupabaseClientError: Error, LocalizedError {
    case notConfigured
    case notSignedIn
    case missingLocalFile
    case demoReportNotSyncable
    case httpFailure(statusCode: Int, message: String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured: return "Bulut bağlantısı yapılandırılmadı; kayıt yalnız cihazda tutuluyor."
        case .notSignedIn: return "Bulut paylaşımı için Ayarlar'dan e-posta kodu veya Apple ile giriş yapın."
        case .missingLocalFile: return "Yerel medya dosyası bulunamadı."
        case .demoReportNotSyncable: return "Örnek tutanak yalnızca önizleme içindir; gerçek paylaşım için kendi mülkünüzü ekleyin."
        case .httpFailure(let code, let msg): return "Sunucu hatası (\(code)): \(msg)"
        }
    }
}

private struct AuthTokenResponse: Decodable {
    struct AuthUser: Decodable {
        let id: String
        let email: String?
    }
    let access_token: String
    let refresh_token: String?
    let user: AuthUser
}

@MainActor
@Observable
public final class SupabaseAuthManager {
    public var session: SupabaseSession?
    public var isBusy = false
    public var statusMessage: String?

    public var isSignedIn: Bool { session != nil }
    public var isConfigured: Bool { SupabaseConfig.fromEnvironment() != nil }

    public init() {
        self.session = KeychainSessionStore.load()
    }

    public func sendEmailOtp(email: String) async {
        guard let config = SupabaseConfig.fromEnvironment() else {
            statusMessage = SupabaseClientError.notConfigured.localizedDescription
            return
        }
        let cleaned = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard cleaned.contains("@") else {
            statusMessage = "Geçerli bir e-posta adresi girin."
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            var req = URLRequest(url: config.projectURL.appendingPathComponent("auth/v1/otp"))
            req.httpMethod = "POST"
            req.setValue(config.anonKey, forHTTPHeaderField: "apikey")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: [
                "email": cleaned,
                "create_user": true
            ])
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = String(data: data, encoding: .utf8) ?? ""
                throw SupabaseClientError.httpFailure(statusCode: code, message: msg)
            }
            statusMessage = "Tek kullanımlık giriş kodu e-postanıza gönderildi."
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    public func verifyEmailOtp(email: String, code: String) async {
        guard let config = SupabaseConfig.fromEnvironment() else {
            statusMessage = SupabaseClientError.notConfigured.localizedDescription
            return
        }
        let cleaned = email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let trimmedCode = code.trimmingCharacters(in: .whitespacesAndNewlines)
        isBusy = true
        defer { isBusy = false }
        do {
            var req = URLRequest(url: config.projectURL.appendingPathComponent("auth/v1/verify"))
            req.httpMethod = "POST"
            req.setValue(config.anonKey, forHTTPHeaderField: "apikey")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSONSerialization.data(withJSONObject: [
                "email": cleaned,
                "token": trimmedCode,
                "type": "email"
            ])
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = String(data: data, encoding: .utf8) ?? ""
                throw SupabaseClientError.httpFailure(statusCode: status, message: msg)
            }
            let decoded = try JSONDecoder().decode(AuthTokenResponse.self, from: data)
            let newSession = SupabaseSession(
                accessToken: decoded.access_token,
                refreshToken: decoded.refresh_token ?? "",
                userId: decoded.user.id,
                email: decoded.user.email ?? cleaned
            )
            session = newSession
            KeychainSessionStore.save(newSession)
            statusMessage = "Giriş yapıldı: \(newSession.email)"
        } catch {
            statusMessage = error.localizedDescription
        }
    }

    public func signInWithApple(idToken: String, nonce: String?) async {
        guard let config = SupabaseConfig.fromEnvironment() else {
            statusMessage = SupabaseClientError.notConfigured.localizedDescription
            return
        }
        isBusy = true
        defer { isBusy = false }
        do {
            var components = URLComponents(url: config.projectURL.appendingPathComponent("auth/v1/token"), resolvingAgainstBaseURL: false)!
            components.queryItems = [URLQueryItem(name: "grant_type", value: "id_token")]
            var req = URLRequest(url: components.url!)
            req.httpMethod = "POST"
            req.setValue(config.anonKey, forHTTPHeaderField: "apikey")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            var body: [String: Any] = ["provider": "apple", "id_token": idToken]
            if let nonce { body["nonce"] = nonce }
            req.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = String(data: data, encoding: .utf8) ?? ""
                throw SupabaseClientError.httpFailure(statusCode: status, message: msg)
            }
            let decoded = try JSONDecoder().decode(AuthTokenResponse.self, from: data)
            let newSession = SupabaseSession(
                accessToken: decoded.access_token,
                refreshToken: decoded.refresh_token ?? "",
                userId: decoded.user.id,
                email: decoded.user.email ?? "Apple hesabı"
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
        guard let config = SupabaseConfig.fromEnvironment(), let current = session else {
            signOut()
            return true
        }
        isBusy = true
        defer { isBusy = false }
        do {
            var req = URLRequest(url: config.projectURL.appendingPathComponent("functions/v1/account-delete"))
            req.httpMethod = "POST"
            req.setValue("Bearer \(current.accessToken)", forHTTPHeaderField: "Authorization")
            req.setValue(config.anonKey, forHTTPHeaderField: "apikey")
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            let (data, response) = try await URLSession.shared.data(for: req)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let status = (response as? HTTPURLResponse)?.statusCode ?? 0
                let msg = String(data: data, encoding: .utf8) ?? ""
                throw SupabaseClientError.httpFailure(statusCode: status, message: msg)
            }
            signOut()
            statusMessage = "Bulut hesabı ve tüm kayıtlar kalıcı olarak silindi."
            return true
        } catch {
            statusMessage = error.localizedDescription
            return false
        }
    }
}

public struct SupabaseStorageTransport: MediaUploadTransport {
    public let config: SupabaseConfig
    public let ownerId: String
    public let accessToken: String
    public let mediaDirectoryURL: URL

    public init(
        config: SupabaseConfig,
        ownerId: String,
        accessToken: String,
        mediaDirectoryURL: URL
    ) {
        self.config = config
        self.ownerId = ownerId
        self.accessToken = accessToken
        self.mediaDirectoryURL = mediaDirectoryURL
    }

    public func upload(job: UploadJob) async throws -> Date {
        let localURL = mediaDirectoryURL.appendingPathComponent(job.localFilename)
        guard FileManager.default.fileExists(atPath: localURL.path) else {
            throw SupabaseClientError.missingLocalFile
        }
        let rawData = try Data(contentsOf: localURL)
        let objectPath = "\(ownerId)/\(job.reportId)/\(job.localFilename)"
        let endpoint = config.projectURL
            .appendingPathComponent("storage/v1/object/report-media")
            .appendingPathComponent(objectPath)

        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(config.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("true", forHTTPHeaderField: "x-upsert")
        request.setValue(job.localFilename.hasSuffix(".mp4") ? "video/mp4" : "image/jpeg", forHTTPHeaderField: "Content-Type")
        request.setValue(job.sha256, forHTTPHeaderField: "x-kirakanit-sha256")

        let (respData, response) = try await URLSession.shared.upload(for: request, from: rawData)
        guard let http = response as? HTTPURLResponse else {
            throw SupabaseClientError.httpFailure(statusCode: 0, message: "Geçersiz HTTP yanıtı")
        }
        guard (200...299).contains(http.statusCode) else {
            let msg = String(data: respData, encoding: .utf8) ?? ""
            throw SupabaseClientError.httpFailure(statusCode: http.statusCode, message: msg)
        }
        return parseServerDate(http.value(forHTTPHeaderField: "Date")) ?? Date()
    }

    private func parseServerDate(_ header: String?) -> Date? {
        guard let header else { return nil }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        return formatter.date(from: header)
    }
}

public struct ShareLinkResponse: Decodable, Sendable {
    public let share_url: String
    public let expires_at: String
    public let manifest_sha256: String
}

public enum SupabaseShareService {
    public static func createShareLink(
        config: SupabaseConfig,
        accessToken: String,
        reportId: String,
        partyId: String?,
        recipientEmail: String?,
        manifestSha256: String
    ) async throws -> ShareLinkResponse {
        let endpoint = config.projectURL.appendingPathComponent("functions/v1/report-share")
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        request.setValue(config.anonKey, forHTTPHeaderField: "apikey")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any?] = [
            "report_id": reportId,
            "party_id": partyId,
            "recipient_email": recipientEmail,
            "manifest_sha256": manifestSha256
        ]
        request.httpBody = try JSONSerialization.data(withJSONObject: body.compactMapValues { $0 })

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let msg = String(data: data, encoding: .utf8) ?? ""
            throw SupabaseClientError.httpFailure(statusCode: code, message: msg)
        }
        return try JSONDecoder().decode(ShareLinkResponse.self, from: data)
    }
}

public enum SupabaseCloudSyncService {
    @MainActor
    public static func syncAndCreateShareLink(
        report: InspectionReport,
        store: KiraKanitStore,
        uploadQueue: UploadQueueManager,
        config: SupabaseConfig,
        session: SupabaseSession,
        recipientEmail: String?
    ) async throws -> ShareLinkResponse {
        guard UUID(uuidString: report.id) != nil else {
            throw SupabaseClientError.demoReportNotSyncable
        }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime]

        // 1. Upload pending original media files first
        let transport = SupabaseStorageTransport(
            config: config,
            ownerId: session.userId,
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

        // 2. Upsert property
        try await upsert(
            table: "properties",
            jsonBody: try JSONSerialization.data(withJSONObject: [[
                "id": latest.propertyId,
                "owner": session.userId,
                "label": latest.propertyLabel,
                "address_text": latest.addressText,
                "city": latest.city,
                "floor_unit": latest.floorUnit
            ]]),
            config: config,
            accessToken: session.accessToken
        )

        // 3. Upsert report
        var reportRow: [String: Any] = [
            "id": latest.id,
            "property_id": latest.propertyId,
            "kind": latest.kind.rawValue,
            "version": latest.version,
            "status": latest.status.rawValue,
            "manifest_sha256": manifest,
            "key_count": latest.keyCount,
            "fixtures_json": latest.fixtures
        ]
        if let baseId = latest.basedOnReportId, UUID(uuidString: baseId) != nil {
            reportRow["based_on"] = baseId
        }
        try await upsert(
            table: "reports",
            jsonBody: try JSONSerialization.data(withJSONObject: [reportRow]),
            config: config,
            accessToken: session.accessToken
        )

        // 4. Upsert parties
        let partyRows: [[String: Any]] = latest.parties.compactMap { p in
            guard UUID(uuidString: p.id) != nil else { return nil }
            return [
                "id": p.id,
                "report_id": latest.id,
                "name": p.name,
                "role": p.role.rawValue,
                "contact_hint": p.contactHint
            ]
        }
        if !partyRows.isEmpty {
            try await upsert(
                table: "parties",
                jsonBody: try JSONSerialization.data(withJSONObject: partyRows),
                config: config,
                accessToken: session.accessToken
            )
        }

        // 5. Upsert rooms, media, damages
        let roomRows: [[String: Any]] = latest.rooms.compactMap { rm in
            guard UUID(uuidString: rm.id) != nil else { return nil }
            return [
                "id": rm.id,
                "report_id": latest.id,
                "name": rm.name,
                "sort": rm.sort
            ]
        }
        if !roomRows.isEmpty {
            try await upsert(
                table: "rooms",
                jsonBody: try JSONSerialization.data(withJSONObject: roomRows),
                config: config,
                accessToken: session.accessToken
            )
        }

        let mediaRows: [[String: Any]] = latest.rooms.flatMap { rm in
            rm.media.compactMap { m -> [String: Any]? in
                guard UUID(uuidString: m.id) != nil, UUID(uuidString: rm.id) != nil else { return nil }
                let storagePath = "\(session.userId)/\(latest.id)/\(m.localFilename)"
                var row: [String: Any] = [
                    "id": m.id,
                    "room_id": rm.id,
                    "step_key": m.stepKey,
                    "kind": m.kind,
                    "storage_path": storagePath,
                    "sha256": m.sha256,
                    "captured_at_device": iso.string(from: m.capturedAtDevice),
                    "width": m.width,
                    "height": m.height
                ]
                if let srv = m.receivedAtServer {
                    row["received_at_server"] = iso.string(from: srv)
                }
                return row
            }
        }
        if !mediaRows.isEmpty {
            try await upsert(
                table: "media",
                jsonBody: try JSONSerialization.data(withJSONObject: mediaRows),
                config: config,
                accessToken: session.accessToken
            )
        }

        let damageRows: [[String: Any]] = latest.rooms.flatMap { rm in
            rm.damages.compactMap { d -> [String: Any]? in
                guard UUID(uuidString: d.id) != nil, UUID(uuidString: d.mediaId) != nil else { return nil }
                return [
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
        }
        if !damageRows.isEmpty {
            try await upsert(
                table: "damages",
                jsonBody: try JSONSerialization.data(withJSONObject: damageRows),
                config: config,
                accessToken: session.accessToken
            )
        }

        // 6. Upsert meters
        let meterRows: [[String: Any]] = latest.meters.compactMap { m in
            guard UUID(uuidString: m.id) != nil else { return nil }
            var row: [String: Any] = [
                "id": m.id,
                "report_id": latest.id,
                "kind": m.kind.rawValue,
                "value": m.value
            ]
            if let mid = m.mediaId, UUID(uuidString: mid) != nil {
                row["media_id"] = mid
            }
            return row
        }
        if !meterRows.isEmpty {
            try await upsert(
                table: "meters",
                jsonBody: try JSONSerialization.data(withJSONObject: meterRows),
                config: config,
                accessToken: session.accessToken
            )
        }

        // 7. Create hashed counterparty invite token via Edge Function
        let counterpartyId = latest.parties.first(where: { $0.role != .tenant })?.id
        return try await SupabaseShareService.createShareLink(
            config: config,
            accessToken: session.accessToken,
            reportId: latest.id,
            partyId: counterpartyId,
            recipientEmail: recipientEmail?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty == false ? recipientEmail : nil,
            manifestSha256: manifest
        )
    }

    private static func upsert(
        table: String,
        jsonBody: Data,
        config: SupabaseConfig,
        accessToken: String
    ) async throws {
        var req = URLRequest(url: config.projectURL.appendingPathComponent("rest/v1/\(table)"))
        req.httpMethod = "POST"
        req.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        req.setValue(config.anonKey, forHTTPHeaderField: "apikey")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        req.setValue("resolution=merge-duplicates,return=minimal", forHTTPHeaderField: "Prefer")
        req.httpBody = jsonBody

        let (data, response) = try await URLSession.shared.data(for: req)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? 0
            let msg = String(data: data, encoding: .utf8) ?? ""
            throw SupabaseClientError.httpFailure(statusCode: code, message: "\(table): \(msg)")
        }
    }
}
