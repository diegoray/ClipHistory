import AppKit
import Carbon.HIToolbox
import ClipHistoryCore
import SwiftUI

/// Panel tanpa border yang tetap bisa menerima ketikan (untuk kotak cari)
/// tanpa mengaktifkan app ClipHistory — app yang sedang dipakai user tetap aktif.
final class ClipPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Mengatur kapan panel muncul, di mana, dan menangani keyboard.
@MainActor
final class PanelController: NSObject, NSWindowDelegate {
    static let panelSize = NSSize(width: 360, height: 460)

    let model: PanelViewModel
    private let panel: ClipPanel
    private var keyMonitor: Any?

    init(store: HistoryStore, settings: AppSettings) {
        model = PanelViewModel(store: store, settings: settings)
        panel = ClipPanel(
            contentRect: NSRect(origin: .zero, size: Self.panelSize),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: true
        )
        super.init()

        panel.isFloatingPanel = true
        panel.level = .popUpMenu
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .utilityWindow
        panel.delegate = self

        // Latar blur seperti efek "acrylic" di Windows.
        let background = NSVisualEffectView(frame: NSRect(origin: .zero, size: Self.panelSize))
        background.material = .popover
        background.blendingMode = .behindWindow
        background.state = .active
        background.wantsLayer = true
        background.layer?.cornerRadius = 12
        background.layer?.masksToBounds = true
        background.layer?.borderWidth = 0.5
        background.layer?.borderColor = NSColor.separatorColor.cgColor

        let hosting = NSHostingView(rootView: ClipboardPanelView(model: model))
        hosting.frame = background.bounds
        hosting.autoresizingMask = [.width, .height]
        background.addSubview(hosting)
        panel.contentView = background

        model.onChoose = { [weak self] item in self?.choose(item) }
        model.onRequestAccessibility = { [weak self] in
            // Tutup panel dulu agar dialog sistem tidak tertutup panel.
            self?.hide()
            PasteService.requestAccessibility()
        }
    }

    var isVisible: Bool { panel.isVisible }

    func toggle() {
        isVisible ? hide() : show()
    }

    func show() {
        model.resetForOpen()
        let origin = originNearMouse()
        // Animasi muncul: fade-in sambil naik sedikit, seperti Windows + V.
        panel.alphaValue = 0
        panel.setFrameOrigin(NSPoint(x: origin.x, y: origin.y - 8))
        panel.makeKeyAndOrderFront(nil)
        installKeyMonitor()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = 0.14
            context.timingFunction = CAMediaTimingFunction(name: .easeOut)
            panel.animator().alphaValue = 1
            panel.animator().setFrameOrigin(origin)
        }
    }

    func hide() {
        removeKeyMonitor()
        if panel.isVisible { panel.orderOut(nil) }
    }

    // Klik di luar panel → panel tertutup (seperti Windows).
    func windowDidResignKey(_ notification: Notification) {
        hide()
    }

    // MARK: - Pilih item

    private func choose(_ item: ClipboardItem) {
        guard PasteService.copy(item, store: model.store) else {
            NSSound.beep()
            return
        }
        let shouldPaste = model.willAutoPaste
        Log.paste.notice("choose: willAutoPaste=\(shouldPaste), trustedNow=\(PasteService.isAccessibilityTrusted), autoPaste=\(self.model.settings.autoPaste)")
        hide()
        guard shouldPaste else { return }
        // Panel tidak pernah mengaktifkan ClipHistory, jadi app asal masih
        // aktif. Jeda singkat agar fokus keyboard kembali ke app itu dulu.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            let sent = PasteService.sendPasteKeystroke()
            let front = NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "-"
            Log.paste.notice("paste: sent=\(sent), frontmost=\(front, privacy: .public)")
        }
    }

    // MARK: - Posisi

    /// Pojok kiri-atas panel di dekat kursor, tetap di dalam layar.
    private func originNearMouse() -> NSPoint {
        let mouse = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) } ?? NSScreen.main
        let size = Self.panelSize
        let margin: CGFloat = 8
        var origin = NSPoint(x: mouse.x + margin, y: mouse.y - size.height - margin)

        if let area = screen?.visibleFrame {
            // Tidak muat di kanan kursor → taruh di kiri kursor.
            if origin.x + size.width > area.maxX - margin {
                origin.x = mouse.x - size.width - margin
            }
            // Tidak muat di bawah kursor → taruh di atas kursor.
            if origin.y < area.minY + margin {
                origin.y = mouse.y + margin
            }
            origin.x = min(max(origin.x, area.minX + margin), area.maxX - size.width - margin)
            origin.y = min(max(origin.y, area.minY + margin), area.maxY - size.height - margin)
        }
        return origin
    }

    // MARK: - Keyboard

    private func installKeyMonitor() {
        guard keyMonitor == nil else { return }
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            let keyCode = event.keyCode
            let flags = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            let chars = event.charactersIgnoringModifiers?.lowercased() ?? ""
            let handled = MainActor.assumeIsolated {
                self?.handleKey(keyCode: keyCode, flags: flags, chars: chars) ?? false
            }
            return handled ? nil : event
        }
    }

    private func removeKeyMonitor() {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
    }

    /// `true` = tombol ditangani panel (tidak diteruskan ke kotak cari).
    private func handleKey(keyCode: UInt16, flags: NSEvent.ModifierFlags, chars: String) -> Bool {
        guard panel.isKeyWindow else { return false }
        let command = flags.contains(.command)

        switch Int(keyCode) {
        case kVK_DownArrow:
            model.moveSelection(by: 1)
        case kVK_UpArrow:
            model.moveSelection(by: -1)
        case kVK_Return, kVK_ANSI_KeypadEnter:
            model.chooseSelected()
        case kVK_Escape:
            if model.query.isEmpty { hide() } else { model.query = "" }
        case kVK_Delete where command:
            model.deleteSelected()
        case _ where command && chars == "p":
            model.togglePinSelected()
        default:
            return false
        }
        return true
    }
}
