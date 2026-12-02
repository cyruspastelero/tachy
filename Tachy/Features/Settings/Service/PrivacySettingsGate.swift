import CryptoKit
import Foundation
import os

/// The seal over `UserDefaults.standard`, keyed by a random secret in Tachy's Keychain.
@MainActor
enum PrivacySettingsGate {
    private static let account = UUID(uuidString: "5E2A1C0D-7B3F-4C8E-9A61-0F4D2B7E9C13")!
    private static let logger = Logger(subsystem: "com.tachy", category: "PrivacySettings")

    /// Nil when Keychain refuses: the gate then neither resets nor seals, and says so in the log.
    static let seal: PrivacySettingsSeal? = loadKey().map {
        PrivacySettingsSeal(defaults: .standard, key: $0)
    }

    /// Before any store reads the defaults; true when a loosened value was reset.
    static func enforceAtLaunch() -> Bool {
        guard let seal else { return false }
        let outcome = seal.enforce()
        if outcome == .reset {
            logger.warning("Privacy settings were changed outside Tachy and were reset")
        }
        return outcome == .reset
    }

    /// Wraps Tachy's own write to a sealed key, so the seal follows it.
    static func write(_ body: () -> Void) {
        guard let seal else { return body() }
        let before = seal.snapshot()
        body()
        if !seal.reseal(from: before) {
            logger.warning("Privacy settings changed outside Tachy; not resealing over them")
        }
    }

    private static func loadKey() -> SymmetricKey? {
        let store = KeychainSecretStore.settingsSeal
        do {
            if let stored = try store.ownSecret(for: account), let bytes = Data(base64Encoded: stored) {
                return SymmetricKey(data: bytes)
            }
            let key = SymmetricKey(size: .bits256)
            try store.setOwnSecret(key.withUnsafeBytes { Data($0) }.base64EncodedString(), for: account)
            return key
        } catch {
            logger.error("Settings seal key unavailable: \(String(describing: error), privacy: .public)")
            return nil
        }
    }
}
