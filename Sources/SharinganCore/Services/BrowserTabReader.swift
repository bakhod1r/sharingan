import Foundation

public enum BrowserTabRead: Equatable, Sendable {
    case url(URL)
    case unreadable
}

public protocol BrowserTabReading: Sendable {
    func activeTabURL(bundleID: String, completion: @escaping @Sendable (BrowserTabRead) -> Void)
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

    public func activeTabURL(bundleID: String, completion: @escaping @Sendable (BrowserTabRead) -> Void) {
        queue.async { [self] in
            let script: NSAppleScript?
            if let cached = scripts[bundleID] {
                script = cached
            } else {
                script = NSAppleScript(source: Self.source(for: bundleID))
                scripts[bundleID] = script
            }
            var error: NSDictionary?
            let result = script?.executeAndReturnError(&error)
            guard error == nil, let string = result?.stringValue, !string.isEmpty,
                  let url = URL(string: string) else {
                completion(.unreadable)
                return
            }
            completion(.url(url))
        }
    }
}
