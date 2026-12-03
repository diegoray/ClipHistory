import Carbon.HIToolbox
import ClipHistoryCore
import Foundation

/// Shortcut global via Carbon `RegisterEventHotKey`.
/// Tidak butuh izin Accessibility, dan bekerja dari app mana pun.
@MainActor
final class HotkeyManager {
    private let action: () -> Void
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?
    private(set) var current: Hotkey?

    init(action: @escaping () -> Void) {
        self.action = action
    }

    /// Mendaftarkan shortcut (menggantikan yang lama).
    /// `false` jika shortcut sudah dipakai app lain atau gagal didaftarkan.
    @discardableResult
    func register(_ hotkey: Hotkey) -> Bool {
        unregister()
        guard installHandlerIfNeeded() else { return false }

        let hotKeyID = EventHotKeyID(signature: OSType(0x434C_4950), id: 1) // 'CLIP'
        let status = RegisterEventHotKey(
            hotkey.keyCode, hotkey.carbonModifiers, hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef
        )
        guard status == noErr else {
            NSLog("ClipHistory: RegisterEventHotKey gagal (\(status)) untuk \(hotkey.displayString)")
            hotKeyRef = nil
            return false
        }
        current = hotkey
        return true
    }

    /// Melepas shortcut (mis. sementara saat user merekam shortcut baru).
    func unregister() {
        if let hotKeyRef { UnregisterEventHotKey(hotKeyRef) }
        hotKeyRef = nil
        current = nil
    }

    private func installHandlerIfNeeded() -> Bool {
        if handlerRef != nil { return true }
        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let selfPointer = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return OSStatus(eventNotHandledErr) }
                let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
                // Carbon memanggil handler ini di main thread.
                MainActor.assumeIsolated { manager.action() }
                return noErr
            },
            1,
            &eventType,
            selfPointer,
            &handlerRef
        )
        if status != noErr {
            NSLog("ClipHistory: InstallEventHandler gagal (\(status))")
            handlerRef = nil
            return false
        }
        return true
    }
}
