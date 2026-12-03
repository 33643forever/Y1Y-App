//
//  OutsideClickMonitor.swift
//  Y1Y
//

import AppKit

/// Dismisses unpinned panels when the user interacts with another application.
final class OutsideClickMonitor {
    private var clickMonitor: Any?
    private var activationObserver: NSObjectProtocol?

    func start(onOutsideInteraction: @escaping () -> Void) {
        guard activationObserver == nil else { return }
        clickMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { _ in
            onOutsideInteraction()
        }
        activationObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification,
            object: nil,
            queue: .main
        ) { notification in
            guard let application = notification.userInfo?[NSWorkspace.applicationUserInfoKey]
                    as? NSRunningApplication,
                  application.activationPolicy == .regular,
                  application.processIdentifier != ProcessInfo.processInfo.processIdentifier
            else { return }
            onOutsideInteraction()
        }
    }

    func stop() {
        if let clickMonitor {
            NSEvent.removeMonitor(clickMonitor)
            self.clickMonitor = nil
        }
        if let activationObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(activationObserver)
            self.activationObserver = nil
        }
    }

    deinit {
        stop()
    }
}
