import SwiftUI
import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }
}

struct KeychronLightsApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate
    @StateObject private var model = AppModel()
    var body: some Scene {
        WindowGroup("Keychron Lights") {
            ContentView().environmentObject(model)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 1180, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {}
            CommandMenu("Lights") {
                Button("Toggle Lights") { model.togglePower() }.keyboardShortcut("l", modifiers: .command)
                Button("Toggle Music Sync") { model.musicOn.toggle() }.keyboardShortcut("m", modifiers: [.command, .shift])
            }
        }
    }
}

@main
enum Main {
    static func main() {
        if CommandLine.arguments.contains("--selftest") { SelfTest.run(); return }
        if CommandLine.arguments.contains("--tapprobe") { SelfTest.tapProbe(); return }
        KeychronLightsApp.main()
    }
}
