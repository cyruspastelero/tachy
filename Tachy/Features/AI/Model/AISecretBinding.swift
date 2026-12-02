import Foundation

/// A Keychain secret sealed with the origin it was saved for; another base URL reads it as unbound.
enum AISecretBinding {
    enum Read<Value: Equatable & Sendable>: Equatable, Sendable {
        case missing
        case unbound
        case value(Value)
    }

    private struct Envelope: Codable {
        let origin: String
        let value: String
    }

    static var endpointChangedMessage: String {
        String(
            localized: """
                The endpoint changed since its key was saved. Re-enter the API key in Settings.
                """)
    }

    static func seal(_ value: String, for baseURL: String) -> String? {
        guard let origin = AIEndpointPolicy.origin(of: baseURL),
            let data = try? JSONEncoder().encode(Envelope(origin: origin, value: value))
        else { return nil }
        return String(bytes: data, encoding: .utf8)
    }

    /// A secret saved before binding has no origin, so it is never sent: the user enters it again.
    static func unseal(_ stored: String?, for baseURL: String) -> Read<String> {
        guard let stored else { return .missing }
        guard let envelope = try? JSONDecoder().decode(Envelope.self, from: Data(stored.utf8)),
            let origin = AIEndpointPolicy.origin(of: baseURL), envelope.origin == origin
        else { return .unbound }
        return .value(envelope.value)
    }
}
