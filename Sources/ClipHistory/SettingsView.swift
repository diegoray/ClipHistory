import AppKit
import ClipHistoryCore
import SwiftUI
import UniformTypeIdentifiers

/// Jendela Pengaturan (dibuka dari menu bar atau ikon ⚙︎ di panel).
@MainActor
final class SettingsWindowController {
    private unowned let app: AppDelegate
    private var window: NSWindow?

    init(app: AppDelegate) {
        self.app = app
    }

    func show() {
        if window == nil {
            let hosting = NSHostingController(rootView: SettingsView(app: app))
            let window = NSWindow(contentViewController: hosting)
            window.title = "Pengaturan ClipHistory"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        // App menu bar tidak aktif secara default; aktifkan agar jendela di depan.
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    let app: AppDelegate

    var body: some View {
        TabView {
            GeneralSettingsView(app: app)
                .tabItem { Label("Umum", systemImage: "gearshape") }
            PrivacySettingsView(app: app)
                .tabItem { Label("Privasi & Data", systemImage: "hand.raised") }
        }
        .frame(width: 500, height: 440)
    }
}

// MARK: - Umum

private struct GeneralSettingsView: View {
    let app: AppDelegate
    @State private var accessibilityTrusted = PasteService.isAccessibilityTrusted
    @State private var launchAtLogin = LaunchAtLogin.isEnabled
    @State private var launchNeedsApproval = LaunchAtLogin.requiresApproval
    @State private var launchError: String?

    var body: some View {
        Form {
            Section("Panel") {
                LabeledContent("Shortcut") {
                    ShortcutRecorder(app: app)
                }

                Toggle(isOn: Binding(
                    get: { app.settings.autoPaste },
                    set: { app.settings.autoPaste = $0 }
                )) {
                    Text("Paste otomatis")
                    Text("Memilih item langsung mem-paste ke app yang sedang dipakai. Jika mati, item hanya disalin.")
                }

                if app.settings.autoPaste && !accessibilityTrusted {
                    HStack {
                        Label("Butuh izin Accessibility", systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Spacer()
                        Button("Beri izin…") { PasteService.requestAccessibility() }
                    }
                }
            }

            Section {
                Picker("Simpan maksimal", selection: Binding(
                    get: { app.settings.maxItems },
                    set: { app.setMaxItems($0) }
                )) {
                    ForEach(AppSettings.maxItemChoices, id: \.self) { count in
                        Text("\(count) item").tag(count)
                    }
                }
            } header: {
                Text("Riwayat")
            } footer: {
                Text("Item yang di-pin tidak dihitung. Mengurangi jumlah langsung menghapus item paling lama.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Sistem") {
                Toggle("Buka ClipHistory saat login", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in setLaunchAtLogin(newValue) }

                if launchNeedsApproval {
                    HStack {
                        Text("Perlu disetujui di Login Items")
                            .foregroundStyle(.orange)
                        Spacer()
                        Button("Buka Login Items…") { LaunchAtLogin.openLoginItemsSettings() }
                    }
                }
                if let launchError {
                    Text(launchError)
                        .font(.caption)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
        .task {
            // Izin bisa diubah user di System Settings kapan saja.
            while !Task.isCancelled {
                accessibilityTrusted = PasteService.isAccessibilityTrusted
                launchNeedsApproval = LaunchAtLogin.requiresApproval
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }

    private func setLaunchAtLogin(_ enabled: Bool) {
        guard enabled != LaunchAtLogin.isEnabled else { return }
        do {
            try LaunchAtLogin.set(enabled)
            launchError = nil
        } catch {
            launchError = "Gagal mengubah: \(error.localizedDescription)"
            launchAtLogin = LaunchAtLogin.isEnabled
        }
        launchNeedsApproval = LaunchAtLogin.requiresApproval
    }
}

// MARK: - Privasi & Data

private struct PrivacySettingsView: View {
    let app: AppDelegate
    @State private var confirmDeleteAll = false

    var body: some View {
        Form {
            Section {
                if app.settings.ignoredApps.isEmpty {
                    Text("Belum ada. Semua app direkam.")
                        .foregroundStyle(.secondary)
                }
                ForEach(app.settings.ignoredApps) { ignored in
                    HStack {
                        AppIconView(bundleID: ignored.bundleID)
                        Text(ignored.name)
                        Spacer()
                        Button {
                            app.removeIgnoredApp(ignored)
                        } label: {
                            Image(systemName: "minus.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                        .buttonStyle(.plain)
                        .help("Hapus dari daftar")
                    }
                }
                Button("Tambah app…", action: chooseApp)
            } header: {
                Text("Jangan rekam dari app ini")
            } footer: {
                Text("Isi dari password manager yang menandai datanya rahasia (1Password, Bitwarden, dll.) sudah otomatis tidak direkam.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section("Data") {
                Toggle("Jeda perekaman", isOn: Binding(
                    get: { app.isPaused },
                    set: { app.isPaused = $0 }
                ))
                LabeledContent("Tersimpan", value: "\(app.store.items.count) item")
                HStack {
                    Button("Buka folder data") {
                        NSWorkspace.shared.open(app.store.directory)
                    }
                    Spacer()
                    Button("Hapus semua riwayat…", role: .destructive) {
                        confirmDeleteAll = true
                    }
                    .disabled(app.store.items.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            "Hapus semua riwayat?",
            isPresented: $confirmDeleteAll
        ) {
            Button("Hapus \(app.store.items.count) item", role: .destructive) {
                app.store.removeAll()
            }
        } message: {
            Text("Termasuk item yang di-pin. Tindakan ini tidak bisa dibatalkan.")
        }
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.title = "Pilih app yang tidak direkam"
        panel.allowedContentTypes = [.applicationBundle]
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowsMultipleSelection = true
        guard panel.runModal() == .OK else { return }
        for url in panel.urls { app.addIgnoredApp(at: url) }
    }
}

private struct AppIconView: View {
    let bundleID: String

    var body: some View {
        if let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) {
            Image(nsImage: NSWorkspace.shared.icon(forFile: url.path))
                .resizable()
                .frame(width: 18, height: 18)
        } else {
            Image(systemName: "app.dashed")
                .frame(width: 18, height: 18)
        }
    }
}
