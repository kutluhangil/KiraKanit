import Foundation
import KiraKanitCore

public struct SupabaseConfig: Sendable {
    public let projectURL: URL
    public let anonKey: String

    public init?(projectURLString: String?, anonKey: String?) {
        guard let urlStr = projectURLString, !urlStr.isEmpty,
              let url = URL(string: urlStr),
              let key = anonKey, !key.isEmpty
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

public enum SupabaseClientError: Error, LocalizedError {
    case notConfigured
    case missingLocalFile
    case httpFailure(statusCode: Int, message: String)

    public var errorDescription: String? {
        switch self {
        case .notConfigured: return "Bulut bağlantısı yapılandırılmadı; kayıt yalnız cihazda tutuluyor."
        case .missingLocalFile: return "Yerel medya dosyası bulunamadı."
        case .httpFailure(let code, let msg): return "Sunucu hatası (\(code)): \(msg)"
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
