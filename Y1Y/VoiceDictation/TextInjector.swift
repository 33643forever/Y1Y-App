import AppKit
import ApplicationServices

enum TextInjector {
    enum InjectionError: LocalizedError {
        case accessibilityPermissionDenied
        case eventCreationFailed
        case targetUnavailable

        var errorDescription: String? {
            switch self {
            case .accessibilityPermissionDenied:
                return "没有辅助功能权限，无法把文字输入到当前应用。"
            case .eventCreationFailed:
                return "无法创建键盘输入事件。"
            case .targetUnavailable:
                return "原来的输入应用未处于前台，无法插入听写文字。"
            }
        }
    }

    static func inject(_ text: String, into target: NSRunningApplication) async throws {
        guard ensureAccessibilityPermission() else {
            throw InjectionError.accessibilityPermissionDenied
        }
        guard let source = CGEventSource(stateID: .hidSystemState) else {
            throw InjectionError.eventCreationFailed
        }

        for character in text {
            try Task.checkCancellation()
            guard !target.isTerminated,
                  NSWorkspace.shared.frontmostApplication?.processIdentifier == target.processIdentifier else {
                throw InjectionError.targetUnavailable
            }
            let utf16 = Array(String(character).utf16)
            guard let keyDown = CGEvent(
                keyboardEventSource: source,
                virtualKey: 0,
                keyDown: true
            ), let keyUp = CGEvent(
                keyboardEventSource: source,
                virtualKey: 0,
                keyDown: false
            ) else {
                throw InjectionError.eventCreationFailed
            }
            utf16.withUnsafeBufferPointer { buffer in
                guard let baseAddress = buffer.baseAddress else { return }
                keyDown.keyboardSetUnicodeString(
                    stringLength: buffer.count,
                    unicodeString: baseAddress
                )
                keyUp.keyboardSetUnicodeString(
                    stringLength: buffer.count,
                    unicodeString: baseAddress
                )
            }
            keyDown.postToPid(target.processIdentifier)
            keyUp.postToPid(target.processIdentifier)
            try await Task.sleep(for: .milliseconds(2))
        }
    }

    @discardableResult
    static func ensureAccessibilityPermission(prompt: Bool = true) -> Bool {
        if AXIsProcessTrusted() { return true }
        guard prompt else { return false }
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        return AXIsProcessTrustedWithOptions(options)
    }
}
