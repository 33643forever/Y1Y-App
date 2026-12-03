import SwiftUI

@main
struct Y1YApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // No main window - menu bar only app
        // Settings window is managed by AppDelegate
        Settings {
            EmptyView()
        }
    }
}
