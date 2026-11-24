import Testing
@testable import SharinganCore

@Suite struct FocusLockCopyTests {
    @Test func blockedHostWins() {
        #expect(FocusLockCopy.siteLine(blockedHost: "x.com", siteReadFailed: true) == "x.com isn't part of this task.")
    }
    @Test func hintWhenUnreadable() {
        #expect(FocusLockCopy.siteLine(blockedHost: nil, siteReadFailed: true) == FocusLockCopy.siteReadHint)
    }
    @Test func nothingOtherwise() {
        #expect(FocusLockCopy.siteLine(blockedHost: nil, siteReadFailed: false) == nil)
    }
    @Test func backLabel() {
        #expect(FocusLockCopy.siteBackLabel(allowedSites: ["a.com", "b.com"]) == "Back to a.com")
        #expect(FocusLockCopy.siteBackLabel(allowedSites: []) == nil)
    }
}
