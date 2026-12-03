import XCTest
@testable import Y1Y

@MainActor
final class VoiceDictationTests: XCTestCase {
    func testRemoteTranscriptionUsesBase64JSONForOpenRouter() throws {
        let sample = Data([1, 2, 3])
        let request = try TranscriptionService().makeRequest(
            audio: sample, baseURL: "https://openrouter.ai/api/v1", apiKey: "fixture",
            model: "openai/whisper-large-v3"
        )
        XCTAssertEqual(request.url?.path, "/api/v1/audio/transcriptions")
        XCTAssertEqual(request.value(forHTTPHeaderField: "Content-Type"), "application/json")
        let body = try XCTUnwrap(request.httpBody)
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
        let audio = try XCTUnwrap(json["input_audio"] as? [String: String])
        XCTAssertEqual(json["model"] as? String, "openai/whisper-large-v3")
        XCTAssertEqual(audio, ["data": sample.base64EncodedString(), "format": "wav"])
    }

    func testRemoteTranscriptionUsesWAVFileFormForOpenAI() throws {
        let request = try TranscriptionService().makeRequest(
            audio: Data("fixture-wav".utf8), baseURL: "https://api.openai.com", apiKey: "fixture", model: "whisper-1"
        )
        XCTAssertEqual(request.url?.path, "/v1/audio/transcriptions")
        XCTAssertTrue(request.value(forHTTPHeaderField: "Content-Type")?.hasPrefix("multipart/form-data; boundary=") == true)
        let body = String(decoding: try XCTUnwrap(request.httpBody), as: UTF8.self)
        XCTAssertTrue(body.contains("name=\"model\"\r\n\r\nwhisper-1"))
        XCTAssertTrue(body.contains("name=\"file\"; filename=\"dictation.wav\""))
        XCTAssertTrue(body.contains("fixture-wav"))
    }

    func testProfileRoundTripKeepsFnAndConflictMatchingIgnoresLabel() throws {
        let profile = VoiceDictationProfile(
            name: "会议记录", hotkey: .functionKey, transcriptionModel: "whisper-1",
            polishingModel: "text-model", polishingPrompt: "保留会议结论。"
        )
        let decoded = try JSONDecoder().decode(VoiceDictationProfile.self, from: JSONEncoder().encode(profile))
        XCTAssertEqual(decoded, profile)
        XCTAssertTrue(decoded.hotkey.isFunctionKey)
        var alternateLabel = HotkeyConfig.selectionDefault
        alternateLabel.displayName = "Command-E"
        XCTAssertTrue(alternateLabel.matches(.selectionDefault))
        XCTAssertFalse(alternateLabel.matches(decoded.hotkey))
    }
}
