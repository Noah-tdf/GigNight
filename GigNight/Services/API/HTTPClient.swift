import Foundation

enum APIError: LocalizedError {
    case missingKey(service: String)
    case badStatus(code: Int, message: String?)
    case decoding
    case network(Error)
    case emptyResult

    var errorDescription: String? {
        switch self {
        case .missingKey(let service):
            "Add your \(service) API key in Settings to use this feature."
        case .badStatus(let code, let message):
            message ?? "The server answered with an error (\(code))."
        case .decoding:
            "The response couldn't be read. Please try again."
        case .network(let error):
            (error as? URLError)?.code == .notConnectedToInternet
                ? "You're offline. Check your connection and try again."
                : error.localizedDescription
        case .emptyResult:
            "Nothing useful was found."
        }
    }
}

/// Thin async/await wrapper around URLSession that decodes JSON with Codable.
struct HTTPClient {
    static let shared = HTTPClient()

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.urlCache = URLCache(memoryCapacity: 20_000_000, diskCapacity: 150_000_000)
        return URLSession(configuration: config)
    }()

    func get<T: Decodable>(_ url: URL, headers: [String: String] = [:]) async throws -> T {
        var request = URLRequest(url: url)
        headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        return try await send(request)
    }

    func postJSON<T: Decodable>(_ url: URL, body: [String: Any], headers: [String: String] = [:]) async throws -> T {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        headers.forEach { request.setValue($0.value, forHTTPHeaderField: $0.key) }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        return try await send(request)
    }

    func send<T: Decodable>(_ request: URLRequest) async throws -> T {
        let data = try await rawData(for: request)
        do {
            return try JSONDecoder().decode(T.self, from: data)
        } catch {
            throw APIError.decoding
        }
    }

    func data(from url: URL) async throws -> Data {
        try await rawData(for: URLRequest(url: url))
    }

    private func rawData(for request: URLRequest) async throws -> Data {
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw APIError.network(error)
        }
        guard let http = response as? HTTPURLResponse else {
            throw APIError.badStatus(code: 0, message: nil)
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.badStatus(code: http.statusCode, message: Self.serverMessage(in: data))
        }
        return data
    }

    /// Pulls a human-readable message out of the common error shapes (Google, Ticketmaster).
    private static func serverMessage(in data: Data) -> String? {
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return nil }
        if let error = json["error"] as? [String: Any], let message = error["message"] as? String { return message }
        if let fault = json["fault"] as? [String: Any], let message = fault["faultstring"] as? String { return message }
        return nil
    }
}

/// Decodes an array element as `nil` instead of failing the whole array.
struct Lossy<Value: Decodable>: Decodable {
    let value: Value?

    init(from decoder: Decoder) throws {
        value = try? Value(from: decoder)
    }
}
