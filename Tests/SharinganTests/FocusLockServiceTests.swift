import Testing
import Foundation
@testable import SharinganCore

@MainActor
final class FakeFocusLockPresenter: FocusLockPresenter {
    var showCount = 0
    var hideCount = 0
    var lastBackTarget: BlockedApp?
    var lastShown: FocusLock?
    var accepts = true
    func showLock(_ lock: FocusLock, backTarget: BlockedApp?) -> Bool {
        showCount += 1
        lastBackTarget = backTarget
        lastShown = lock
        return accepts
    }
    func hideLock() { hideCount += 1 }
}

@MainActor
@Suite("FocusLockService")
struct FocusLockServiceTests {
    private let vscode = BlockedApp(bundleID: "com.microsoft.VSCode", name: "VS Code")
    private let xcode = BlockedApp(bundleID: "com.apple.dt.Xcode", name: "Xcode")
    private let taskID = UUID()

    private func makeLock(id: UUID? = nil, apps: [BlockedApp]? = nil) -> FocusLock {
        FocusLock(taskID: id ?? taskID, taskTitle: "Write", allowedApps: apps ?? [vscode])
    }

    private final class Box { var scheduled: [(TimeInterval, @MainActor () -> Void)] = []; var date = Date(timeIntervalSince1970: 1_000_000); var front: String? }

    private func make() -> (FocusLockService, FakeFocusLockPresenter, Box) {
        let box = Box()
        let s = FocusLockService()
        let p = FakeFocusLockPresenter()
        s.presenter = p
        s.now = { box.date }
        s.ownBundleID = "app.sharingan"
        s.canResolve = { _ in true }
        s.frontmostBundleID = { box.front }
        s.schedule = { d, f in box.scheduled.append((d, f)) }
        withExtendedLifetime(p) {}
        return (s, p, box)
    }

    @Test func blockedActivationShowsLock() {
        let (s, p, _) = make()
        s.engage(makeLock())
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(p.showCount == 1)
        #expect(s.isShowing)
        #expect(p.lastBackTarget == vscode)
        s.release()
    }

    @Test func refusedShowDoesNotStickIsShowing() {
        let (s, p, _) = make()
        p.accepts = false
        s.engage(makeLock())
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(!s.isShowing)
        p.accepts = true
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(s.isShowing)
        #expect(p.showCount == 2)
        s.release()
    }

    @Test func recheckShowsAfterRefusal() {
        let (s, p, box) = make()
        box.front = "com.google.Chrome"
        p.accepts = false
        s.engage(makeLock())
        #expect(!s.isShowing)
        p.accepts = true
        s.recheck()
        #expect(s.isShowing)
        s.release()
    }

    @Test func allowedActivationHidesLock() {
        let (s, p, _) = make()
        s.engage(makeLock())
        s.handleActivation(bundleID: "com.google.Chrome")
        s.handleActivation(bundleID: "com.microsoft.VSCode")
        #expect(p.hideCount == 1)
        #expect(!s.isShowing)
        s.handleActivation(bundleID: "com.microsoft.VSCode")
        #expect(p.hideCount == 1)
        s.release()
    }

    @Test func repeatedBlockedActivationShowsOnce() {
        let (s, p, _) = make()
        s.engage(makeLock())
        s.handleActivation(bundleID: "com.google.Chrome")
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(p.showCount == 1)
        s.release()
    }

    @Test func snoozeThenExpiry() {
        let (s, p, box) = make()
        s.engage(makeLock())
        s.snooze()
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(p.showCount == 0)
        box.date.addTimeInterval(301)
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(p.showCount == 1)
        s.release()
    }

    @Test func snoozeHidesShowingOverlay() {
        let (s, p, _) = make()
        s.engage(makeLock())
        s.handleActivation(bundleID: "com.google.Chrome")
        s.snooze()
        #expect(p.hideCount == 1)
        #expect(!s.isShowing)
        s.release()
    }

    @Test func releaseHidesAndIgnoresActivations() {
        let (s, p, _) = make()
        s.engage(makeLock())
        s.handleActivation(bundleID: "com.google.Chrome")
        s.release()
        #expect(p.hideCount == 1)
        #expect(s.lock == nil)
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(p.showCount == 1)
    }

