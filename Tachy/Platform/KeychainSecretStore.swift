import Foundation
import Security

struct KeychainSecretStore: Sendable {
    enum StoreError: Error {
        case invalidEncoding
        case keychain(OSStatus)
    }

    private let service: String

    /// Every scope the app stores under, named here so the whole keychain surface is one list.
    static let aiAPIKeys = KeychainSecretStore(scope: "ai-api-keys")
    static let aiRequestHeaders = KeychainSecretStore(scope: "ai-request-headers")
    static let settingsSeal = KeychainSecretStore(scope: "settings-seal")

    init(scope: String, bundleIdentifier: String? = Bundle.main.bundleIdentifier) {
        service = "\(bundleIdentifier ?? "ph.pastelero.tachy").\(scope)"
    }

    /// Released only to its saved origin, so a base URL edited outside Settings gets nothing.
    func secret(for account: UUID, boundTo baseURL: String) throws -> AISecretBinding.Read<String> {
        AISecretBinding.unseal(try storedSecret(for: account), for: baseURL)
    }

    func setSecret(_ secret: String, for account: UUID, boundTo baseURL: String) throws {
        guard let sealed = AISecretBinding.seal(secret, for: baseURL) else {
            throw StoreError.invalidEncoding
        }
        try store(sealed, for: account)
    }

    /// Unbound: for a secret Tachy makes for itself, which no endpoint ever sees.
    func ownSecret(for account: UUID) throws -> String? { try storedSecret(for: account) }

    func setOwnSecret(_ secret: String, for account: UUID) throws { try store(secret, for: account) }

    func removeSecret(for account: UUID) throws {
        let status = SecItemDelete(query(for: account, returningData: false) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw StoreError.keychain(status)
        }
    }

    /// One JSON item per account; a failed read throws, a garbled item reads as none.
    func values(
        for account: UUID, boundTo baseURL: String
    ) throws -> AISecretBinding.Read<[String: String]> {
        switch try secret(for: account, boundTo: baseURL) {
        case .missing: return .missing
        case .unbound: return .unbound
        case .value(let stored):
            let values = try? JSONDecoder().decode([String: String].self, from: Data(stored.utf8))
            return values.map { .value($0) } ?? .missing
        }
    }

    func setValues(_ values: [String: String], for account: UUID, boundTo baseURL: String) throws {
        guard !values.isEmpty else { return try removeSecret(for: account) }
        guard let encoded = String(bytes: try JSONEncoder().encode(values), encoding: .utf8) else {
            throw StoreError.invalidEncoding
        }
        try setSecret(encoded, for: account, boundTo: baseURL)
    }

    private func storedSecret(for account: UUID) throws -> String? {
        var result: CFTypeRef?
        let status = SecItemCopyMatching(
            query(for: account, returningData: true) as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess else { throw StoreError.keychain(status) }
        guard let data = result as? Data, let secret = String(data: data, encoding: .utf8) else {
            throw StoreError.invalidEncoding
        }
        return secret
    }

    /// Delete then add, so an item saved with older attributes is re-saved with today's.
    private func store(_ secret: String, for account: UUID) throws {
        guard let data = secret.data(using: .utf8) else { throw StoreError.invalidEncoding }
        try removeSecret(for: account)
        var addition = query(for: account, returningData: false)
        addition[kSecValueData as String] = data
        addition[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        let status = SecItemAdd(addition as CFDictionary, nil)
        guard status == errSecSuccess else { throw StoreError.keychain(status) }
    }

    private func query(for account: UUID, returningData: Bool) -> [String: Any] {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account.uuidString,
            kSecAttrSynchronizable as String: false
        ]
        if returningData {
            query[kSecReturnData as String] = true
            query[kSecMatchLimit as String] = kSecMatchLimitOne
        }
        return query
    }
}
