import Foundation
import Observation

/// Menyimpan riwayat clipboard di memori dan di disk
/// (`history.json` + folder `images/` dan `rich/`).
@MainActor
@Observable
public final class HistoryStore {
    /// Urutan terbaru di depan.
    public private(set) var items: [ClipboardItem] = []

    /// Jumlah maksimum item yang tidak di-pin. Item yang di-pin tidak dihitung.
    public var maxUnpinnedItems: Int {
        didSet { trimToLimit(); save() }
    }

    public let directory: URL
    private var historyURL: URL { directory.appendingPathComponent("history.json") }
    public var imagesDirectory: URL { directory.appendingPathComponent("images", isDirectory: true) }
    public var richDirectory: URL { directory.appendingPathComponent("rich", isDirectory: true) }

    public init(directory: URL = HistoryStore.defaultDirectory(), maxUnpinnedItems: Int = 50) {
        self.directory = directory
        self.maxUnpinnedItems = maxUnpinnedItems
        try? FileManager.default.createDirectory(at: imagesDirectory, withIntermediateDirectories: true)
        try? FileManager.default.createDirectory(at: richDirectory, withIntermediateDirectories: true)
        load()
    }

    /// `~/Library/Application Support/ClipHistory/`
    public nonisolated static func defaultDirectory() -> URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        return base.appendingPathComponent("ClipHistory", isDirectory: true)
    }

    // MARK: - Mengubah riwayat

    /// Menambahkan isi clipboard baru. Jika isinya sudah ada, item lama
    /// dipindah ke paling atas (status pin tetap).
    @discardableResult
    public func add(_ content: CapturedContent, sourceAppBundleID: String? = nil, now: Date = Date()) -> ClipboardItem {
        let hash = content.contentHash

        if let index = items.firstIndex(where: { $0.contentHash == hash }) {
            var existing = items.remove(at: index)
            existing.createdAt = now
            if sourceAppBundleID != nil { existing.sourceAppBundleID = sourceAppBundleID }
            if case .text(_, let rich) = content, rich != richText(for: existing) {
                // Format terbaru yang disimpan.
                removeRichFiles(of: existing)
                writeRich(rich, into: &existing)
            }
            items.insert(existing, at: 0)
            save()
            return existing
        }

        var item = ClipboardItem(
            kind: content.kind,
            sourceAppBundleID: sourceAppBundleID,
            createdAt: now,
            contentHash: hash
        )
        switch content {
        case .text(let s, let rich):
            item.text = s
            writeRich(rich, into: &item)
        case .url(let s):
            item.text = s
        case .files(let paths):
            item.filePaths = paths
        case .image(let png):
            let fileName = "\(item.id.uuidString).png"
            do {
                try png.write(to: imagesDirectory.appendingPathComponent(fileName), options: .atomic)
                item.imageFile = fileName
            } catch {
                NSLog("ClipHistory: gagal menyimpan gambar: \(error)")
            }
        }

        items.insert(item, at: 0)
        trimToLimit()
        save()
        return item
    }

    public func delete(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        let removed = items.remove(at: index)
        removeFiles(of: removed)
        save()
    }

    public func togglePin(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].isPinned.toggle()
        trimToLimit()
        save()
    }

    /// Seperti "Clear all" di Windows: hapus semua kecuali yang di-pin.
    public func clearUnpinned() {
        let removed = items.filter { !$0.isPinned }
        items.removeAll { !$0.isPinned }
        for item in removed { removeFiles(of: item) }
        save()
    }

    /// Hapus seluruh riwayat, termasuk item yang di-pin.
    public func removeAll() {
        let removed = items
        items.removeAll()
        for item in removed { removeFiles(of: item) }
        save()
    }

    public func imageURL(for item: ClipboardItem) -> URL? {
        item.imageFile.map { imagesDirectory.appendingPathComponent($0) }
    }

    /// Format teks yang tersimpan, atau `nil` untuk teks polos.
    public func richText(for item: ClipboardItem) -> RichText? {
        let rtf = item.rtfFile.flatMap { try? Data(contentsOf: richDirectory.appendingPathComponent($0)) }
        let html = item.htmlFile.flatMap { try? Data(contentsOf: richDirectory.appendingPathComponent($0)) }
        let rich = RichText(rtf: rtf, html: html)
        return rich.isEmpty ? nil : rich
    }

    // MARK: - Internal

    private func trimToLimit() {
        var unpinnedSeen = 0
        var kept: [ClipboardItem] = []
        var removed: [ClipboardItem] = []
        for item in items {
            if item.isPinned {
                kept.append(item)
            } else if unpinnedSeen < maxUnpinnedItems {
                unpinnedSeen += 1
                kept.append(item)
            } else {
                removed.append(item)
            }
        }
        guard !removed.isEmpty else { return }
        items = kept
        for item in removed { removeFiles(of: item) }
    }

    /// Hapus file gambar dan file format milik item.
    private func removeFiles(of item: ClipboardItem) {
        if let url = imageURL(for: item) {
            try? FileManager.default.removeItem(at: url)
        }
        removeRichFiles(of: item)
    }

    private func removeRichFiles(of item: ClipboardItem) {
        for name in [item.rtfFile, item.htmlFile].compactMap({ $0 }) {
            try? FileManager.default.removeItem(at: richDirectory.appendingPathComponent(name))
        }
    }

    /// Menulis format teks ke folder `rich/` dan mencatat nama filenya di item.
    private func writeRich(_ rich: RichText?, into item: inout ClipboardItem) {
        item.rtfFile = nil
        item.htmlFile = nil
        guard let rich else { return }
        let id = item.id.uuidString
        func write(_ data: Data?, ext: String) -> String? {
            guard let data else { return nil }
            let name = "\(id).\(ext)"
            do {
                try data.write(to: richDirectory.appendingPathComponent(name), options: .atomic)
                return name
            } catch {
                NSLog("ClipHistory: gagal menyimpan format teks: \(error)")
                return nil
            }
        }
        item.rtfFile = write(rich.rtf, ext: "rtf")
        item.htmlFile = write(rich.html, ext: "html")
    }

    private func load() {
        guard let data = try? Data(contentsOf: historyURL) else { return }
        do {
            items = try Self.decoder.decode([ClipboardItem].self, from: data)
        } catch {
            // File rusak: simpan cadangannya lalu mulai dari kosong.
            let backup = directory.appendingPathComponent("history.corrupt-\(Int(Date().timeIntervalSince1970)).json")
            try? FileManager.default.moveItem(at: historyURL, to: backup)
            NSLog("ClipHistory: history.json rusak, dicadangkan ke \(backup.lastPathComponent): \(error)")
            items = []
        }
    }

    private func save() {
        do {
            let data = try Self.encoder.encode(items)
            try data.write(to: historyURL, options: .atomic)
        } catch {
            NSLog("ClipHistory: gagal menyimpan riwayat: \(error)")
        }
    }

    private static let encoder: JSONEncoder = {
        let e = JSONEncoder()
        e.dateEncodingStrategy = .iso8601
        e.outputFormatting = [.prettyPrinted]
        return e
    }()

    private static let decoder: JSONDecoder = {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }()
}
