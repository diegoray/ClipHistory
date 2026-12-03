import AppKit
import ClipHistoryCore
import SwiftUI

@main
struct ClipHistoryApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate

    var body: some Scene {
        MenuBarExtra {
            MenuContent(app: appDelegate)
        } label: {
            Image(systemName: "doc.on.clipboard")
        }
        .menuBarExtraStyle(.menu)
    }
}

/// Pusat app: memegang store, monitor, panel, hotkey, dan pengaturan,
/// dan menerapkan perubahan pengaturan ke semuanya.
@MainActor
@Observable
final class AppDelegate: NSObject, NSApplicationDelegate {
    let settings: AppSettings
    let store: HistoryStore
    @ObservationIgnored lazy var monitor = ClipboardMonitor(store: store)
    @ObservationIgnored lazy var panel = PanelController(store: store, settings: settings)
    @ObservationIgnored private lazy var hotkeyManager = HotkeyManager { [weak self] in self?.panel.toggle() }
    @ObservationIgnored private lazy var settingsWindow = SettingsWindowController(app: self)

    private(set) var hotkeyRegistered = false
    var isPaused = false {
        didSet { monitor.isPaused = isPaused }
    }

    override init() {
        settings = AppSettings()
        store = HistoryStore(maxUnpinnedItems: settings.maxItems)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Tanpa ikon di Dock, juga saat dijalankan lewat `swift run`.
        NSApp.setActivationPolicy(.accessory)
        syncIgnoredApps()
        monitor.start()
        Log.paste.notice("launch v\(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?", privacy: .public): accessibilityTrusted=\(PasteService.isAccessibilityTrusted), autoPaste=\(self.settings.autoPaste)")

        hotkeyRegistered = hotkeyManager.register(settings.hotkey)
        Log.paste.notice("hotkey \(self.settings.hotkey.displayString, privacy: .public) registered=\(self.hotkeyRegistered)")
        setUpLaunchAtLogin()
        panel.model.onOpenSettings = { [weak self] in
            self?.panel.hide()
            self?.openSettings()
        }
    }

    /// "Buka saat login" menyala otomatis di pembukaan pertama, jadi user tidak
    /// perlu mengaturnya. Hanya sekali: jika user mematikannya, tetap mati.
    /// Jika app dipindah (mis. ke /Applications), pendaftarannya diperbarui
    /// agar macOS membuka salinan yang baru.
    private func setUpLaunchAtLogin() {
        let path = Bundle.main.bundlePath
        do {
            if !settings.didAutoEnableLaunchAtLogin {
                if !LaunchAtLogin.isEnabled { try LaunchAtLogin.set(true) }
                settings.didAutoEnableLaunchAtLogin = true
                settings.launchAtLoginPath = path
                Log.paste.notice("launchAtLogin: auto-enabled, status=\(LaunchAtLogin.status.rawValue)")
            } else if LaunchAtLogin.isEnabled, settings.launchAtLoginPath != path {
                try LaunchAtLogin.set(false)
                try LaunchAtLogin.set(true)
                settings.launchAtLoginPath = path
                Log.paste.notice("launchAtLogin: re-registered for \(path, privacy: .public), status=\(LaunchAtLogin.status.rawValue)")
            }
        } catch {
            // Coba lagi di pembukaan berikutnya.
            Log.paste.error("launchAtLogin: gagal: \(error.localizedDescription, privacy: .public)")
        }
    }

    func openSettings() {
        settingsWindow.show()
    }

    // MARK: - Shortcut

    /// Mengganti shortcut. Jika gagal (dipakai app lain), shortcut lama dipulihkan.
    func setHotkey(_ new: Hotkey) -> Bool {
        let old = settings.hotkey
        if hotkeyManager.register(new) {
            settings.hotkey = new
            hotkeyRegistered = true
            return true
        }
        hotkeyRegistered = hotkeyManager.register(old)
        return false
    }

    /// Melepas shortcut sementara, agar bisa direkam di Pengaturan.
    func suspendHotkey() {
        hotkeyManager.unregister()
    }

    func resumeHotkeyIfNeeded() {
        if hotkeyManager.current == nil {
            hotkeyRegistered = hotkeyManager.register(settings.hotkey)
        }
    }

    // MARK: - Riwayat & privasi

    func setMaxItems(_ count: Int) {
        settings.maxItems = count
        store.maxUnpinnedItems = count
    }

    func addIgnoredApp(at url: URL) {
        guard let bundleID = Bundle(url: url)?.bundleIdentifier,
              !settings.ignoredApps.contains(where: { $0.bundleID == bundleID }) else { return }
        let name = FileManager.default.displayName(atPath: url.path)
            .replacingOccurrences(of: ".app", with: "")
        settings.ignoredApps.append(IgnoredApp(bundleID: bundleID, name: name))
        settings.ignoredApps.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        syncIgnoredApps()
    }

    func removeIgnoredApp(_ app: IgnoredApp) {
        settings.ignoredApps.removeAll { $0.bundleID == app.bundleID }
        syncIgnoredApps()
    }

    private func syncIgnoredApps() {
        monitor.ignoredBundleIDs = Set(settings.ignoredApps.map(\.bundleID))
    }
}

/// Menu di ikon menu bar.
struct MenuContent: View {
    @Bindable var app: AppDelegate

    var body: some View {
        Button("Tampilkan riwayat  \(app.settings.hotkey.displayString)") { app.panel.show() }

        if !app.hotkeyRegistered {
            Text("⚠️ Shortcut \(app.settings.hotkey.displayString) gagal didaftarkan")
        }

        Text("\(app.store.items.count) item tersimpan")

        Divider()

        Toggle("Paste otomatis", isOn: Binding(
            get: { app.settings.autoPaste },
            set: { app.settings.autoPaste = $0 }
        ))

        if app.settings.autoPaste && !PasteService.isAccessibilityTrusted {
            Button("⚠️ Beri izin Accessibility…") { PasteService.requestAccessibility() }
        }

        Toggle("Jeda perekaman", isOn: $app.isPaused)

        Button("Clear all (kecuali yang di-pin)") { app.store.clearUnpinned() }
            .disabled(app.store.items.allSatisfy(\.isPinned))

        Divider()

        Button("Pengaturan…") { app.openSettings() }
            .keyboardShortcut(",")

        Button("Keluar dari ClipHistory") { NSApp.terminate(nil) }
            .keyboardShortcut("q")
    }
}
