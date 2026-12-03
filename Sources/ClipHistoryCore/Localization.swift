import Foundation

/// Bahasa tampilan app. Bisa diganti di Pengaturan dan langsung berlaku.
public enum AppLanguage: String, CaseIterable, Codable, Identifiable, Sendable {
    case indonesian = "id"
    case english = "en"

    public var id: String { rawValue }

    /// Nama bahasa dalam bahasanya sendiri (untuk pilihan di Pengaturan).
    public var displayName: String {
        switch self {
        case .indonesian: "Bahasa Indonesia"
        case .english: "English"
        }
    }

    public var locale: Locale {
        switch self {
        case .indonesian: Locale(identifier: "id_ID")
        case .english: Locale(identifier: "en_US")
        }
    }

    public var strings: Strings { Strings(language: self) }
}

/// Semua teks yang tampil ke user, dalam dua bahasa.
/// Setiap teks ditulis berpasangan: `t("Indonesia", "English")`.
public struct Strings: Sendable {
    public let language: AppLanguage

    public init(language: AppLanguage) {
        self.language = language
    }

    private func t(_ id: String, _ en: String) -> String {
        language == .indonesian ? id : en
    }

    /// "1 item" / "3 items" (bahasa Indonesia tidak memakai bentuk jamak).
    public func itemCount(_ count: Int) -> String {
        language == .english && count != 1 ? "\(count) items" : "\(count) item"
    }

    // MARK: Menu bar

    public func showHistory(_ shortcut: String) -> String { t("Tampilkan riwayat  \(shortcut)", "Show history  \(shortcut)") }
    public func hotkeyFailed(_ shortcut: String) -> String { t("⚠️ Shortcut \(shortcut) gagal didaftarkan", "⚠️ Couldn't register shortcut \(shortcut)") }
    public func itemsSaved(_ count: Int) -> String { t("\(itemCount(count)) tersimpan", "\(itemCount(count)) saved") }
    public var autoPaste: String { t("Paste otomatis", "Paste automatically") }
    public var grantAccessibilityMenu: String { t("⚠️ Beri izin Accessibility…", "⚠️ Grant Accessibility access…") }
    public var pauseRecording: String { t("Jeda perekaman", "Pause recording") }
    public var clearAllExceptPinned: String { t("Clear all (kecuali yang di-pin)", "Clear all (except pinned)") }
    public var settingsMenu: String { t("Pengaturan…", "Settings…") }
    public var quit: String { t("Keluar dari ClipHistory", "Quit ClipHistory") }

    // MARK: Panel

    public var searchPlaceholder: String { t("Cari riwayat…", "Search history…") }
    public var clipboardHeader: String { "Clipboard" }
    public var clearAll: String { "Clear all" }
    public var settings: String { t("Pengaturan", "Settings") }
    public var emptyHistory: String { t("Belum ada yang di-copy.\nCopy sesuatu untuk mulai.", "Nothing copied yet.\nCopy something to get started.") }
    public func noMatches(_ query: String) -> String { t("Tidak ada yang cocok dengan “\(query)”", "No matches for “\(query)”") }
    public var autoPasteInactiveTitle: String { t("Paste otomatis belum aktif", "Automatic paste is off") }
    public var autoPasteInactiveBody: String {
        t("Untuk sementara item hanya disalin. Klik untuk memberi izin Accessibility.",
          "Items are only copied for now. Click to grant Accessibility access.")
    }
    public func footer(autoPaste: Bool) -> String {
        t("↑↓ pilih   ⏎ \(autoPaste ? "paste" : "salin")   ⌘P pin   ⌘⌫ hapus   esc tutup",
          "↑↓ select   ⏎ \(autoPaste ? "paste" : "copy")   ⌘P pin   ⌘⌫ delete   esc close")
    }

    // MARK: Kartu item

    public var imageNotFound: String { t("Gambar tidak ditemukan", "Image not found") }
    public var formatted: String { t("Berformat", "Formatted") }
    public var formattedHelp: String { t("Di-paste dengan format aslinya (bold, warna, font, link)", "Pastes with its original formatting (bold, color, font, links)") }
    public var pinHelp: String { t("Pin (⌘P)", "Pin (⌘P)") }
    public var unpinHelp: String { t("Lepas pin (⌘P)", "Unpin (⌘P)") }
    public var deleteHelp: String { t("Hapus (⌘⌫)", "Delete (⌘⌫)") }
    public var justNow: String { t("baru saja", "just now") }

