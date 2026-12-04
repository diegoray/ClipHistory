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
            window.identifier = .settingsWindow
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        window?.title = app.settings.strings.settingsWindowTitle
        // App menu bar tidak aktif secara default; aktifkan agar jendela di depan.
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

extension NSUserInterfaceItemIdentifier {
    static let settingsWindow = NSUserInterfaceItemIdentifier("ClipHistorySettings")
}

struct SettingsView: View {
    /// Cukup tinggi agar tab Umum tampil utuh tanpa perlu digulir.
    static let height: CGFloat = 560

    let app: AppDelegate

    var body: some View {
        let s = app.settings.strings
        TabView {
            GeneralSettingsView(app: app)
                .tabItem { Label(s.tabGeneral, systemImage: "gearshape") }
            PrivacySettingsView(app: app)
                .tabItem { Label(s.tabPrivacy, systemImage: "hand.raised") }
        }
        .frame(width: 500, height: Self.height)
        .onChange(of: app.settings.language) { _, language in
            // Judul jendela ikut berganti bahasa.
            NSApp.windows.first { $0.identifier == .settingsWindow }?.title = language.strings.settingsWindowTitle
        }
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
        let s = app.settings.strings
        Form {
            Section(s.languageSection) {
                Picker(s.languageLabel, selection: Binding(
                    get: { app.settings.language },
                    set: { app.settings.language = $0 }
                )) {
                    ForEach(AppLanguage.allCases) { language in
                        Text(language.displayName).tag(language)
                    }
                }
            }

            Section(s.panelSection) {
                LabeledContent(s.shortcut) {
                    ShortcutRecorder(app: app)
                }

                Toggle(isOn: Binding(
                    get: { app.settings.autoPaste },
                    set: { app.settings.autoPaste = $0 }
                )) {
                    Text(s.autoPaste)
                    Text(s.autoPasteDescription)
                }

                if app.settings.autoPaste && !accessibilityTrusted {
                    HStack {
                        Label(s.needsAccessibility, systemImage: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                        Spacer()
                        Button(s.grantAccess) { PasteService.requestAccessibility() }
                    }
                }
            }

            Section {
                Picker(s.keepAtMost, selection: Binding(
                    get: { app.settings.maxItems },
                    set: { app.setMaxItems($0) }
                )) {
                    ForEach(AppSettings.maxItemChoices, id: \.self) { count in
                        Text(s.itemCount(count)).tag(count)
                    }
                }
            } header: {
                Text(s.historySection)
            } footer: {
                Text(s.historyFooter)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(s.systemSection) {
                Toggle(s.launchAtLogin, isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, newValue in setLaunchAtLogin(newValue) }

                if launchNeedsApproval {
                    HStack {
                        Text(s.needsLoginApproval)
                            .foregroundStyle(.orange)
                        Spacer()
                        Button(s.openLoginItems) { LaunchAtLogin.openLoginItemsSettings() }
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
            launchError = app.settings.strings.changeFailed(error.localizedDescription)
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
        let s = app.settings.strings
        Form {
            Section {
                if app.settings.ignoredApps.isEmpty {
                    Text(s.noIgnoredApps)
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
                        .help(s.removeFromList)
                    }
                }
                Button(s.addApp, action: chooseApp)
            } header: {
                Text(s.ignoredAppsHeader)
            } footer: {
                Text(s.ignoredAppsFooter)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section(s.dataSection) {
                Toggle(s.pauseRecording, isOn: Binding(
                    get: { app.isPaused },
                    set: { app.isPaused = $0 }
                ))
                LabeledContent(s.saved, value: s.itemCount(app.store.items.count))
                HStack {
                    Button(s.openDataFolder) {
                        NSWorkspace.shared.open(app.store.directory)
                    }
                    Spacer()
                    Button(s.deleteAllHistory, role: .destructive) {
                        confirmDeleteAll = true
                    }
                    .disabled(app.store.items.isEmpty)
                }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(
            s.deleteAllConfirmTitle,
            isPresented: $confirmDeleteAll
        ) {
            Button(s.deleteItems(app.store.items.count), role: .destructive) {
                app.store.removeAll()
            }
        } message: {
            Text(s.deleteAllConfirmMessage)
        }
    }

    private func chooseApp() {
        let panel = NSOpenPanel()
        panel.title = app.settings.strings.chooseIgnoredApp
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
