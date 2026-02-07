import SwiftUI

struct TeleprompterCommands: Commands {
    @ObservedObject var teleprompterController: TeleprompterController

    var body: some Commands {
        CommandMenu("Teleprompter") {
            Button {
                teleprompterController.toggleVisibility()
            } label: {
                Text("Toggle Teleprompter")
            }
            .keyboardShortcut("`", modifiers: [.command, .shift])

            Button {
                teleprompterController.togglePlayPause()
            } label: {
                Text("Start / Stop Scrolling")
            }
            .keyboardShortcut(.space, modifiers: [.command])

            Button {
                teleprompterController.rewindScript()
            } label: {
                Text("Rewind Script")
            }
            .keyboardShortcut("r", modifiers: [.command, .option])

            Button {
                teleprompterController.resetToDefaultPosition()
            } label: {
                Text("Reset Window Position")
            }
            .keyboardShortcut("0", modifiers: [.command, .option])
        }
    }
}