    // MARK: Pengaturan — Umum

    public var settingsWindowTitle: String { t("Pengaturan ClipHistory", "ClipHistory Settings") }
    public var tabGeneral: String { t("Umum", "General") }
    public var tabPrivacy: String { t("Privasi & Data", "Privacy & Data") }
    public var languageSection: String { t("Bahasa", "Language") }
    public var languageLabel: String { t("Bahasa tampilan", "Display language") }
    public var panelSection: String { "Panel" }
    public var shortcut: String { "Shortcut" }
    public var autoPasteDescription: String {
        t("Memilih item langsung mem-paste ke app yang sedang dipakai. Jika mati, item hanya disalin.",
          "Choosing an item pastes it into the app you're using. When off, items are only copied.")
    }
    public var needsAccessibility: String { t("Butuh izin Accessibility", "Accessibility access needed") }
    public var grantAccess: String { t("Beri izin…", "Grant access…") }
    public var historySection: String { t("Riwayat", "History") }
    public var keepAtMost: String { t("Simpan maksimal", "Keep at most") }
    public var historyFooter: String {
        t("Item yang di-pin tidak dihitung. Mengurangi jumlah langsung menghapus item paling lama.",
          "Pinned items don't count. Lowering the limit removes the oldest items right away.")
    }
    public var systemSection: String { t("Sistem", "System") }
    public var launchAtLogin: String { t("Buka ClipHistory saat login", "Open ClipHistory at login") }
    public var needsLoginApproval: String { t("Perlu disetujui di Login Items", "Needs approval in Login Items") }
    public var openLoginItems: String { t("Buka Login Items…", "Open Login Items…") }
    public func changeFailed(_ reason: String) -> String { t("Gagal mengubah: \(reason)", "Couldn't change: \(reason)") }

    // MARK: Pengaturan — Shortcut

    public var pressShortcut: String { t("Tekan shortcut… (esc batal)", "Press shortcut… (esc to cancel)") }
    public var reset: String { "Reset" }
    public func shortcutInUse(_ shortcut: String) -> String { t("\(shortcut) sedang dipakai app lain.", "\(shortcut) is used by another app.") }
    public var shortcutNeedsModifier: String { t("Pakai minimal satu dari ⌘ ⌃ ⌥, plus satu tombol.", "Use at least one of ⌘ ⌃ ⌥, plus a key.") }

    // MARK: Pengaturan — Privasi & Data

    public var noIgnoredApps: String { t("Belum ada. Semua app direkam.", "None yet. All apps are recorded.") }
    public var removeFromList: String { t("Hapus dari daftar", "Remove from list") }
    public var addApp: String { t("Tambah app…", "Add app…") }
    public var ignoredAppsHeader: String { t("Jangan rekam dari app ini", "Don't record from these apps") }
    public var ignoredAppsFooter: String {
        t("Isi dari password manager yang menandai datanya rahasia (1Password, Bitwarden, dll.) sudah otomatis tidak direkam.",
          "Content that password managers mark as secret (1Password, Bitwarden, etc.) is never recorded.")
    }
    public var dataSection: String { "Data" }
    public var saved: String { t("Tersimpan", "Saved") }
    public var openDataFolder: String { t("Buka folder data", "Open data folder") }
    public var deleteAllHistory: String { t("Hapus semua riwayat…", "Delete all history…") }
    public var deleteAllConfirmTitle: String { t("Hapus semua riwayat?", "Delete all history?") }
    public func deleteItems(_ count: Int) -> String { t("Hapus \(itemCount(count))", "Delete \(itemCount(count))") }
    public var deleteAllConfirmMessage: String {
        t("Termasuk item yang di-pin. Tindakan ini tidak bisa dibatalkan.",
          "Pinned items are included. This can't be undone.")
    }
    public var chooseIgnoredApp: String { t("Pilih app yang tidak direkam", "Choose apps not to record") }
}
