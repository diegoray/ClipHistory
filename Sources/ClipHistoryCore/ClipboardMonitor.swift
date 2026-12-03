import AppKit

/// Mengecek clipboard secara berkala. macOS tidak mengirim notifikasi saat
/// clipboard berubah, jadi `changeCount` di-poll (cara standar, sangat murah).
@MainActor
public final class ClipboardMonitor {
    public var isPaused = false
    /// Bundle ID app yang isi clipboard-nya tidak direkam (mis. password manager).
    public var ignoredBundleIDs: Set<String> = []
    /// App yang sedang aktif saat clipboard berubah. Bisa diganti untuk test.
    public var frontmostAppProvider: () -> String? = {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    private let pasteboard: NSPasteboard
    private let store: HistoryStore
    private let interval: TimeInterval
    private var timer: Timer?
    private var lastChangeCount: Int

    public init(store: HistoryStore, pasteboard: NSPasteboard = .general, interval: TimeInterval = 0.5) {
        self.store = store
        self.pasteboard = pasteboard
        self.interval = interval
        // Isi clipboard saat app baru dibuka tidak ikut direkam.
        self.lastChangeCount = pasteboard.changeCount
    }

    public func start() {
        guard timer == nil else { return }
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.poll() }
        }
        timer.tolerance = interval / 5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
    }

    public func stop() {
        timer?.invalidate()
        timer = nil
    }

    /// Cek satu kali. Dipanggil timer; bisa juga dipanggil manual (test).
    public func poll() {
        let count = pasteboard.changeCount
        guard count != lastChangeCount else { return }
        lastChangeCount = count
        guard !isPaused else { return }
        let source = frontmostAppProvider()
        if let source, ignoredBundleIDs.contains(source) { return }
        guard let content = PasteboardReader.read(from: pasteboard) else { return }
        store.add(content, sourceAppBundleID: source)
    }
}
