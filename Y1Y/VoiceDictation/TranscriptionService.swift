import Foundation

struct TranscriptionService {
    enum TranscriptionError: LocalizedError {
        case emptyTranscript

        var errorDescription: String? { "没有收到可用的文字。" }
    }

    func transcribe(
        audioURL: URL,
        baseURL: String,
        apiKey: String,
        model: String,
        session: URLSession = AIService.directSession
    ) async throws -> String {
        let audio = try Data(contentsOf: audioURL)
        let request = try makeRequest(audio: audio, baseURL: baseURL, apiKey: apiKey, model: model)
        let (data, response) = try await session.data(for: request)
        guard let response = response as? HTTPURLResponse else { throw AIError.invalidResponse }
        guard (200..<300).contains(response.statusCode) else {
            throw AIService.responseError(status: response.statusCode, data: data, apiKey: apiKey)
        }
        let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard let text = json?["text"] as? String else { throw AIError.invalidResponse }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw TranscriptionError.emptyTranscript }
        return trimmed
    }

    func makeRequest(audio: Data, baseURL: String, apiKey: String, model: String) throws -> URLRequest {
        let url = try AIService.endpoint("audio/transcriptions", baseURL: baseURL)
        var request = AIService.makeAuthorizedRequest(url: url, apiKey: apiKey)
        request.httpMethod = "POST"
        request.timeoutInterval = 120

        if url.host?.lowercased() == "api.openai.com" {
            let boundary = UUID().uuidString
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            var body = Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"model\"\r\n\r\n\(model)\r\n".utf8)
            body.append(Data("--\(boundary)\r\nContent-Disposition: form-data; name=\"file\"; filename=\"dictation.wav\"\r\nContent-Type: audio/wav\r\n\r\n".utf8))
            body.append(audio)
            body.append(Data("\r\n--\(boundary)--\r\n".utf8))
            request.httpBody = body
        } else {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: [
                "model": model,
                "input_audio": ["data": audio.base64EncodedString(), "format": "wav"]
            ])
        }
        return request
    }
}
