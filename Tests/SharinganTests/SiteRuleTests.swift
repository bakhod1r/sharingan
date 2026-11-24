import Testing
import Foundation
@testable import SharinganCore

@Suite("SiteRule")
struct SiteRuleTests {
    @Test func normalizeStripsSchemePathWwwPort() {
        #expect(SiteRule.normalize("https://www.GitHub.com/x?y") == "github.com")
        #expect(SiteRule.normalize("github.com:443") == "github.com")
        #expect(SiteRule.normalize(" docs.rs ") == "docs.rs")
    }

    @Test func normalizeRejectsInvalid() {
        #expect(SiteRule.normalize("localhost") == nil)
        #expect(SiteRule.normalize("") == nil)
        #expect(SiteRule.normalize("   ") == nil)
    }

    @Test func matchesSubdomainsOnly() {
        #expect(SiteRule.matches(host: "docs.github.com", rule: "github.com"))
        #expect(SiteRule.matches(host: "github.com", rule: "github.com"))
        #expect(!SiteRule.matches(host: "github.com.evil.io", rule: "github.com"))
        #expect(!SiteRule.matches(host: "notgithub.com", rule: "github.com"))
    }

    @Test func normalizeForgivesWildcards() {
        #expect(SiteRule.normalize("*.github.com") == "github.com")
        #expect(SiteRule.normalize(".github.com") == "github.com")
        #expect(SiteRule.normalize("github.com.") == "github.com")
        #expect(SiteRule.normalize("git hub.com") == nil)
    }

    @Test func matchesIsCaseInsensitive() {
        #expect(SiteRule.matches(host: "docs.github.com", rule: "GitHub.com"))
    }

    @Test func hostOfURL() {
        #expect(SiteRule.host(of: URL(string: "https://www.github.com/a")!) == "github.com")
        #expect(SiteRule.host(of: URL(string: "about:blank")!) == nil)
        #expect(SiteRule.host(of: URL(string: "chrome://newtab")!) == nil)
        #expect(SiteRule.host(of: URL(string: "file:///x")!) == nil)
    }
}
