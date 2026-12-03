import Carbon.HIToolbox
import CoreGraphics
import Testing
@testable import ClipHistoryCore

@MainActor
struct PasteServiceTests {
    @Test func pasteEventsAreCommandV() throws {
        let events = try #require(PasteService.makePasteEvents())

        #expect(events.down.getIntegerValueField(.keyboardEventKeycode) == Int64(kVK_ANSI_V))
        #expect(events.up.getIntegerValueField(.keyboardEventKeycode) == Int64(kVK_ANSI_V))
        #expect(events.down.type == .keyDown)
        #expect(events.up.type == .keyUp)
        // Hanya ⌘ — tanpa ⇧ walau user mungkin masih menahan ⇧ dari ⌘⇧V.
        #expect(events.down.flags.contains(.maskCommand))
        #expect(!events.down.flags.contains(.maskShift))
    }
}
