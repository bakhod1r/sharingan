import Foundation

/// Pure overlay copy for the focus lock, kept in core so it is testable.
public enum FocusLockCopy {
    public static let siteReadHint =
        "Allow Sharingan to read the browser tab in System Settings → Privacy & Security → Automation, or add this browser to Allowed apps."

    /// Extra line under the overlay body, or nil when none applies.
    public static func siteLine(blockedHost: String?, siteReadFailed: Bool) -> String? {
        if let blockedHost { return "\(blockedHost) isn't part of this task." }
        return siteReadFailed ? siteReadHint : nil
    }

    /// Back button label for the first allowed site, or nil when there is none.
    public static func siteBackLabel(allowedSites: [String]) -> String? {
        allowedSites.first.map { "Back to \($0)" }
    }
}
