import Foundation

/// 后端接口客户端，与工程内 `Backend/server.py` 一一对应。
/// 在「我的 → 服务器设置」启用后端同步并填写地址后，登录、拉取与所有增删改都会走这里。
struct APIClient {
    var baseURL: String
    var token: String?

    enum APIError: LocalizedError {
        case invalidURL, http(Int, String), decoding, network(String)
        var errorDescription: String? {
            switch self {
            case .invalidURL: return "服务器地址无效"
            case .http(let c, let m): return m.isEmpty ? "服务器返回错误（\(c)）" : m
            case .decoding: return "数据解析失败"
            case .network(let m): return "网络连接失败：\(m)"
            }
        }
    }

    struct LoginRequest: Encodable { var name: String; var role: String; var phone: String; var code: String }
    struct LoginResponse: Decodable { var token: String; var user: AppUser }
    struct Health: Decodable { var status: String }
    struct Settings: Codable { var classMotto: String; var notificationsEnabled: Bool }
    struct Empty: Decodable {}

    func health() async throws -> Health { try await get("/health") }
    func login(name: String, role: UserRole, phone: String, code: String) async throws -> LoginResponse {
        try await post("/auth/login", body: LoginRequest(name: name, role: role.rawValue, phone: phone, code: code))
    }
    func bootstrap() async throws -> Bootstrap { try await get("/class/bootstrap") }

    func get<T: Decodable>(_ path: String) async throws -> T {
        try decode(await request(path, method: "GET", body: nil))
    }
    func post<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        try decode(await request(path, method: "POST", body: try JSONEncoder.iso8601.encode(body)))
    }
    @discardableResult
    func put<B: Encodable, T: Decodable>(_ path: String, body: B) async throws -> T {
        try decode(await request(path, method: "PUT", body: try JSONEncoder.iso8601.encode(body)))
    }
    func delete(_ path: String) async throws {
        _ = try await request(path, method: "DELETE", body: nil)
    }

    private func decode<T: Decodable>(_ data: Data) throws -> T {
        do { return try JSONDecoder.iso8601.decode(T.self, from: data) }
        catch { throw APIError.decoding }
    }

    private func request(_ path: String, method: String, body: Data?) async throws -> Data {
        let base = baseURL.trimmingCharacters(in: .whitespaces)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        guard let url = URL(string: base + path) else { throw APIError.invalidURL }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 15
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let token { req.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        req.httpBody = body
        let data: Data, response: URLResponse
        do { (data, response) = try await URLSession.shared.data(for: req) }
        catch { throw APIError.network(error.localizedDescription) }
        if let http = response as? HTTPURLResponse, !(200..<300).contains(http.statusCode) {
            let msg = (try? JSONSerialization.jsonObject(with: data) as? [String: Any])?["message"] as? String ?? ""
            throw APIError.http(http.statusCode, msg)
        }
        return data
    }
}

extension JSONDecoder {
    static var iso8601: JSONDecoder { let d = JSONDecoder(); d.dateDecodingStrategy = .iso8601; return d }
}
extension JSONEncoder {
    static var iso8601: JSONEncoder { let e = JSONEncoder(); e.dateEncodingStrategy = .iso8601; return e }
}
