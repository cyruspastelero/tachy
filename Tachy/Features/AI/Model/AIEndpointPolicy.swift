import Foundation

/// Where an AI request may go: HTTPS anywhere, plain HTTP only to this Mac (a local LiteLLM or Ollama).
enum AIEndpointPolicy {
    enum ValidationError: LocalizedError, Equatable {
        case invalidURL
        case insecureRemoteURL

        var errorDescription: String? {
            switch self {
            case .invalidURL: return String(localized: "Enter a valid provider base URL.")
            case .insecureRemoteURL:
                return String(localized: "Remote AI providers require an HTTPS base URL.")
            }
        }
    }

    /// Checked on save and again on every request, so a URL stored by hand cannot slip past.
    static func allows(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), let host = url.host(), !host.isEmpty else {
            return false
        }
        switch scheme {
        case "https": return true
        case "http": return isLoopback(host: host)
        default: return false
        }
    }

    static func validate(_ value: String) throws -> URL {
        let value = value.trimmingCharacters(in: .whitespacesAndNewlines)
        // Only the two schemes the transport speaks: `ftp://localhost` was once a valid provider.
        guard let url = URL(string: value), let scheme = url.scheme?.lowercased(),
            scheme == "https" || scheme == "http", url.host()?.isEmpty == false
        else {
            throw ValidationError.invalidURL
        }
        guard allows(url) else { throw ValidationError.insecureRemoteURL }
        return url
    }

    /// Scheme, host and port, with the default port filled in, so one endpoint has one spelling.
    static func origin(of url: URL) -> String? {
        guard let scheme = url.scheme?.lowercased(), scheme == "https" || scheme == "http",
            var host = url.host()?.lowercased(), !host.isEmpty
        else { return nil }
        if host.hasSuffix(".") { host.removeLast() }
        return "\(scheme)://\(host):\(url.port ?? (scheme == "https" ? 443 : 80))"
    }

    static func origin(of value: String) -> String? {
        URL(string: value.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap(origin(of:))
    }

    /// Never off the origin the request started at, so a key or header cannot follow a redirect.
    static func allowsRedirect(from original: URL, to target: URL) -> Bool {
        guard allows(target), let start = origin(of: original) else { return false }
        return origin(of: target) == start
    }

    static func isLoopback(_ value: String) -> Bool {
        guard let host = URL(string: value)?.host() else { return false }
        return isLoopback(host: host)
    }

    /// Exact names only: `localhost.example.com` is someone else's machine.
    private static func isLoopback(host: String) -> Bool {
        ["localhost", "127.0.0.1", "::1", "[::1]"].contains(host.lowercased())
    }
}
