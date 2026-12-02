import Foundation

/// A reply is untrusted text: its links open only on the web or in Mail, and say where they go.
enum ChatLinkPolicy {
    private static let openableSchemes: Set<String> = ["http", "https", "mailto"]

    static func opens(_ url: URL) -> Bool {
        url.scheme.map { openableSchemes.contains($0.lowercased()) } ?? false
    }

    /// Shown on hover, so `[apple.com](https://evil.example)` gives itself away before a click.
    static func destination(of url: URL) -> String {
        guard url.scheme?.lowercased() == "mailto",
            var parts = URLComponents(url: url, resolvingAgainstBaseURL: false)
        else { return url.absoluteString }
        parts.query = nil
        return parts.string ?? url.absoluteString
    }
}