    @Test func taskSwitchResetsSnooze() {
        let (s, p, _) = make()
        s.engage(makeLock())
        s.snooze()
        s.engage(makeLock(id: UUID()))
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(p.showCount == 1)
        s.release()
    }

    @Test func sameLockEngageIsNoOp() {
        let (s, p, box) = make()
        box.front = "com.google.Chrome"
        s.engage(makeLock())
        #expect(p.showCount == 1)
        s.engage(makeLock())
        #expect(p.showCount == 1)
        s.release()
    }

    @Test func engageEvaluatesFrontmost() {
        let (s, p, box) = make()
        box.front = "com.microsoft.VSCode"
        s.engage(makeLock())
        #expect(p.showCount == 0)
        s.release()
    }

    @Test func sameTaskNewAllowedAppsKeepsSnoozeAndReevaluates() {
        let (s, p, box) = make()
        s.engage(makeLock())
        box.front = "com.google.Chrome"
        s.handleActivation(bundleID: "com.google.Chrome")
        #expect(p.showCount == 1)
        box.front = "com.google.Chrome"
        s.engage(makeLock(apps: [vscode, BlockedApp(bundleID: "com.google.Chrome", name: "Chrome")]))
        #expect(p.hideCount == 1)
        #expect(!s.isShowing)
        s.snooze()
        s.engage(makeLock(apps: [xcode]))
        #expect(s.snoozedUntil != nil)
        s.release()
    }

    @Test func backTargetSkipsUnresolvable() {
        let (s, _, _) = make()
        let lock = makeLock(apps: [vscode, xcode])
        s.canResolve = { $0 != "com.microsoft.VSCode" }
        #expect(s.backTarget(for: lock) == xcode)
        s.canResolve = { _ in false }
        #expect(s.backTarget(for: lock) == nil)
    }

    @Test func lockChangeWhileShowingReshowsWithNewTitle() {
        let (s, p, box) = make()
        box.front = "com.google.Chrome"
        s.engage(makeLock())
        #expect(p.showCount == 1)
        let b = FocusLock(taskID: UUID(), taskTitle: "Other", allowedApps: [xcode])
        s.engage(b)
        #expect(p.lastShown == b)
        #expect(p.lastBackTarget == xcode)
        #expect(s.isShowing)
        #expect(p.hideCount == 1)
        s.release()
    }

    @Test func snoozeExpiryRechecksFrontmost() {
        let (s, p, box) = make()
        box.front = "com.google.Chrome"
        s.engage(makeLock())
        s.snooze()
        #expect(p.showCount == 1)
        #expect(box.scheduled.count == 1)
        #expect(box.scheduled[0].0 == FocusLockPolicy.snoozeDuration)
        box.date.addTimeInterval(301)
        box.scheduled[0].1()
        #expect(p.showCount == 2)
        #expect(s.isShowing)
        s.release()
    }

    @Test func releaseCancelsSnoozeRecheck() {
        let (s, p, box) = make()
        box.front = "com.google.Chrome"
        s.engage(makeLock())
        s.snooze()
        s.release()
        box.date.addTimeInterval(301)
        box.scheduled[0].1()
        #expect(p.showCount == 1)
    }

    @Test func newSnoozeIgnoresOldRecheck() {
        let (s, p, box) = make()
        box.front = "com.google.Chrome"
        s.engage(makeLock())
        s.snooze()
        box.date.addTimeInterval(200)
        s.snooze()
        box.date.addTimeInterval(101)
        box.scheduled[0].1()
        #expect(p.showCount == 1)
        s.release()
    }

    // MARK: - Browser tab (allowed sites)

    private final class FakeReader: BrowserTabReading, @unchecked Sendable {
        var calls: [String] = []
        var pending: [@Sendable (BrowserTabRead) -> Void] = []
        func activeTabURL(bundleID: String, completion: @escaping @Sendable (BrowserTabRead) -> Void) {
            calls.append(bundleID)
            pending.append(completion)
        }
        func complete(_ i: Int, _ r: BrowserTabRead) { pending[i](r) }
        var consentCalls: [String] = []
        var consentPending: [@Sendable (Bool) -> Void] = []
        func requestConsent(bundleID: String, completion: @escaping @Sendable (Bool) -> Void) {
            consentCalls.append(bundleID)
            consentPending.append(completion)
        }
    }

