import ClipHistoryCore
import Foundation
import Observation

/// State panel riwayat: teks pencarian, item terpilih, dan aksinya.
@MainActor
@Observable
final class PanelViewModel {
    let store: HistoryStore
    let settings: AppSettings

    var query = "" {
        didSet { if query != oldValue { selectedIndex = 0 } }
    }
    var selectedIndex = 0
    /// Bertambah setiap panel dibuka; dipakai view untuk fokus & scroll ke atas.
    private(set) var openCount = 0
    private(set) var openedAt = Date()
    /// Status izin Accessibility, dicek ulang setiap panel dibuka.
    private(set) var isAccessibilityTrusted = PasteService.isAccessibilityTrusted

    /// Dipanggil saat user memilih item (Enter / klik).
    var onChoose: (ClipboardItem) -> Void = { _ in }
    /// Dipanggil saat user mengklik banner izin Accessibility.
    var onRequestAccessibility: () -> Void = {}
    /// Dipanggil saat user mengklik ikon ⚙︎ di panel.
    var onOpenSettings: () -> Void = {}

    init(store: HistoryStore, settings: AppSettings) {
        self.store = store
        self.settings = settings
    }

    /// `true` = memilih item langsung mem-paste; `false` = hanya menyalin.
    var willAutoPaste: Bool {
        settings.autoPaste && isAccessibilityTrusted
    }

    /// Paste otomatis diinginkan tapi izinnya belum ada.
    var needsAccessibility: Bool {
        settings.autoPaste && !isAccessibilityTrusted
    }

    var visibleItems: [ClipboardItem] {
        HistoryFilter.apply(store.items, query: query)
    }

    var selectedItem: ClipboardItem? {
        let items = visibleItems
        return items.indices.contains(selectedIndex) ? items[selectedIndex] : nil
    }

    func resetForOpen() {
        query = ""
        selectedIndex = 0
        openedAt = Date()
        isAccessibilityTrusted = PasteService.isAccessibilityTrusted
        openCount += 1
    }

    func moveSelection(by delta: Int) {
        let count = visibleItems.count
        guard count > 0 else { return }
        selectedIndex = min(max(selectedIndex + delta, 0), count - 1)
    }

    func choose(_ item: ClipboardItem) {
        onChoose(item)
    }

    func chooseSelected() {
        if let item = selectedItem { choose(item) }
    }

    func delete(_ item: ClipboardItem) {
        store.delete(id: item.id)
        selectedIndex = min(selectedIndex, max(visibleItems.count - 1, 0))
    }

    func deleteSelected() {
        if let item = selectedItem { delete(item) }
    }

    /// Pin/unpin; pilihan tetap mengikuti item yang sama walau urutannya pindah.
    func togglePin(_ item: ClipboardItem) {
        store.togglePin(id: item.id)
        if let index = visibleItems.firstIndex(where: { $0.id == item.id }) {
            selectedIndex = index
        }
    }

    func togglePinSelected() {
        if let item = selectedItem { togglePin(item) }
    }

    func clearAll() {
        store.clearUnpinned()
        selectedIndex = 0
    }
}
