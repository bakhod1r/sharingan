import Testing
import Foundation
@testable import SharinganCore

@Suite("FocusLockPolicy")
struct FocusLockPolicyTests {
    private let vscode = BlockedApp(bundleID: "com.microsoft.VSCode", name: "VS Code")

    private func task(_ apps: [BlockedApp]) -> TaskItem {
        TaskItem(title: "Write", allowedApps: apps)
    }

    private func sampleLock() -> FocusLock {
        FocusLock(taskID: UUID(), taskTitle: "Write", allowedApps: [vscode])
    }

    @Test func lockRequiresRunningFocus() {
        let t = task([vscode])
        #expect(FocusLockPolicy.lock(activeTask: t, phase: .focus, isRunning: true) != nil)
        #expect(FocusLockPolicy.lock(activeTask: t, phase: .focus, isRunning: false) == nil)
        #expect(FocusLockPolicy.lock(activeTask: t, phase: .shortBreak, isRunning: true) == nil)
        #expect(FocusLockPolicy.lock(activeTask: t, phase: .longBreak, isRunning: true) == nil)
    }

    @Test func noLockWithoutAllowedApps() {
        #expect(FocusLockPolicy.lock(activeTask: task([]), phase: .focus, isRunning: true) == nil)
        let off = BlockedApp(bundleID: "a.b", name: "A", isEnabled: false)
        #expect(FocusLockPolicy.lock(activeTask: task([off]), phase: .focus, isRunning: true) == nil)
    }

    @Test func noLockForDoneOrTrashedTask() {
        var t = task([vscode])
        t.isDone = true
        #expect(FocusLockPolicy.lock(activeTask: t, phase: .focus, isRunning: true) == nil)
        var u = task([vscode])
        u.trashedAt = Date()
        #expect(FocusLockPolicy.lock(activeTask: u, phase: .focus, isRunning: true) == nil)
        #expect(FocusLockPolicy.lock(activeTask: nil, phase: .focus, isRunning: true) == nil)
    }

