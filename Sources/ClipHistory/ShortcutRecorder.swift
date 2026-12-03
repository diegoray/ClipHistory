import AppKit
import Carbon.HIToolbox
import ClipHistoryCore
import SwiftUI

/// Tombol untuk merekam shortcut baru: klik, lalu tekan kombinasi tombol.
struct ShortcutRecorder: View {
    let app: AppDelegate
    @State private var model = ShortcutRecorderModel()

    var body: some View {
        let s = app.settings.strings
        VStack(alignment: .trailing, spacing: 4) {
            HStack(spacing: 6) {
                Button {
                    model.isRecording ? model.stop(app: app) : model.start(app: app)
                } label: {
                    Text(model.isRecording ? s.pressShortcut : app.settings.hotkey.displayString)
                        .frame(minWidth: 150)
                        .foregroundStyle(model.isRecording ? Color.accentColor : .primary)
                }

                if !model.isRecording && app.settings.hotkey != .default {
                    Button(s.reset) {
                        model.message = app.setHotkey(.default) ? nil : s.shortcutInUse(Hotkey.default.displayString)
                    }
                }
            }
            if let message = model.message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
        .onDisappear { model.stop(app: app) }
    }
}

@MainActor
@Observable
final class ShortcutRecorderModel {
    private(set) var isRecording = false
    var message: String?
    @ObservationIgnored private var keyMonitor: Any?

    func start(app: AppDelegate) {
        guard !isRecording else { return }
        message = nil
        isRecording = true
        // Lepas shortcut lama agar menekannya tidak membuka panel.
        app.suspendHotkey()
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self, weak app] event in
            let keyCode = event.keyCode
            let flags = event.modifierFlags
            MainActor.assumeIsolated {
                guard let self, let app else { return }
                self.handle(keyCode: keyCode, flags: flags, app: app)
            }
            return nil // semua tombol ditelan selama merekam
        }
    }

    func stop(app: AppDelegate) {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        isRecording = false
        app.resumeHotkeyIfNeeded()
    }

    private func handle(keyCode: UInt16, flags: NSEvent.ModifierFlags, app: AppDelegate) {
        let modifiers = flags.intersection([.command, .control, .option, .shift])
        if Int(keyCode) == kVK_Escape && modifiers.isEmpty {
            stop(app: app)
            return
        }
        guard let hotkey = Hotkey(keyCode: keyCode, modifierFlags: flags) else {
            message = app.settings.strings.shortcutNeedsModifier
            NSSound.beep()
            return
        }
        message = app.setHotkey(hotkey) ? nil : app.settings.strings.shortcutInUse(hotkey.displayString)
        stop(app: app)
    }
}
