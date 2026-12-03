//
//  SelectionReader.swift
//  Y1Y
//

import AppKit
import Carbon

enum SelectionReader {
    private static let pollInterval: TimeInterval = 0.02
    private static let maxPollAttempts = 20

    /// Reads the selection from the frontmost app, falling back to its Copy command.
    static func getSelectedText(completion: @escaping (String?) -> Void) {
        guard let sourceApp = NSWorkspace.shared.frontmostApplication else {
            completion(nil)
            return
        }

        if let text = accessibilitySelection(in: sourceApp.processIdentifier) {
            completion(text)
            return
        }

        guard NSWorkspace.shared.frontmostApplication?.processIdentifier
                == sourceApp.processIdentifier else {
            completion(nil)
            return
        }

        let pasteboard = NSPasteboard.general
        let previousChangeCount = pasteboard.changeCount
        let previousItems = snapshot(of: pasteboard)
        guard pasteboard.changeCount == previousChangeCount else {
            completion(nil)
            return
        }

        simulateCopy(to: sourceApp.processIdentifier)
        pollPasteboard(
            pasteboard: pasteboard,
            previousItems: previousItems,
            previousChangeCount: previousChangeCount,
            attemptsRemaining: maxPollAttempts,
            completion: completion
        )
    }

    private static func accessibilitySelection(in processID: pid_t) -> String? {
        let application = AXUIElementCreateApplication(processID)
        AXUIElementSetMessagingTimeout(application, 0.2)

        var focusedElement: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            application,
            kAXFocusedUIElementAttribute as CFString,
            &focusedElement
        ) == .success,
            let focusedElement,
            CFGetTypeID(focusedElement) == AXUIElementGetTypeID()
        else { return nil }

        let element = focusedElement as! AXUIElement
        AXUIElementSetMessagingTimeout(element, 0.2)
        var selectedText: CFTypeRef?
        guard AXUIElementCopyAttributeValue(
            element,
            kAXSelectedTextAttribute as CFString,
            &selectedText
        ) == .success else { return nil }

        return nonblankText(selectedText as? String)
    }

    private static func snapshot(of pasteboard: NSPasteboard) -> [NSPasteboardItem] {
        (pasteboard.pasteboardItems ?? []).compactMap { original in
            let copy = NSPasteboardItem()
            for type in original.types {
                if let data = original.data(forType: type) {
                    copy.setData(data, forType: type)
                }
            }
            return copy.types.isEmpty ? nil : copy
        }
    }

    private static func nonblankText(_ text: String?) -> String? {
        guard let text, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return nil
        }
        return text
    }

    private static func pollPasteboard(
        pasteboard: NSPasteboard,
        previousItems: [NSPasteboardItem],
        previousChangeCount: Int,
        attemptsRemaining: Int,
        completion: @escaping (String?) -> Void
    ) {
        DispatchQueue.main.asyncAfter(deadline: .now() + pollInterval) {
            let newChangeCount = pasteboard.changeCount
            if newChangeCount != previousChangeCount {
                let text = nonblankText(pasteboard.string(forType: .string))
                if pasteboard.changeCount == newChangeCount {
                    pasteboard.clearContents()
                    if !previousItems.isEmpty {
                        pasteboard.writeObjects(previousItems)
                    }
                }
                completion(text)
            } else if attemptsRemaining > 1 {
                pollPasteboard(
                    pasteboard: pasteboard,
                    previousItems: previousItems,
                    previousChangeCount: previousChangeCount,
                    attemptsRemaining: attemptsRemaining - 1,
                    completion: completion
                )
            } else {
                completion(nil)
            }
        }
    }

    private static func simulateCopy(to processID: pid_t) {
        let source = CGEventSource(stateID: .hidSystemState)

        for isKeyDown in [true, false] {
            let event = CGEvent(
                keyboardEventSource: source,
                virtualKey: CGKeyCode(kVK_ANSI_C),
                keyDown: isKeyDown
            )
            event?.flags = .maskCommand
            event?.postToPid(processID)
        }
    }
}
