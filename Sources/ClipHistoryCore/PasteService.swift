import AppKit
import ApplicationServices
import Carbon.HIToolbox

/// Menaruh item riwayat kembali ke clipboard, lalu (opsional) mem-paste-nya
/// ke app yang sedang aktif dengan mensimulasikan ⌘V.
@MainActor
public enum PasteService {
    /// Mengembalikan `false` jika isi item tidak bisa dipulihkan
    /// (mis. file gambar sudah hilang).
    @discardableResult
    public static func copy(_ item: ClipboardItem, store: HistoryStore, to pasteboard: NSPasteboard = .general) -> Bool {
        switch item.kind {
        case .text, .url:
            guard let text = item.text else { return false }
            pasteboard.clearContents()
            // Teks polos selalu ada; format ditambahkan agar app yang
            // mendukungnya (Pages, Word, Mail, Notes, …) mem-paste dengan format.
            guard pasteboard.setString(text, forType: .string) else { return false }
            if let rich = store.richText(for: item) {
                if let rtf = rich.rtf { pasteboard.setData(rtf, forType: .rtf) }
                if let html = rich.html { pasteboard.setData(html, forType: .html) }
            }
            return true
        case .image:
            guard let url = store.imageURL(for: item),
                  let data = try? Data(contentsOf: url) else { return false }
            pasteboard.clearContents()
            return pasteboard.setData(data, forType: .png)
        case .files:
            let urls = (item.filePaths ?? []).map { URL(fileURLWithPath: $0) as NSURL }
            guard !urls.isEmpty else { return false }
            pasteboard.clearContents()
            return pasteboard.writeObjects(urls)
        }
    }

    // MARK: - Auto-paste

    /// `true` jika ClipHistory sudah diizinkan di
    /// System Settings → Privacy & Security → Accessibility.
    public static var isAccessibilityTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Memunculkan dialog sistem yang meminta izin Accessibility
    /// (hanya muncul jika belum diizinkan), lalu membuka halaman Settings-nya.
    public static func requestAccessibility() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        if !AXIsProcessTrustedWithOptions(options) {
            openAccessibilitySettings()
        }
    }

    public static func openAccessibilitySettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }

    /// Event ⌘V (tekan + lepas). Dipisah agar bisa di-test.
    public static func makePasteEvents() -> (down: CGEvent, up: CGEvent)? {
        let source = CGEventSource(stateID: .combinedSessionState)
        // Abaikan tombol yang mungkin masih ditekan user (mis. ⇧ dari ⌘⇧V).
        source?.setLocalEventsFilterDuringSuppressionState(
            [.permitLocalMouseEvents, .permitSystemDefinedEvents],
            state: .eventSuppressionStateSuppressionInterval
        )
        let key = CGKeyCode(kVK_ANSI_V)
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false) else {
            return nil
        }
        down.flags = .maskCommand
        up.flags = .maskCommand
        return (down, up)
    }

    /// Mengirim ⌘V ke app yang sedang aktif.
    /// Mengembalikan `false` jika izin Accessibility belum ada.
    @discardableResult
    public static func sendPasteKeystroke() -> Bool {
        guard isAccessibilityTrusted, let events = makePasteEvents() else { return false }
        events.down.post(tap: .cghidEventTap)
        events.up.post(tap: .cghidEventTap)
        return true
    }
}
