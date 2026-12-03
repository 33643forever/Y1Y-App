import AppKit
import Foundation

@MainActor
final class VoiceDictationCoordinator {
    private let recorder = AudioRecorder()
    private let transcriptionService = TranscriptionService()
    private let localSpeech = LocalSpeechTranscriber()
    private let overlay = VoiceStatusOverlayController()
    private var task: Task<Void, Never>?
    private var dismissErrorTask: Task<Void, Never>?
    private var targetApplication: NSRunningApplication?
    private var activeProfile: VoiceDictationProfile?
    private var recordingRequested = false
    private var isStarting = false
    private var isUsingLocalSpeech = false

    func toggleRecording(profile: VoiceDictationProfile) {
        if activeProfile?.id == profile.id {
            stopRecording(profileID: profile.id)
        } else {
            startRecording(profile: profile)
        }
    }

    func startRecording(profile: VoiceDictationProfile) {
        guard activeProfile == nil else { return }
        guard TextInjector.ensureAccessibilityPermission() else {
            showError(TextInjector.InjectionError.accessibilityPermissionDenied.localizedDescription)
            return
        }
        guard let application = NSWorkspace.shared.frontmostApplication,
              application.processIdentifier != ProcessInfo.processInfo.processIdentifier else {
            showError("请先把光标放在要输入文字的应用中。")
            return
        }
        dismissErrorTask?.cancel()
        overlay.close()
        targetApplication = application
        activeProfile = profile
        recordingRequested = true
        isStarting = true
        task = Task { [weak self] in
            guard let self else { return }
            isUsingLocalSpeech = await localSpeech.start(localeIdentifier: "zh-CN")
            guard recordingRequested, !Task.isCancelled else { finishSession(); return }
            if isUsingLocalSpeech {
                let transcriber = localSpeech
                recorder.onAudioBuffer = { buffer in transcriber.append(buffer) }
            }
            do {
                try await recorder.start()
                guard recordingRequested, !Task.isCancelled else {
                    recorder.cancel()
                    finishSession()
                    return
                }
                isStarting = false
                task = nil
                overlay.show(.recording)
            } catch {
                finishSession()
                if !Task.isCancelled { showError(error.localizedDescription) }
            }
        }
    }

    func stopRecording(profileID: UUID) {
        guard let profile = activeProfile, profile.id == profileID else { return }
        recordingRequested = false
        guard recorder.state == .recording else { return }
        do {
            let audioURL = try recorder.stop()
            recorder.onAudioBuffer = nil
            task = Task { [weak self] in
                await self?.process(audioURL: audioURL, profile: profile)
            }
        } catch {
            finishSession()
            showError(error.localizedDescription)
        }
    }

    func cancelActiveRecording() {
        if isStarting {
            recordingRequested = false
            task?.cancel()
        } else if recorder.state == .recording {
            recorder.cancel()
            finishSession()
        }
    }

    func cancel() {
        task?.cancel()
        dismissErrorTask?.cancel()
        recorder.cancel()
        finishSession()
    }

    private func process(audioURL: URL, profile: VoiceDictationProfile) async {
        defer { try? FileManager.default.removeItem(at: audioURL) }
        let settings = SettingsManager.shared
        settings.loadAPIKeyIfNeeded()
        let baseURL = settings.apiBaseURL
        let apiKey = settings.apiKey
        guard !apiKey.isEmpty else {
            finishSession()
            showError("请先在设置中填写 API Key。")
            return
        }
        do {
            overlay.show(.transcribing)
            var localTranscript: String?
            if isUsingLocalSpeech {
                localTranscript = try? await localSpeech.finish()
            }
            try Task.checkCancellation()
            let transcript: String
            if let localTranscript, !localTranscript.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                transcript = localTranscript
            } else {
                transcript = try await transcriptionService.transcribe(
                    audioURL: audioURL, baseURL: baseURL, apiKey: apiKey, model: profile.transcriptionModel
                )
            }
            try Task.checkCancellation()
            overlay.show(.polishing)
            let polished = try await AIService.polishTranscript(
                transcript, baseURL: baseURL, apiKey: apiKey,
                model: profile.polishingModel, systemPrompt: profile.polishingPrompt
            ).trimmingCharacters(in: .whitespacesAndNewlines)
            try Task.checkCancellation()
            guard !polished.isEmpty else { throw TranscriptionService.TranscriptionError.emptyTranscript }

            if settings.voicePreviewEnabled {
                overlay.show(
                    .preview(polished),
                    onConfirm: { [weak self] in self?.beginInsertion(polished) },
                    onCancel: { [weak self] in self?.finishSession() }
                )
            } else {
                beginInsertion(polished)
            }
        } catch {
            finishSession()
            if !Task.isCancelled { showError(error.localizedDescription) }
        }
    }

    private func beginInsertion(_ text: String) {
        overlay.show(.inserting)
        task = Task { [weak self] in
            guard let self else { return }
            do {
                guard let targetApplication, !targetApplication.isTerminated else {
                    throw TextInjector.InjectionError.targetUnavailable
                }
                targetApplication.activate()
                try await Task.sleep(for: .milliseconds(200))
                try await TextInjector.inject(text, into: targetApplication)
                finishSession()
            } catch {
                finishSession()
                if !Task.isCancelled { showError(error.localizedDescription) }
            }
        }
    }

    private func finishSession() {
        localSpeech.cancel()
        recorder.onAudioBuffer = nil
        activeProfile = nil
        targetApplication = nil
        recordingRequested = false
        isStarting = false
        isUsingLocalSpeech = false
        task = nil
        overlay.close()
    }

    private func showError(_ message: String) {
        dismissErrorTask?.cancel()
        overlay.show(.error(message))
        dismissErrorTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            self?.overlay.close()
        }
    }
}
