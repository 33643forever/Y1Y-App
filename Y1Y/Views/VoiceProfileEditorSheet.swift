import SwiftUI

struct VoiceProfileEditorSheet: View {
    @State private var profile: VoiceDictationProfile
    let reservedHotkeys: [HotkeyConfig]
    let onSave: (VoiceDictationProfile) -> Void
    let onCancel: () -> Void

    init(
        profile: VoiceDictationProfile,
        reservedHotkeys: [HotkeyConfig],
        onSave: @escaping (VoiceDictationProfile) -> Void,
        onCancel: @escaping () -> Void
    ) {
        _profile = State(initialValue: profile)
        self.reservedHotkeys = reservedHotkeys
        self.onSave = onSave
        self.onCancel = onCancel
    }

    private var hotkeyConflicts: Bool {
        reservedHotkeys.contains { $0.matches(profile.hotkey) }
    }

    private var canSave: Bool {
        !profile.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !profile.transcriptionModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !profile.polishingModel.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !profile.polishingPrompt.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !hotkeyConflicts
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section("基本信息") {
                    TextField("功能名称", text: $profile.name)
                        .textFieldStyle(.roundedBorder)
                }

                Section("自定义按键") {
                    HStack {
                        Text(profile.hotkey.isFunctionKey ? "按一次开始，再按一次结束" : "按住说话")
                        Spacer()
                        HotkeyRecorderButton(config: profile.hotkey) { config in
                            profile.hotkey = config
                        }
                    }
                    if hotkeyConflicts {
                        Text("该快捷键已被划词或其他听写功能使用。")
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

                Section("模型选择") {
                    TextField("语音转写模型", text: $profile.transcriptionModel)
                        .textFieldStyle(.roundedBorder)
                    TextField("文本润色模型", text: $profile.polishingModel)
                        .textFieldStyle(.roundedBorder)
                }

                Section("润色提示词") {
                    TextEditor(text: $profile.polishingPrompt)
                        .font(.body)
                        .frame(minHeight: 120)
                        .border(Color.secondary.opacity(0.2))
                }
            }
            .formStyle(.grouped)

            Divider()
            HStack {
                Button("取消", action: onCancel)
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("保存") {
                    profile.name = profile.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    profile.transcriptionModel = profile.transcriptionModel
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    profile.polishingModel = profile.polishingModel
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                    onSave(profile)
                }
                .keyboardShortcut(.defaultAction)
                .disabled(!canSave)
            }
            .padding(12)
        }
        .frame(width: 480, height: 480)
    }
}
