import Foundation
import CoreServices

public enum BrowserTabRead: Equatable, Sendable {
    case url(URL)
    case blank
    case needsConsent
    case denied
    case unreadable
}

public protocol BrowserTabReading: Sendable {
    func activeTabURL(bundleID: String, completion: @escaping @Sendable (BrowserTabRead) -> Void)
    /// Shows the macOS automation prompt for the browser (blocks on the reader's queue).
    func requestConsent(bundleID: String, completion: @escaping @Sendable (Bool) -> Void)
}

/// Reads the front window's active tab address via AppleScript. The URL is
/// handed to the caller only; it is never logged or stored here.
public final class BrowserTabReader: BrowserTabReading, @unchecked Sendable {
    private let queue = DispatchQueue(label: "sharingan.browser-tab-reader")
    // Touched only on `queue`.
    private var scripts: [String: NSAppleScript] = [:]

    public init() {}

    static func source(for bundleID: String) -> String {
        let tab = bundleID.hasPrefix("com.apple.Safari") ? "current tab" : "active tab"
        let line = "tell application id \"\(bundleID)\" to get URL of \(tab) of front window"
        return "with timeout of 2 seconds\n\(line)\nend timeout"
    }

    private static let wouldRequireConsent: OSStatus = -1744
    private static let notPermitted: OSStatus = -1743
    private static let procNotFound: OSStatus = -600

    /// Blocks; call on `queue` only.
    private func permission(bundleID: String, ask: Bool) -> OSStatus {
        let target = NSAppleEventDescriptor(bundleIdentifier: bundleID)
        return withExtendedLifetime(target) {
            withUnsafePointer(to: target.aeDesc!.pointee) {
                AEDeterminePermissionToAutomateTarget($0, typeWildCard, typeWildCard, ask)
            }
        }
    }

    static func classify(_ string: String?) -> BrowserTabRead {
        guard let string = string?.trimmingCharacters(in: .whitespacesAndNewlines),
              !string.isEmpty, let url = URL(string: string),
              let scheme = url.scheme?.lowercased() else { return .blank }
        guard scheme == "http" || scheme == "https" else { return .blank }
        return url.host == nil ? .blank : .url(url)
    }

    public func requestConsent(bundleID: String, completion: @escaping @Sendable (Bool) -> Void) {
        queue.async { [self] in
            completion(permission(bundleID: bundleID, ask: true) == noErr)
        }
    }

    public func activeTabURL(bundleID: String, completion: @escaping @Sendable (BrowserTabRead) -> Void) {
        queue.async { [self] in
            switch permission(bundleID: bundleID, ask: false) {
            case Self.wouldRequireConsent: completion(.needsConsent); return
            case Self.notPermitted: completion(.denied); return
            case Self.procNotFound: completion(.unreadable); return
            default: break
            }
            let script: NSAppleScript?
            if let cached = scripts[bundleID] {
                script = cached
            } else {
                script = NSAppleScript(source: Self.source(for: bundleID))
                scripts[bundleID] = script
            }
            var error: NSDictionary?
            let result = script?.executeAndReturnError(&error)
            if let error {
                let number = (error[NSAppleScript.errorNumber] as? NSNumber)?.int32Value
                completion(number == Self.notPermitted ? .denied : .unreadable)
                return
            }
            completion(Self.classify(result?.stringValue))
        }
    }
}