    @Test func allowedAppNotBlocked() {
        #expect(!FocusLockPolicy.shouldBlock(bundleID: "com.microsoft.vscode", lock: sampleLock(),
                                             ownBundleID: nil, snoozedUntil: nil, now: Date()))
    }

    @Test func otherAppBlocked() {
        #expect(FocusLockPolicy.shouldBlock(bundleID: "com.google.Chrome", lock: sampleLock(),
                                            ownBundleID: nil, snoozedUntil: nil, now: Date()))
    }

    @Test func ownAndSystemAppsNeverBlocked() {
        let l = sampleLock()
        let now = Date()
        #expect(!FocusLockPolicy.shouldBlock(bundleID: "com.sharingan.app", lock: l,
                                             ownBundleID: "com.sharingan.app", snoozedUntil: nil, now: now))
        for id in FocusLockPolicy.systemBundleIDs {
            #expect(!FocusLockPolicy.shouldBlock(bundleID: id, lock: l, ownBundleID: nil, snoozedUntil: nil, now: now))
        }
        #expect(!FocusLockPolicy.shouldBlock(bundleID: nil, lock: l, ownBundleID: nil, snoozedUntil: nil, now: now))
    }

    @Test func extraSystemUIAgentsNeverBlocked() {
        let l = sampleLock()
        let now = Date()
        for id in ["com.apple.ScreenSaver.Engine", "com.apple.LocalAuthentication.UIAgent",
                   "com.apple.coreservices.uiagent", "com.apple.systempreferences", "COM.APPLE.DOCK"] {
            #expect(!FocusLockPolicy.shouldBlock(bundleID: id, lock: l, ownBundleID: nil, snoozedUntil: nil, now: now), "\(id)")
        }
    }

    @Test func snoozeSuppressesBlock() {
        let now = Date()
        #expect(!FocusLockPolicy.shouldBlock(bundleID: "com.google.Chrome", lock: sampleLock(),
                                             ownBundleID: nil, snoozedUntil: now + 60, now: now))
    }

    @Test func snoozeExpires() {
        let now = Date()
        #expect(FocusLockPolicy.shouldBlock(bundleID: "com.google.Chrome", lock: sampleLock(),
                                            ownBundleID: nil, snoozedUntil: now - 1, now: now))
    }

    @Test func decodesWithoutAllowedAppsKey() throws {
        let data = try JSONEncoder().encode(TaskItem(title: "x"))
        var obj = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        obj.removeValue(forKey: "allowedApps")
        let stripped = try JSONSerialization.data(withJSONObject: obj)
        let decoded = try JSONDecoder().decode(TaskItem.self, from: stripped)
        #expect(decoded.allowedApps == [])
    }

    // MARK: allowed sites

    private let chrome = "com.google.Chrome"
    private func siteLock(apps: [BlockedApp] = [], sites: [String] = ["github.com"]) -> FocusLock {
        FocusLock(taskID: UUID(), taskTitle: "Write", allowedApps: apps, allowedSites: sites)
    }
    private func block(_ id: String?, _ lock: FocusLock, url: String?) -> Bool {
        FocusLockPolicy.shouldBlock(bundleID: id, lock: lock, ownBundleID: nil, snoozedUntil: nil,
                                    now: Date(), url: url.flatMap(URL.init(string:)))
    }

    @Test func browserInAllowedAppsSkipsURL() {
        let l = siteLock(apps: [BlockedApp(bundleID: chrome, name: "Chrome")])
        #expect(!block(chrome, l, url: nil))
    }
    @Test func allowedSiteUnblocksBrowser() {
        #expect(!block(chrome, siteLock(), url: "https://docs.github.com/a"))
    }
    @Test func otherSiteBlocks() {
        #expect(block(chrome, siteLock(), url: "https://youtube.com"))
    }
    @Test func spoofedHostBlocks() {
        #expect(block(chrome, siteLock(), url: "https://github.com.evil.io/"))
    }
    @Test func unreadableURLBlocks() {
        #expect(block(chrome, siteLock(), url: nil))
    }
    @Test func nonBrowserIgnoresSites() {
        #expect(block("ru.keepcoder.Telegram", siteLock(), url: "https://github.com"))
    }
    @Test func isBrowserCaseInsensitive() {
        #expect(FocusLockPolicy.isBrowser("COM.GOOGLE.CHROME"))
        #expect(!FocusLockPolicy.isBrowser("org.mozilla.firefox"))
        #expect(!FocusLockPolicy.isBrowser(nil))
    }
    @Test func sitesOnlyTaskEngagesLock() {
        let t = TaskItem(title: "W", allowedSites: ["github.com"])
        let l = FocusLockPolicy.lock(activeTask: t, phase: .focus, isRunning: true)
        #expect(l != nil)
        #expect(l?.allowedSites == ["github.com"])
    }
    @Test func decodesWithoutAllowedSitesKey() throws {
        let t = TaskItem(title: "W", allowedSites: ["a.com"])
        var obj = try JSONSerialization.jsonObject(with: JSONEncoder().encode(t)) as! [String: Any]
        obj.removeValue(forKey: "allowedSites")
        let back = try JSONDecoder().decode(TaskItem.self, from: JSONSerialization.data(withJSONObject: obj))
        #expect(back.allowedSites == [])
    }

    @Test func attentionGuardDefaultsFalseAndDecodesLegacy() throws {
        #expect(TaskItem(title: "x").attentionGuard == false)
        let data = try JSONEncoder().encode(TaskItem(title: "x"))
        var obj = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        obj.removeValue(forKey: "attentionGuard")
        let decoded = try JSONDecoder().decode(TaskItem.self, from: try JSONSerialization.data(withJSONObject: obj))
        #expect(decoded.attentionGuard == false)
        var on = TaskItem(title: "y"); on.attentionGuard = true
        let back = try JSONDecoder().decode(TaskItem.self, from: try JSONEncoder().encode(on))
        #expect(back.attentionGuard)
    }
}
