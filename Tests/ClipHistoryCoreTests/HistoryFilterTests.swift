import AppKit
import Foundation
import Testing
@testable import ClipHistoryCore

@MainActor
struct HistoryFilterTests {
    private func item(_ text: String, pinned: Bool = false) -> ClipboardItem {
        ClipboardItem(kind: .text, text: text, isPinned: pinned, contentHash: text)
    }

    @Test func pinnedComeFirstKeepingOrder() {
        let items = [item("c"), item("b", pinned: true), item("a"), item("z", pinned: true)]
        #expect(HistoryFilter.apply(items, query: "").compactMap(\.text) == ["b", "z", "c", "a"])
    }

    @Test func searchIsCaseInsensitive() {
        let items = [item("Git Push"), item("halo"), item("git commit")]
        #expect(HistoryFilter.apply(items, query: "GIT").compactMap(\.text) == ["Git Push", "git commit"])
    }

    @Test func searchMatchesFilePaths() {
        let file = ClipboardItem(kind: .files, filePaths: ["/Users/x/Laporan.pdf"], contentHash: "f")
        #expect(HistoryFilter.apply([file, item("lain")], query: "laporan").map(\.id) == [file.id])
    }

    @Test func whitespaceQueryShowsAll() {
        #expect(HistoryFilter.apply([item("a"), item("b")], query: "  ").count == 2)
    }

    @Test func copyRestoresTextAndFiles() {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipHistoryTests-\(UUID().uuidString)", isDirectory: true)
        let store = HistoryStore(directory: dir)
        let pb = NSPasteboard(name: .init("ClipHistoryTests-\(UUID().uuidString)"))

        let text = store.add(.text("salin aku"))
        #expect(PasteService.copy(text, store: store, to: pb))
        #expect(pb.string(forType: .string) == "salin aku")

        let files = store.add(.files(["/tmp/a.txt"]))
        #expect(PasteService.copy(files, store: store, to: pb))
        #expect(PasteboardReader.read(from: pb) == .files(["/tmp/a.txt"]))
    }

    @Test func copyFailsWhenImageFileMissing() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipHistoryTests-\(UUID().uuidString)", isDirectory: true)
        let store = HistoryStore(directory: dir)
        let pb = NSPasteboard(name: .init("ClipHistoryTests-\(UUID().uuidString)"))
        let image = store.add(.image(Data([1, 2, 3])))
        try FileManager.default.removeItem(at: try #require(store.imageURL(for: image)))
        #expect(!PasteService.copy(image, store: store, to: pb))
    }
}
