import AppKit
import Foundation
import Testing
@testable import ClipHistoryCore

@MainActor
struct RichTextTests {
    private let rtf = Data(#"{\rtf1\ansi {\b Tebal} biasa}"#.utf8)
    private let html = Data("<b>Tebal</b> biasa".utf8)

    private func pasteboard() -> NSPasteboard {
        let pb = NSPasteboard(name: .init("ClipHistoryTests-\(UUID().uuidString)"))
        pb.clearContents()
        return pb
    }

    private func makeStore() -> HistoryStore {
        HistoryStore(directory: FileManager.default.temporaryDirectory
            .appendingPathComponent("ClipHistoryTests-\(UUID().uuidString)", isDirectory: true))
    }

    @Test func readerCapturesRTFAndHTML() {
        let pb = pasteboard()
        pb.declareTypes([.string, .rtf, .html], owner: nil)
        pb.setString("Tebal biasa", forType: .string)
        pb.setData(rtf, forType: .rtf)
        pb.setData(html, forType: .html)
        #expect(PasteboardReader.read(from: pb) == .text("Tebal biasa", rich: RichText(rtf: rtf, html: html)))
    }

    @Test func readerKeepsPlainTextWithoutFormat() {
        let pb = pasteboard()
        pb.setString("polos", forType: .string)
        #expect(PasteboardReader.read(from: pb) == .text("polos", rich: nil))
    }

    @Test func readerDropsOversizedFormatButKeepsText() {
        let pb = pasteboard()
        pb.declareTypes([.string, .html], owner: nil)
        pb.setString("besar", forType: .string)
        pb.setData(Data(count: PasteboardReader.maxRichBytes + 1), forType: .html)
        #expect(PasteboardReader.read(from: pb) == .text("besar", rich: nil))
    }

    @Test func storeKeepsFormatAcrossRestart() throws {
        let store = makeStore()
        let item = store.add(.text("Tebal biasa", rich: RichText(rtf: rtf, html: html)))
        #expect(item.isRichText)

        let reopened = HistoryStore(directory: store.directory)
        let saved = try #require(reopened.items.first)
        #expect(saved.isRichText)
        #expect(reopened.richText(for: saved) == RichText(rtf: rtf, html: html))
    }

    @Test func sameTextWithNewFormatReplacesOldFormat() throws {
        let store = makeStore()
        let first = store.add(.text("halo", rich: RichText(html: html)))
        store.add(.text("halo"))
        #expect(store.items.count == 1)
        let item = try #require(store.items.first)
        #expect(item.id == first.id)
        #expect(!item.isRichText)
        #expect(store.richText(for: item) == nil)
        // File format lama sudah dihapus.
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: store.richDirectory.path)
        #expect(leftovers.isEmpty)
    }

    @Test func deleteRemovesFormatFiles() throws {
        let store = makeStore()
        let item = store.add(.text("hapus aku", rich: RichText(rtf: rtf)))
        store.delete(id: item.id)
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: store.richDirectory.path)
        #expect(leftovers.isEmpty)
    }

    @Test func copyWritesTextAndFormat() {
        let store = makeStore()
        let item = store.add(.text("Tebal biasa", rich: RichText(rtf: rtf, html: html)))
        let pb = pasteboard()
        #expect(PasteService.copy(item, store: store, to: pb))
        #expect(pb.string(forType: .string) == "Tebal biasa")
        #expect(pb.data(forType: .rtf) == rtf)
        #expect(pb.data(forType: .html) == html)
        // Dibaca ulang monitor → dianggap item yang sama, format utuh.
        #expect(PasteboardReader.read(from: pb) == .text("Tebal biasa", rich: RichText(rtf: rtf, html: html)))
    }

    @Test func oldHistoryWithoutFormatFieldsStillLoads() throws {
        let store = makeStore()
        let json = """
        [{"id":"5D151AA6-73D8-451A-82D1-1557519A058F","kind":"text","text":"lama",
          "isPinned":false,"contentHash":"x","createdAt":"2026-12-03T08:36:33Z"}]
        """
        try Data(json.utf8).write(to: store.directory.appendingPathComponent("history.json"))
        let reopened = HistoryStore(directory: store.directory)
        #expect(reopened.items.map(\.text) == ["lama"])
        #expect(reopened.items.first?.isRichText == false)
    }
}
