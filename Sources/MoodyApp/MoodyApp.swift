import SwiftUI

@main
struct MoodyApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    @StateObject private var scriptStore = ScriptStore()
    @StateObject private var teleprompterController = TeleprompterController()
    @StateObject private var preferences = TeleprompterPreferencesStore()
    @StateObject private var voiceMonitor = VoiceActivityMonitor()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(scriptStore)
                .environmentObject(teleprompterController)
                .environmentObject(preferences)
                .environmentObject(voiceMonitor)
        }
        .windowStyle(.automatic)
        .commands {
            TeleprompterCommands(teleprompterController: teleprompterController)
        }

        Settings {
            SettingsView()
                .environmentObject(preferences)
                .environmentObject(voiceMonitor)
        }
    }
}

