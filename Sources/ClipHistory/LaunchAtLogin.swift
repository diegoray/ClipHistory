import ServiceManagement

/// "Buka saat login" lewat API resmi `SMAppService` (macOS 13+).
@MainActor
enum LaunchAtLogin {
    static var status: SMAppService.Status {
        SMAppService.mainApp.status
    }

    static var isEnabled: Bool {
        status == .enabled
    }

    /// Perlu persetujuan user di System Settings → General → Login Items.
    static var requiresApproval: Bool {
        status == .requiresApproval
    }

    static func set(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }

    static func openLoginItemsSettings() {
        SMAppService.openSystemSettingsLoginItems()
    }
}
