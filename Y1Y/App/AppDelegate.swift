//
//  AppDelegate.swift
//  Y1Y
//

import AppKit
import Combine
import SwiftUI

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var hotkeyManager: GlobalHotkeyManager?
    private let voiceDictation = VoiceDictationCoordinator()
    private var hotkeyObservation: AnyCancellable?
    private let floatingPanels = FloatingPanelManager()
    private var settingsWindow: NSWindow?
    private var isReadingSelection = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)

        setupStatusBar()
        setupHotkey()
        observeHotkeyChanges()
        checkAccessibilityPermission()
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard let statusItem, !statusItem.isVisible else { return true }
        statusItem.isVisible = true
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        hotkeyManager?.stop()
        voiceDictation.cancel()
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        statusItem.behavior = .removalAllowed
        if let button = statusItem.button {
            button.image = NSImage(systemSymbolName: "text.cursor", accessibilityDescription: "Y1Y")
        }

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "设置...", action: #selector(openSettings), keyEquivalent: ","))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "退出 Y1Y", action: #selector(quitApp), keyEquivalent: "q"))
        statusItem.menu = menu
    }

    private func setupHotkey() {
        hotkeyManager?.stop()
        let settings = SettingsManager.shared
        voiceDictation.cancelActiveRecording()
        guard !settings.isRecordingHotkey else { return }
        let manager = GlobalHotkeyManager()
        if settings.selectionHotkeyConfig.isFunctionKey {
            manager.registerFunctionKey { [weak self] in self?.handleHotkeyTriggered() }
        } else {
            manager.register(
                keyCode: settings.selectionHotkeyConfig.keyCode,
                modifiers: settings.selectionHotkeyConfig.modifiers,
                onPressed: { [weak self] in self?.handleHotkeyTriggered() }
            )
        }
        for profile in settings.voiceDictationProfiles {
            if profile.hotkey.isFunctionKey {
                manager.registerFunctionKey { [weak self] in
                    self?.voiceDictation.toggleRecording(profile: profile)
                }
            } else {
                manager.register(
                    keyCode: profile.hotkey.keyCode,
                    modifiers: profile.hotkey.modifiers,
                    onPressed: { [weak self] in
                        self?.voiceDictation.startRecording(profile: profile)
                    },
                    onReleased: { [weak self] in
                        self?.voiceDictation.stopRecording(profileID: profile.id)
                    }
                )
            }
        }
        hotkeyManager = manager
        manager.start()
        settings.hotkeyRegistrationFailed = manager.registrationFailed
    }

    private func observeHotkeyChanges() {
        hotkeyObservation = SettingsManager.shared.$selectionHotkeyConfig
            .combineLatest(
                SettingsManager.shared.$voiceDictationProfiles,
                SettingsManager.shared.$isRecordingHotkey
            )
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] _, _, _ in self?.setupHotkey() }
    }

    private func handleHotkeyTriggered() {
        guard !isReadingSelection else { return }
        guard AXIsProcessTrusted() else {
            checkAccessibilityPermission()
            return
        }

        isReadingSelection = true
        let mouseLocation = NSEvent.mouseLocation
        SelectionReader.getSelectedText { [weak self] text in
            guard let self else { return }
            self.isReadingSelection = false
            guard let text else { return }
            self.floatingPanels.show(at: mouseLocation, with: text)
        }
    }

    @objc private func openSettings() {
        if let settingsWindow, settingsWindow.isVisible {
            settingsWindow.makeKeyAndOrderFront(nil)
        } else {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 520, height: 460),
                styleMask: [.titled, .closable],
                backing: .buffered,
                defer: false
            )
            window.title = "Y1Y 设置"
            window.contentView = NSHostingView(rootView: SettingsView())
            window.center()
            window.isReleasedWhenClosed = false
            self.settingsWindow = window
            window.makeKeyAndOrderFront(nil)
        }
        NSApp.activate(ignoringOtherApps: true)
    }

    private func checkAccessibilityPermission() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue(): true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(options)
        if !trusted {
            print("Accessibility permission not granted. System prompt shown.")
        }
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }
}
