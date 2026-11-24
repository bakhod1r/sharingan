import Foundation

/// A running focus session's app restriction, derived from the active task.
public struct FocusLock: Equatable, Sendable {
    public let taskID: UUID
    public let taskTitle: String
    public let allowedApps: [BlockedApp]
    public let allowedSites: [String]

    public init(taskID: UUID, taskTitle: String, allowedApps: [BlockedApp], allowedSites: [String] = []) {
        self.taskID = taskID
        self.taskTitle = taskTitle
        self.allowedApps = allowedApps
        self.allowedSites = allowedSites
    }
}

public enum FocusLockPolicy {
    /// System UI that must never trigger the reminder.
    public static let systemBundleIDs: Set<String> = [
        "com.apple.loginwindow", "com.apple.dock", "com.apple.Spotlight",
        "com.apple.controlcenter", "com.apple.notificationcenterui",
        "com.apple.systemuiserver", "com.apple.SecurityAgent",
        "com.apple.UserNotificationCenter", "com.apple.finder",
        "com.apple.screencaptureui", "com.apple.ScreenSaver.Engine",
        "com.apple.LocalAuthentication.UIAgent", "com.apple.coreservices.uiagent",
        "com.apple.systempreferences",
    ]

    /// Browsers whose active tab URL can be read via AppleScript. Firefox is not covered.
    public static let browserBundleIDs: Set<String> = [
        "com.apple.Safari", "com.apple.SafariTechnologyPreview",
        "com.google.Chrome", "com.google.Chrome.canary",
        "com.brave.Browser", "com.microsoft.edgemac",
        "company.thebrowser.Browser", "com.vivaldi.Vivaldi",
    ]

    public static func isBrowser(_ bundleID: String?) -> Bool {
        guard let id = bundleID?.lowercased() else { return false }
        return browserBundleIDs.contains { $0.lowercased() == id }
    }

    public static let snoozeDuration: TimeInterval = 300

    public static func lock(activeTask: TaskItem?, phase: PomodoroPhase, isRunning: Bool) -> FocusLock? {
        guard isRunning, phase == .focus, let task = activeTask,
              !task.isDone, task.trashedAt == nil else { return nil }
        let enabled = task.allowedApps.filter(\.isEnabled)
        guard !enabled.isEmpty || !task.allowedSites.isEmpty else { return nil }
        return FocusLock(taskID: task.id, taskTitle: task.title, allowedApps: enabled,
                         allowedSites: task.allowedSites)
    }

    public static func shouldBlock(bundleID: String?, lock: FocusLock, ownBundleID: String?,
                                   snoozedUntil: Date?, now: Date, url: URL? = nil) -> Bool {
        guard let bundleID else { return false }
        if let snoozedUntil, snoozedUntil > now { return false }
        let id = bundleID.lowercased()
        if id == ownBundleID?.lowercased() { return false }
        if systemBundleIDs.contains(where: { $0.lowercased() == id }) { return false }
        if lock.allowedApps.contains(where: { $0.isEnabled && $0.bundleID.lowercased() == id }) { return false }
        if isBrowser(bundleID), !lock.allowedSites.isEmpty {
            guard let host = url.flatMap(SiteRule.host(of:)) else { return true }
            return !lock.allowedSites.contains { SiteRule.matches(host: host, rule: $0) }
        }
        return true
    }
}
