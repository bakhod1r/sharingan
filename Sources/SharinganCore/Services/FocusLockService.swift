import Foundation
import AppKit

@MainActor
public protocol FocusLockPresenter: AnyObject {
    /// Returns true when the overlay is actually on screen.
    func showLock(_ lock: FocusLock, backTarget: BlockedApp?) -> Bool
    func hideLock()
}

public protocol FocusLockTimer: AnyObject {
    func invalidate()
}

extension Timer: FocusLockTimer {}

/// Watches app activation during a focus session and asks the presenter to
/// show a reminder overlay when an app outside the task's allowlist comes forward.
@MainActor
public final class FocusLockService: ObservableObject {
    public static let shared = FocusLockService()

    public weak var presenter: FocusLockPresenter?
    @Published public private(set) var lock: FocusLock?
    @Published public private(set) var isShowing: Bool = false
    public private(set) var snoozedUntil: Date?

    public var now: () -> Date = Date.init
    public var ownBundleID: String? = Bundle.main.bundleIdentifier
    public var canResolve: (String) -> Bool = {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil
    }
    public var frontmostBundleID: () -> String? = {
        NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    }

    /// One-shot scheduler for the post-snooze recheck. Injectable for tests.
    public var schedule: (TimeInterval, @escaping @MainActor () -> Void) -> Void = { delay, work in
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            MainActor.assumeIsolated { work() }
        }
    }

    public var tabReader: BrowserTabReading = BrowserTabReader()
    public var pollInterval: TimeInterval = 1.5
    public var makeTimer: (TimeInterval, @escaping @MainActor () -> Void) -> FocusLockTimer = { interval, work in
        let t = Timer(timeInterval: interval, repeats: true) { _ in
            MainActor.assumeIsolated { work() }
        }
        t.tolerance = 0.3
        RunLoop.main.add(t, forMode: .common)
        return t
    }

    /// Host of the tab that caused the current block; nil when blocked by app or unknown.
    @Published public private(set) var blockedHost: String?
    @Published public private(set) var siteReadFailed: Bool = false

    private var snoozeGeneration = 0
    private var tabGeneration = 0
    private var readInFlight = false
    private var consentPending = false
    private var consentGeneration = 0
    private var consentAsked: Set<String> = []
    private var readSeq = 0
    private var latestReadSeq = 0
    nonisolated(unsafe) private var pollTimer: FocusLockTimer?
    private var workspaceObserver: NSObjectProtocol?

    public init() {}

    deinit { pollTimer?.invalidate() }

    public func engage(_ newLock: FocusLock) {
        if let current = lock {
            if current == newLock { return }
            if current.taskID != newLock.taskID {
                clearSnooze()
                consentPending = false
                consentGeneration += 1
                consentAsked.removeAll()
            }
            hideIfShowing()
        } else {
            clearSnooze()
        }
        lock = newLock
        if workspaceObserver == nil { startWatching() }
        handleActivation(bundleID: frontmostBundleID())
    }

    public func release() {
        stopWatching()
        stopPolling()
        tabGeneration += 1
        consentPending = false
        consentGeneration += 1
        consentAsked.removeAll()
        hideIfShowing()
        lock = nil
        clearSnooze()
    }

    private func clearSnooze() {
        snoozedUntil = nil
        snoozeGeneration += 1
    }

    public func snooze() {
        snoozedUntil = now().addingTimeInterval(FocusLockPolicy.snoozeDuration)
        snoozeGeneration += 1
        let generation = snoozeGeneration
        tabGeneration += 1
        stopPolling()
        hideIfShowing()
        schedule(FocusLockPolicy.snoozeDuration) { [weak self] in
            guard let self, self.snoozeGeneration == generation else { return }
            self.handleActivation(bundleID: self.frontmostBundleID())
        }
    }

    func needsTabRead(bundleID: String?, lock: FocusLock) -> Bool {
        guard let bundleID, FocusLockPolicy.isBrowser(bundleID),
              !lock.allowedSites.isEmpty else { return false }
        let id = bundleID.lowercased()
        if lock.allowedApps.contains(where: { $0.isEnabled && $0.bundleID.lowercased() == id }) { return false }
        return snoozedUntil.map { $0 > now() } != true
    }

    public func handleActivation(bundleID: String?) {
        guard let lock else { return }
        tabGeneration += 1
        if needsTabRead(bundleID: bundleID, lock: lock), let bundleID {
            if consentPending { return }
            startPolling()
            requestRead(bundleID: bundleID, lock: lock)
            return
        }
        stopPolling()
        blockedHost = nil
        siteReadFailed = false
        let blocked = FocusLockPolicy.shouldBlock(
            bundleID: bundleID, lock: lock, ownBundleID: ownBundleID,
            snoozedUntil: snoozedUntil, now: now())
        applyBlocked(blocked, lock: lock)
    }

    private func applyBlocked(_ blocked: Bool, lock: FocusLock) {
        if blocked {
            guard !isShowing else { return }
            isShowing = presenter?.showLock(lock, backTarget: backTarget(for: lock)) ?? false
        } else {
            hideIfShowing()
        }
    }

    private func requestRead(bundleID: String, lock: FocusLock) {
        let generation = tabGeneration
        readSeq += 1
        let seq = readSeq
        latestReadSeq = seq
        readInFlight = true
        tabReader.activeTabURL(bundleID: bundleID) { [weak self] read in
            Task { @MainActor [weak self] in
                self?.finishRead(read, bundleID: bundleID, lock: lock, generation: generation, seq: seq)
            }
        }
    }

    private func finishRead(_ read: BrowserTabRead, bundleID: String, lock requested: FocusLock, generation: Int, seq: Int) {
        if seq == latestReadSeq { readInFlight = false }
        guard generation == tabGeneration, let lock, lock == requested else { return }
        var read = read
        if read == .needsConsent, consentAsked.contains(bundleID) { read = .denied }
        switch read {
        case .url(let u):
            let blocked = FocusLockPolicy.shouldBlock(
                bundleID: bundleID, lock: lock, ownBundleID: ownBundleID,
                snoozedUntil: snoozedUntil, now: now(), url: u)
            blockedHost = blocked ? SiteRule.host(of: u) : nil
            siteReadFailed = false
            applyBlocked(blocked, lock: lock)
        case .blank:
            blockedHost = nil
            siteReadFailed = false
            hideIfShowing()
        case .denied:
            blockedHost = nil
            siteReadFailed = true
            applyBlocked(true, lock: lock)
        case .unreadable:
            blockedHost = nil
            siteReadFailed = false
            applyBlocked(true, lock: lock)
        case .needsConsent:
            blockedHost = nil
            siteReadFailed = false
            hideIfShowing()
            stopPolling()
            guard !consentPending else { return }
            consentPending = true
            consentAsked.insert(bundleID)
            let token = consentGeneration
            tabReader.requestConsent(bundleID: bundleID) { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.consentPending, self.consentGeneration == token else { return }
                    self.consentPending = false
                    self.handleActivation(bundleID: self.frontmostBundleID())
                }
            }
        }
    }

    private func startPolling() {
        guard pollTimer == nil else { return }
        pollTimer = makeTimer(pollInterval) { [weak self] in self?.pollTick() }
    }

    private func stopPolling() {
        pollTimer?.invalidate()
        pollTimer = nil
        readInFlight = false
        blockedHost = nil
        siteReadFailed = false
    }

    private func pollTick() {
        guard let lock, !readInFlight else { return }
        let front = frontmostBundleID()
        if needsTabRead(bundleID: front, lock: lock), let front {
            requestRead(bundleID: front, lock: lock)
        } else {
            stopPolling()
            handleActivation(bundleID: front)
        }
    }

    /// Re-evaluate the frontmost app (e.g. after a break overlay dismissed and
    /// an earlier show was refused).
    public func recheck() {
        guard lock != nil else { return }
        handleActivation(bundleID: frontmostBundleID())
    }

    public func backTarget(for lock: FocusLock) -> BlockedApp? {
        lock.allowedApps.first { $0.isEnabled && canResolve($0.bundleID) }
    }

    private func hideIfShowing() {
        guard isShowing else { return }
        isShowing = false
        presenter?.hideLock()
    }

    private func startWatching() {
        stopWatching()
        workspaceObserver = NSWorkspace.shared.notificationCenter
            .addObserver(forName: NSWorkspace.didActivateApplicationNotification,
                         object: nil, queue: .main)
        { [weak self] note in
            MainActor.assumeIsolated {
                let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
                self?.handleActivation(bundleID: app?.bundleIdentifier)
            }
        }
    }

    private func stopWatching() {
        if let obs = workspaceObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(obs)
            workspaceObserver = nil
        }
    }
}
