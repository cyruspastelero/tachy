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

    static func isLoopback(_ value: String) -> Bool {
        guard let host = URL(string: value)?.host() else { return false }
        return isLoopback(host: host)
    }

    /// Exact names only: `localhost.example.com` is someone else's machine.
    private static func isLoopback(host: String) -> Bool {
        ["localhost", "127.0.0.1", "::1", "[::1]"].contains(host.lowercased())
    }
}
