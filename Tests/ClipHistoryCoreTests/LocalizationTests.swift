import Foundation
import Testing
@testable import ClipHistoryCore

struct LocalizationTests {
    let id = AppLanguage.indonesian.strings
    let en = AppLanguage.english.strings

    @Test func languagesShowDifferentText() {
        #expect(id.settingsMenu == "Pengaturan…")
        #expect(en.settingsMenu == "Settings…")
        #expect(id.searchPlaceholder != en.searchPlaceholder)
        #expect(id.footer(autoPaste: true) != en.footer(autoPaste: true))
    }

    @Test func englishUsesPluralIndonesianDoesNot() {
        #expect(en.itemCount(1) == "1 item")
        #expect(en.itemCount(3) == "3 items")
        #expect(id.itemCount(3) == "3 item")
        #expect(en.itemsSaved(0) == "0 items saved")
        #expect(id.itemsSaved(5) == "5 item tersimpan")
    }

    @Test func placeholdersAreFilledIn() {
        #expect(en.noMatches("abc").contains("abc"))
        #expect(id.shortcutInUse("⇧⌘V").hasPrefix("⇧⌘V"))
        #expect(en.footer(autoPaste: false).contains("copy"))
        #expect(id.footer(autoPaste: false).contains("salin"))
    }

    @Test func languageRoundTripsThroughRawValue() {
        for language in AppLanguage.allCases {
            #expect(AppLanguage(rawValue: language.rawValue) == language)
        }
        #expect(AppLanguage.english.locale.identifier == "en_US")
    }
}
