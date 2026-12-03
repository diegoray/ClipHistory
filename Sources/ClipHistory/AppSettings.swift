import ClipHistoryCore
import Foundation
import Observation

/// App yang isi clipboard-nya tidak direkam.
struct IgnoredApp: Codable, Identifiable, Hashable {
    var bundleID: String
    var name: String
    var id: String { bundleID }
}

/// Pengaturan yang disimpan di UserDefaults.
@MainActor
@Observable
final class AppSettings {
    static let maxItemChoices = [25, 50, 100, 200]

    private let defaults: UserDefaults

    /// Bahasa tampilan. Berlaku langsung tanpa restart.
    var language: AppLanguage {
        didSet { defaults.set(language.rawValue, forKey: Keys.language) }
    }

    /// Teks UI dalam bahasa yang dipilih.
    var strings: Strings { language.strings }

    /// Pilih item → langsung di-paste ke app aktif (seperti Windows + V).
    /// Jika `false`, item hanya disalin ke clipboard.
    var autoPaste: Bool {
        didSet { defaults.set(autoPaste, forKey: Keys.autoPaste) }
    }

    /// Jumlah maksimum item yang tidak di-pin.
    var maxItems: Int {
        didSet { defaults.set(maxItems, forKey: Keys.maxItems) }
    }

    var hotkey: Hotkey {
        didSet { save(hotkey, forKey: Keys.hotkey) }
    }

    /// `true` setelah "Buka saat login" pernah dinyalakan otomatis (sekali saja,
    /// di pembukaan pertama). Jika user mematikannya, app tidak menyalakannya lagi.
    var didAutoEnableLaunchAtLogin: Bool {
        didSet { defaults.set(didAutoEnableLaunchAtLogin, forKey: Keys.didAutoEnableLaunchAtLogin) }
    }

    /// Lokasi app saat "Buka saat login" terakhir didaftarkan.
    var launchAtLoginPath: String? {
        didSet { defaults.set(launchAtLoginPath, forKey: Keys.launchAtLoginPath) }
    }

    var ignoredApps: [IgnoredApp] {
        didSet { save(ignoredApps, forKey: Keys.ignoredApps) }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [Keys.autoPaste: true, Keys.maxItems: 50])
        autoPaste = defaults.bool(forKey: Keys.autoPaste)
        language = defaults.string(forKey: Keys.language).flatMap(AppLanguage.init(rawValue:)) ?? .indonesian
        maxItems = defaults.integer(forKey: Keys.maxItems)
        hotkey = Self.load(Hotkey.self, from: defaults, forKey: Keys.hotkey) ?? .default
        ignoredApps = Self.load([IgnoredApp].self, from: defaults, forKey: Keys.ignoredApps) ?? []
        didAutoEnableLaunchAtLogin = defaults.bool(forKey: Keys.didAutoEnableLaunchAtLogin)
        launchAtLoginPath = defaults.string(forKey: Keys.launchAtLoginPath)
    }

    private func save<T: Encodable>(_ value: T, forKey key: String) {
        if let data = try? JSONEncoder().encode(value) {
            defaults.set(data, forKey: key)
        }
    }

    private static func load<T: Decodable>(_ type: T.Type, from defaults: UserDefaults, forKey key: String) -> T? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    private enum Keys {
        static let autoPaste = "autoPaste"
        static let language = "language"
        static let maxItems = "maxItems"
        static let hotkey = "hotkey"
        static let ignoredApps = "ignoredApps"
        static let didAutoEnableLaunchAtLogin = "didAutoEnableLaunchAtLogin"
        static let launchAtLoginPath = "launchAtLoginPath"
    }
}