    private final class FakeTimer: FocusLockTimer {
        var invalidated = false
        let block: @MainActor () -> Void
        init(_ b: @escaping @MainActor () -> Void) { block = b }
        func invalidate() { invalidated = true }
    }

    private let chrome = "com.google.Chrome"

    private func makeBrowser() -> (FocusLockService, FakeFocusLockPresenter, Box, FakeReader, TimerBox) {
        let (s, p, box) = make()
        let r = FakeReader()
        let tb = TimerBox()
        s.tabReader = r
        s.makeTimer = { _, f in let t = FakeTimer(f); tb.timers.append(t); return t }
        return (s, p, box, r, tb)
    }
    private final class TimerBox { var timers: [FakeTimer] = [] }

    private func siteLock(apps: [BlockedApp]? = nil) -> FocusLock {
        FocusLock(taskID: taskID, taskTitle: "Write", allowedApps: apps ?? [vscode], allowedSites: ["github.com"])
    }
    private func url(_ s: String) -> BrowserTabRead { .url(URL(string: s)!) }

    @Test func browserOnAllowedSiteNoLock() async {
        let (s, p, box, r, _) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        #expect(r.calls == [chrome])
        r.complete(0, url("https://docs.github.com/x"))
        await Task.yield()
        #expect(p.showCount == 0)
        #expect(!s.isShowing)
        s.release()
    }

