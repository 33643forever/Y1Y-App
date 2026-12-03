//
//  AIService.swift
//  Y1Y
//

import Combine
import Foundation

class AIService: ObservableObject {
    @Published var responseText = ""
    @Published var reasoningText = ""
    @Published var isLoading = false
    @Published var isReasoning = false
    @Published var errorMessage: String?

    private var currentTask: Task<Void, Never>?
    var urlSession: URLSession

    init(urlSession: URLSession = AIService.directSession) {
        self.urlSession = urlSession
    }

    nonisolated static let directSession: URLSession = {
        let configuration = URLSessionConfiguration.default
        configuration.connectionProxyDictionary = [:]
        configuration.timeoutIntervalForResource = 180
        return URLSession(configuration: configuration)
    }()

    static func normalizedBaseURL(_ baseURL: String) -> String {
        var url = baseURL.trimmingCharacters(in: .whitespacesAndNewlines)
            .trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        if !url.hasSuffix("/v1") { url += "/v1" }
        return url
    }

    static func endpoint(_ path: String, baseURL: String) throws -> URL {
        guard let url = URL(string: "\(normalizedBaseURL(baseURL))/\(path)"),
              ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
              let host = url.host, !host.isEmpty, url.query == nil, url.fragment == nil else {
            throw AIError.invalidBaseURL
        }
        return url
    }

    static func makeAuthorizedRequest(url: URL, apiKey: String) -> URLRequest {
        var request = URLRequest(url: url)
        request.setValue("Bearer \(apiKey.trimmingCharacters(in: .whitespacesAndNewlines))", forHTTPHeaderField: "Authorization")
        return request
    }

    func sendRequest(systemPrompt: String, userContent: String) {
        let settings = SettingsManager.shared
        settings.loadAPIKeyIfNeeded()
        let apiKey = settings.apiKey
        guard !apiKey.isEmpty else {
            errorMessage = "请先在设置中填写 API Key。"
            return
        }
        let baseURL = settings.apiBaseURL
        let model = settings.modelName
        let enableReasoning = settings.enableReasoning
        let session = urlSession

        cancel()
        responseText = ""
        reasoningText = ""
        errorMessage = nil
        isLoading = true

        currentTask = Task { [weak self] in
            do {
                try await Self.streamChat(
                    baseURL: baseURL, apiKey: apiKey, model: model,
                    systemPrompt: systemPrompt, userContent: userContent,
                    enableReasoning: enableReasoning, session: session
                ) { [weak self] content, reasoning in
                    guard let self else { return }
                    if let reasoning, !reasoning.isEmpty {
                        reasoningText += reasoning
                        isReasoning = true
                    }
                    if let content, !content.isEmpty {
                        responseText += content
                        isReasoning = false
                    }
                }
            } catch {
                guard !Task.isCancelled else { return }
                self?.errorMessage = error.localizedDescription
            }
            guard !Task.isCancelled else { return }
            self?.isLoading = false
            self?.isReasoning = false
            self?.currentTask = nil
        }
    }

    func cancel() {
        currentTask?.cancel()
        currentTask = nil
        isLoading = false
        isReasoning = false
    }

    static func polishTranscript(
        _ transcript: String,
        baseURL: String,
        apiKey: String,
        model: String,
        systemPrompt: String,
        session: URLSession = directSession
    ) async throws -> String {
        var text = ""
        try await streamChat(
            baseURL: baseURL, apiKey: apiKey, model: model,
            systemPrompt: systemPrompt, userContent: transcript,
            enableReasoning: false, session: session
        ) { content, _ in
            if let content { text += content }
        }
        return text
    }

    private static func streamChat(
        baseURL: String,
        apiKey: String,
        model: String,
        systemPrompt: String,
        userContent: String,
        enableReasoning: Bool,
        session: URLSession,
        onDelta: (String?, String?) -> Void
    ) async throws {
        let url = try endpoint("chat/completions", baseURL: baseURL)
        var request = makeAuthorizedRequest(url: url, apiKey: apiKey)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30

        var messages: [[String: String]] = []
        if !systemPrompt.isEmpty { messages.append(["role": "system", "content": systemPrompt]) }
        messages.append(["role": "user", "content": userContent])
        var body: [String: Any] = ["model": model, "stream": true, "messages": messages]
        if enableReasoning {
            body["include_reasoning"] = true
            body["reasoning"] = ["effort": "medium"]
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (bytes, response) = try await session.bytes(for: request)
        guard let response = response as? HTTPURLResponse else { throw AIError.invalidResponse }
        if !(200..<300).contains(response.statusCode) {
            var errorBody = Data()
            for try await byte in bytes.prefix(16_384) { errorBody.append(byte) }
            throw responseError(status: response.statusCode, data: errorBody, apiKey: apiKey)
        }
        for try await line in bytes.lines {
            try Task.checkCancellation()
            guard line.hasPrefix("data:") else { continue }
            let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
            if payload == "[DONE]" { break }
            let data = Data(payload.utf8)
            guard let value = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { continue }
            if let error = value["error"] as? [String: Any] {
                throw responseError(status: error["code"] as? Int ?? 502, data: data, apiKey: apiKey)
            }
            guard let choices = value["choices"] as? [[String: Any]],
                  let delta = choices.first?["delta"] as? [String: Any] else { continue }
            onDelta(delta["content"] as? String, delta["reasoning"] as? String ?? delta["reasoning_content"] as? String)
        }
    }

    static func fetchModels(baseURL: String, apiKey: String, session: URLSession = directSession) async throws -> [String] {
        let url = try endpoint("models", baseURL: baseURL)
        var request = makeAuthorizedRequest(url: url, apiKey: apiKey)
        request.timeoutInterval = 10
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw AIError.invalidResponse }
        guard (200..<300).contains(response.statusCode) else {
            throw responseError(status: response.statusCode, data: data, apiKey: apiKey)
        }
        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let models = json["data"] as? [[String: Any]] else { throw AIError.invalidResponse }
        return models.compactMap { $0["id"] as? String }.sorted()
    }

    static func responseError(status: Int, data: Data, apiKey: String) -> AIError {
        if status == 401 { return .httpError(status, "鉴权失败，请检查 API 地址和对应服务的 API Key。") }
        let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        let upstream = (json?["error"] as? [String: Any])?["message"] as? String
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let message = upstream ?? HTTPURLResponse.localizedString(forStatusCode: status)
        return .httpError(status, key.isEmpty ? message : message.replacingOccurrences(of: key, with: "[已隐藏]"))
    }
}

enum AIError: LocalizedError {
    case invalidBaseURL
    case invalidResponse
    case httpError(Int, String)

    var errorDescription: String? {
        switch self {
        case .invalidBaseURL: return "API 基础地址无效。"
        case .invalidResponse: return "服务器返回了无法识别的数据。"
        case .httpError(let code, let body): return "HTTP \(code): \(body)"
        }
    }
}
