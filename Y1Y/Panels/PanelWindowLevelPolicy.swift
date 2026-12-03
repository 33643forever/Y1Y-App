//
//  PanelWindowLevelPolicy.swift
//  Y1Y
//

import AppKit

enum PanelWindowLevelPolicy {
    static func apply(_ pinState: PinState, to window: NSWindow) {
        switch pinState {
        case .unpinned:
            window.level = .normal
        case .pinned:
            window.level = .floating
        }
    }
}
