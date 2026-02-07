import SwiftUI

struct TeleprompterCommands: Commands {
    @ObservedObject var teleprompterController: TeleprompterController

    var body: some Commands {
        CommandMenu("Teleprompter") {
            Button("Toggle Teleprompter") {
                teleprompterController.toggleVisibility()
            }
            .keyboardShortcut("`", modifiers: [.command, .shift])

            Button("Start / Stop Scrolling") {
                teleprompterController.togglePlayPause()
            }
            .keyboardShortcut(.space, modifiers: [.command])

            Button("Rewind Script") {
                teleprompterController.rewindScript()
            }
            .keyboardShortcut("r", modifiers: [.command, .option])

            Button("Reset Window Position") {
                teleprompterController.resetToDefaultPosition()
            }
            .keyboardShortcut("0", modifiers: [.command, .option])
        }
    }
}

