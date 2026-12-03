import Foundation

/// Menentukan item apa yang tampil di panel, dan urutannya.
public enum HistoryFilter {
    /// Item yang di-pin tampil paling atas, lalu sisanya (terbaru dulu).
    /// `query` kosong = tampilkan semua.
    public static func apply(_ items: [ClipboardItem], query: String) -> [ClipboardItem] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let matched = q.isEmpty ? items : items.filter { $0.matches(q) }
        return matched.filter(\.isPinned) + matched.filter { !$0.isPinned }
    }
}

extension ClipboardItem {
    /// Pencarian tanpa membedakan huruf besar/kecil.
    public func matches(_ query: String) -> Bool {
        if let text, text.localizedCaseInsensitiveContains(query) { return true }
        if let filePaths, filePaths.contains(where: { $0.localizedCaseInsensitiveContains(query) }) { return true }
        if kind == .image, "gambar image".localizedCaseInsensitiveContains(query) { return true }
        return false
    }
}
