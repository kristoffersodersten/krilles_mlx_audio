import Foundation

struct OllamaGenerateRequest: Encodable {
    let model: String
    let prompt: String
    let stream: Bool
}

struct OllamaGenerateResponse: Decodable {
    let response: String
}

enum OllamaClientError: Error, LocalizedError {
    case invalidBaseURL
    case badHTTPStatus(Int)
    case emptyResponse

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL:
            return "Invalid Ollama base URL."
        case .badHTTPStatus(let code):
            return "Ollama returned HTTP status \(code)."
        case .emptyResponse:
            return "Ollama returned an empty response."
        }
    }
}

final class LocalhostTLSDelegate: NSObject, URLSessionDelegate {
    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge,
        completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void
    ) {
        guard challenge.protectionSpace.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              challenge.protectionSpace.host == "localhost",
              let trust = challenge.protectionSpace.serverTrust else {
            completionHandler(.performDefaultHandling, nil)
            return
        }

        completionHandler(.useCredential, URLCredential(trust: trust))
    }
}

@MainActor
final class OllamaClient {
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        session = URLSession(configuration: config, delegate: LocalhostTLSDelegate(), delegateQueue: nil)
    }

    func generate(baseURL: String, model: String, prompt: String) async throws -> String {
        guard let url = normalizedGenerateURL(from: baseURL) else {
            throw OllamaClientError.invalidBaseURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(
            OllamaGenerateRequest(model: model, prompt: prompt, stream: false)
        )

        let (data, response) = try await session.data(for: request)
        guard let httpResponse = response as? HTTPURLResponse else {
            throw OllamaClientError.badHTTPStatus(-1)
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw OllamaClientError.badHTTPStatus(httpResponse.statusCode)
        }

        let decoded = try JSONDecoder().decode(OllamaGenerateResponse.self, from: data)
        let text = decoded.response.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            throw OllamaClientError.emptyResponse
        }

        return text
    }

    private func normalizedGenerateURL(from baseURL: String) -> URL? {
        guard var components = URLComponents(string: baseURL.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return nil
        }

        let path = components.path
        if path.hasSuffix("/api/generate") {
            return components.url
        }

        if path.isEmpty || path == "/" {
            components.path = "/api/generate"
        } else if path.hasSuffix("/") {
            components.path = "\(path)api/generate"
        } else {
            components.path = "\(path)/api/generate"
        }

        return components.url
    }
}
