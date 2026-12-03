import AppKit
import Carbon.HIToolbox
import Testing
@testable import ClipHistoryCore

struct HotkeyTests {
    @Test func defaultIsShiftCommandV() {
        #expect(Hotkey.default.displayString == "⇧⌘V")
    }

    @Test func buildsFromKeyEvent() throws {
        let hotkey = try #require(Hotkey(keyCode: UInt16(kVK_ANSI_C), modifierFlags: [.control, .option]))
        #expect(hotkey.displayString == "⌃⌥C")
        #expect(hotkey.carbonModifiers == UInt32(controlKey | optionKey))
    }

    @Test func ignoresNonModifierFlags() throws {
        let hotkey = try #require(Hotkey(keyCode: UInt16(kVK_Space), modifierFlags: [.command, .capsLock, .function]))
        #expect(hotkey.displayString == "⌘Space")
    }

    @Test func rejectsShiftOnlyOrNoModifier() {
        #expect(Hotkey(keyCode: UInt16(kVK_ANSI_V), modifierFlags: [.shift]) == nil)
        #expect(Hotkey(keyCode: UInt16(kVK_ANSI_V), modifierFlags: []) == nil)
    }

    @Test func rejectsUnknownKey() {
        // Tombol modifier sendiri (⌘ kiri) bukan shortcut yang valid.
        #expect(Hotkey(keyCode: UInt16(kVK_Command), modifierFlags: [.command]) == nil)
    }

    @Test func roundTripsThroughJSON() throws {
        let data = try JSONEncoder().encode(Hotkey.default)
        #expect(try JSONDecoder().decode(Hotkey.self, from: data) == .default)
    }
}