    @Test func browserOnOtherSiteLocks() async {
        let (s, p, box, r, _) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, url("https://www.youtube.com/watch"))
        await Task.yield()
        #expect(p.showCount == 1)
        #expect(s.blockedHost == "youtube.com")
        #expect(!s.siteReadFailed)
        s.release()
    }

    @Test func tabSwitchUnlocksOnPoll() async {
        let (s, p, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, url("https://youtube.com"))
        await Task.yield()
        #expect(s.isShowing)
        #expect(tb.timers.count == 1)
        tb.timers[0].block()
        #expect(r.calls.count == 2)
        r.complete(1, url("https://github.com/a"))
        await Task.yield()
        #expect(!s.isShowing)
        #expect(p.hideCount == 1)
        #expect(s.blockedHost == nil)
        s.release()
    }

    @Test func deniedShowsHint() async {
        let (s, p, box, r, _) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, .denied)
        await Task.yield()
        #expect(p.showCount == 1)
        #expect(s.siteReadFailed)
        #expect(s.blockedHost == nil)
        s.release()
    }

    @Test func unreadableBlocksWithoutHint() async {
        let (s, p, box, r, _) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, .unreadable)
        await Task.yield()
        #expect(p.showCount == 1)
        #expect(!s.siteReadFailed)
        #expect(s.blockedHost == nil)
        s.release()
    }

    @Test func blankTabIsNeutral() async {
        let (s, p, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, url("https://youtube.com"))
        await Task.yield()
        #expect(s.isShowing)
        tb.timers[0].block()
        r.complete(1, .blank)
        await Task.yield()
        #expect(!s.isShowing)
        #expect(p.hideCount == 1)
        #expect(!s.siteReadFailed)
        #expect(s.blockedHost == nil)
        s.release()
    }

    @Test func needsConsentHidesOverlayAndAsks() async {
        let (s, p, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, url("https://youtube.com"))
        await Task.yield()
        #expect(s.isShowing)
        tb.timers[0].block()
        r.complete(1, .needsConsent)
        await Task.yield()
        #expect(!s.isShowing)
        #expect(p.hideCount == 1)
        #expect(r.consentCalls == [chrome])
        #expect(tb.timers[0].invalidated)
        r.consentPending[0](true)
        await Task.yield()
        await Task.yield()
        #expect(r.calls.count == 3)
        s.release()
    }

    @Test func newTaskClearsConsentPending() async {
        let (s, _, box, r, _) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, .needsConsent)
        await Task.yield()
        s.engage(FocusLock(taskID: UUID(), taskTitle: "Other", allowedApps: [vscode], allowedSites: ["github.com"]))
        #expect(r.calls.count == 2)
        s.release()
    }

    @Test func repeatedNeedsConsentFallsBackToDenied() async {
        let (s, p, box, r, _) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, .needsConsent)
        await Task.yield()
        r.consentPending[0](false)
        await Task.yield(); await Task.yield()
        #expect(r.calls.count == 2)
        r.complete(1, .needsConsent)
        await Task.yield()
        #expect(r.consentCalls.count == 1)
        #expect(p.showCount == 1)
        #expect(s.siteReadFailed)
        s.release()
    }

    @Test func classifyMapsResults() {
        for v in [nil, "", "   ", "about:blank", "chrome://newtab", "favorites://", "file:///x", "http:///x"] as [String?] {
            #expect(BrowserTabReader.classify(v) == .blank)
        }
        #expect(BrowserTabReader.classify("https://github.com/a") == .url(URL(string: "https://github.com/a")!))
    }

    @Test func noPollWhileConsentPending() async {
        let (s, _, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, .needsConsent)
        await Task.yield()
        #expect(r.consentCalls.count == 1)
        for t in tb.timers where !t.invalidated { t.block() }
        s.recheck()
        #expect(r.calls.count == 1)
        s.release()
    }

    @Test func pollingStopsOnRelease() async {
        let (s, _, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, url("https://youtube.com"))
        await Task.yield()
        s.release()
        #expect(tb.timers[0].invalidated)
        #expect(s.blockedHost == nil)
        #expect(!s.siteReadFailed)
    }

    @Test func pollingStopsWhenNonBrowserFrontmost() async {
        let (s, _, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        r.complete(0, url("https://youtube.com"))
        await Task.yield()
        box.front = "com.microsoft.VSCode"
        tb.timers[0].block()
        #expect(tb.timers[0].invalidated)
        #expect(r.calls.count == 1)
        #expect(!s.isShowing)
        s.release()
    }

    @Test func browserInAllowedAppsNeverRead() {
        let (s, p, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock(apps: [BlockedApp(bundleID: chrome, name: "Chrome")]))
        #expect(r.calls.isEmpty)
        #expect(tb.timers.isEmpty)
        #expect(p.showCount == 0)
        s.release()
    }

    @Test func snoozedBrowserNotRead() {
        let (s, _, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        s.snooze()
        let before = r.calls.count
        s.handleActivation(bundleID: chrome)
        #expect(r.calls.count == before)
        #expect(tb.timers.allSatisfy { $0.invalidated })
        s.release()
    }

    @Test func staleReadIgnored() async {
        let (s, p, box, r, _) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        s.handleActivation(bundleID: "ru.keepcoder.Telegram")
        #expect(p.showCount == 1)
        r.complete(0, url("https://github.com"))
        await Task.yield()
        #expect(s.isShowing)
        #expect(p.hideCount == 0)
        s.release()
    }

    @Test func staleCompletionKeepsInFlight() async {
        let (s, p, box, r, tb) = makeBrowser()
        box.front = chrome
        s.engage(siteLock())
        s.handleActivation(bundleID: chrome)
        #expect(r.calls.count == 2)
        r.complete(0, url("https://github.com"))
        await Task.yield()
        tb.timers[0].block()
        #expect(r.calls.count == 2)
        r.complete(1, url("https://youtube.com"))
        await Task.yield()
        #expect(p.showCount == 1)
        #expect(s.blockedHost == "youtube.com")
        s.release()
    }

    @Test func scriptSourceWrapsTimeoutAndKeepsSpecLine() {
        for (bid, tab) in [("com.apple.Safari", "current tab"), ("com.google.Chrome", "active tab")] {
            let src = BrowserTabReader.source(for: bid)
            #expect(src.contains("with timeout of 2 seconds"))
            #expect(src.contains("tell application id \"\(bid)\" to get URL of \(tab) of front window"))
        }
    }
}
