import AppKit
import Foundation
import Testing
@testable import ClipHistoryCore

@MainActor
struct HistoryStoreTests {
    let dir: URL

    init() {
        dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipHistoryTests-\(UUID().uuidString)", isDirectory: true)
    }

    private func makeStore(max: Int = 50) -> HistoryStore {
        HistoryStore(directory: dir, maxUnpinnedItems: max)
    }

    @Test func newestItemIsFirst() {
        let store = makeStore()
        store.add(.text("satu"))
        store.add(.text("dua"))
        #expect(store.items.map(\.text) == ["dua", "satu"])
    }

    @Test func duplicateMovesToTopWithoutCopy() {
        let store = makeStore()
        store.add(.text("a"))
        store.add(.text("b"))
        store.add(.text("a"))
        #expect(store.items.map(\.text) == ["a", "b"])
    }

    @Test func limitDropsOldestUnpinned() {
        let store = makeStore(max: 3)
        for i in 1...5 { store.add(.text("item \(i)")) }
        #expect(store.items.map(\.text) == ["item 5", "item 4", "item 3"])
    }

    @Test func pinnedItemsDoNotCountTowardLimit() {
        let store = makeStore(max: 2)
        let pinned = store.add(.text("penting"))
        store.togglePin(id: pinned.id)
        for i in 1...4 { store.add(.text("item \(i)")) }
        #expect(store.items.count == 3)
        #expect(store.items.contains { $0.text == "penting" && $0.isPinned })
    }

    @Test func clearAllKeepsPinned() {
        let store = makeStore()
        let pinned = store.add(.text("penting"))
        store.togglePin(id: pinned.id)
        store.add(.text("biasa"))
        store.clearUnpinned()
        #expect(store.items.map(\.text) == ["penting"])
    }

    @Test func deleteRemovesItemAndImageFile() throws {
        let store = makeStore()
        let item = store.add(.image(Data([0x89, 0x50, 0x4E, 0x47])))
        let url = try #require(store.imageURL(for: item))
        #expect(FileManager.default.fileExists(atPath: url.path))
        store.delete(id: item.id)
        #expect(store.items.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
    }

    @Test func historySurvivesRestart() {
        let first = makeStore()
        let item = first.add(.url("https://example.com"))
        first.togglePin(id: item.id)
        first.add(.files(["/tmp/a.txt"]))

        let reopened = makeStore()
        #expect(reopened.items.count == 2)
        #expect(reopened.items[0].filePaths == ["/tmp/a.txt"])
        #expect(reopened.items[1].kind == .url)
        #expect(reopened.items[1].isPinned)
    }

    @Test func removeAllDeletesPinnedAndImages() throws {
        let store = makeStore()
        let pinned = store.add(.text("penting"))
        store.togglePin(id: pinned.id)
        let image = store.add(.image(Data([1, 2, 3])))
        let url = try #require(store.imageURL(for: image))
        store.removeAll()
        #expect(store.items.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        #expect(makeStore().items.isEmpty)
    }

    @Test func corruptFileStartsEmpty() throws {
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try Data("bukan json".utf8).write(to: dir.appendingPathComponent("history.json"))
        let store = makeStore()
        #expect(store.items.isEmpty)
        store.add(.text("baru"))
        #expect(makeStore().items.map(\.text) == ["baru"])
    }
}

@MainActor
struct PasteboardReaderTests {
    private func pasteboard() -> NSPasteboard {
        let pb = NSPasteboard(name: .init("ClipHistoryTests-\(UUID().uuidString)"))
        pb.clearContents()
        return pb
    }

    @Test func readsPlainText() {
        let pb = pasteboard()
        pb.setString("halo dunia", forType: .string)
        #expect(PasteboardReader.read(from: pb) == .text("halo dunia"))
    }

    @Test func detectsURL() {
        let pb = pasteboard()
        pb.setString("  https://github.com/apple  \n", forType: .string)
        #expect(PasteboardReader.read(from: pb) == .url("https://github.com/apple"))
    }

    @Test func sentenceWithLinkIsText() {
        #expect(!PasteboardReader.isWebURL("lihat https://github.com"))
        #expect(!PasteboardReader.isWebURL("ftp://example.com"))
        #expect(PasteboardReader.isWebURL("http://localhost:3000/a?b=1"))
    }

    @Test func ignoresPasswordManagerContent() {
        let pb = pasteboard()
        pb.declareTypes([.string, .init("org.nspasteboard.ConcealedType")], owner: nil)
        pb.setString("rahasia123", forType: .string)
        #expect(PasteboardReader.read(from: pb) == nil)
    }

    @Test func ignoresWhitespaceOnly() {
        let pb = pasteboard()
        pb.setString("   \n ", forType: .string)
        #expect(PasteboardReader.read(from: pb) == nil)
    }

    @Test func readsFileURLs() {
        let pb = pasteboard()
        pb.writeObjects([URL(fileURLWithPath: "/tmp/laporan.pdf") as NSURL])
        #expect(PasteboardReader.read(from: pb) == .files(["/tmp/laporan.pdf"]))
    }

    @Test func monitorRecordsChangesOnly() {
        let pb = pasteboard()
        pb.setString("sebelum app jalan", forType: .string)
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipHistoryTests-\(UUID().uuidString)", isDirectory: true)
        let store = HistoryStore(directory: dir)
        let monitor = ClipboardMonitor(store: store, pasteboard: pb)

        monitor.poll()
        #expect(store.items.isEmpty)

        pb.clearContents()
        pb.setString("baru di-copy", forType: .string)
        monitor.poll()
        #expect(store.items.map(\.text) == ["baru di-copy"])

        monitor.isPaused = true
        pb.clearContents()
        pb.setString("saat dijeda", forType: .string)
        monitor.poll()
        #expect(store.items.count == 1)
    }

    @Test func monitorSkipsIgnoredApps() {
        let pb = pasteboard()
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipHistoryTests-\(UUID().uuidString)", isDirectory: true)
        let store = HistoryStore(directory: dir)
        let monitor = ClipboardMonitor(store: store, pasteboard: pb)
        monitor.ignoredBundleIDs = ["com.bitwarden.desktop"]

        monitor.frontmostAppProvider = { "com.bitwarden.desktop" }
        pb.clearContents()
        pb.setString("dari password manager", forType: .string)
        monitor.poll()
        #expect(store.items.isEmpty)

        monitor.frontmostAppProvider = { "com.apple.TextEdit" }
        pb.clearContents()
        pb.setString("dari TextEdit", forType: .string)
        monitor.poll()
        #expect(store.items.map(\.text) == ["dari TextEdit"])
        #expect(store.items.first?.sourceAppBundleID == "com.apple.TextEdit")
    }
}
