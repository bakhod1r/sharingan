import Foundation

/// Allowed-site rules: hosts stored normalized (lowercase, no scheme/path/port/`www.`).
public enum SiteRule {
    /// Normalizes user input or a URL string to a bare host, or nil if not a valid site.
    public static func normalize(_ input: String) -> String? {
        var trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !trimmed.contains("://") {
            if trimmed.hasPrefix("*.") { trimmed.removeFirst(2) }
            while trimmed.hasPrefix(".") { trimmed.removeFirst() }
        }
        guard !trimmed.isEmpty else { return nil }
        let withScheme = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard var host = URLComponents(string: withScheme)?.host else { return nil }
        if host.hasSuffix(".") { host.removeLast() }
        guard host.allSatisfy({ $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "." || $0 == "-") }) else { return nil }
        return clean(host)
    }

    /// `h == r` or `h` is a subdomain of `r`.
    public static func matches(host: String, rule: String) -> Bool {
        let h = host.lowercased(), r = rule.lowercased()
        return h == r || h.hasSuffix("." + r)
    }

    /// Normalized host of an http(s) URL; nil for any other scheme or hostless URL.
    public static func host(of url: URL) -> String? {
        guard let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = url.host?.lowercased() else { return nil }
        return clean(host)
    }

    private static func clean(_ host: String) -> String? {
        var h = host
        if h.hasPrefix("www.") { h.removeFirst(4) }
        guard !h.isEmpty, h.contains(".") else { return nil }
        return h
    }
}
