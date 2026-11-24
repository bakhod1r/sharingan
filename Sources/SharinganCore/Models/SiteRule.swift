import Foundation

/// Allowed-site rules: hosts stored normalized (lowercase, no scheme/path/port/`www.`).
public enum SiteRule {
    /// Normalizes user input or a URL string to a bare host, or nil if not a valid site.
    public static func normalize(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return nil }
        let withScheme = trimmed.contains("://") ? trimmed : "https://" + trimmed
        guard let host = URLComponents(string: withScheme)?.host else { return nil }
        return clean(host)
    }

    /// `h == r` or `h` is a subdomain of `r`.
    public static func matches(host: String, rule: String) -> Bool {
        host == rule || host.hasSuffix("." + rule)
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
