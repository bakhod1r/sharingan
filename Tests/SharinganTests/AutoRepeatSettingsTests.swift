import Foundation
import Testing
@testable import SharinganCore

/// "Endless repeat" was the same behaviour as Auto mode (focus ↔ break forever)
/// but overrode the auto-start toggles, so turning Auto off did nothing. It is
/// folded into Auto mode: an old blob with endless repeat decodes as Auto mode
/// on and repeat off, and the auto-start flags alone decide auto-advance.
@Suite("Auto & repeat settings")
struct AutoRepeatSettingsTests {

    private func decode(_ json: String) throws -> PomodoroSettings {
        try JSONDecoder().decode(PomodoroSettings.self, from: Data(json.utf8))
    }

    @Test func legacyEndlessRepeatBecomesAutoMode() throws {
        let s = try decode("""
        {"autoStartFocus":false,"autoStartBreak":true,
         "repeatConfig":{"enabled":true,"endless":true,"count":8,"delaySeconds":0}}
        """)
        #expect(s.autoCycle)
        #expect(s.autoStartFocus && s.autoStartBreak)
        #expect(!s.repeatConfig.enabled)
    }

    @Test func legacyEndlessFlagWithRepeatOffChangesNothing() throws {
        let s = try decode("""
        {"autoStartFocus":false,"autoStartBreak":true,
         "repeatConfig":{"enabled":false,"endless":true,"count":3,"delaySeconds":0}}
        """)
        #expect(!s.autoStartFocus)
        #expect(s.autoStartBreak)
        #expect(!s.repeatConfig.enabled)
    }

    @Test func finiteRepeatSurvivesDecode() throws {
        let s = try decode("""
        {"autoStartFocus":false,"autoStartBreak":false,
         "repeatConfig":{"enabled":true,"endless":false,"count":4,"delaySeconds":60}}
        """)
        #expect(s.repeatConfig == RepeatConfig(enabled: true, count: 4, delaySeconds: 60))
        #expect(!s.autoStartFocus && !s.autoStartBreak)
    }

    @Test func encodedSettingsNoLongerCarryEndless() throws {
        var s = PomodoroSettings()
        s.repeatConfig = RepeatConfig(enabled: true, count: 2, delaySeconds: 0)
        let json = String(decoding: try JSONEncoder().encode(s), as: UTF8.self)
        #expect(!json.contains("endless"))
    }

    @Test func autoModeOffTurnsBothFlagsOff() {
        var s = PomodoroSettings()
        s.autoCycle = true
        s.autoCycle = false
        #expect(!s.autoStartFocus && !s.autoStartBreak)
    }
}
