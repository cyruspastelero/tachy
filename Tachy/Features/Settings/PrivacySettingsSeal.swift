import CryptoKit
import Foundation

/// An HMAC, keyed from Tachy's Keychain, over every setting that widens what Tachy records, sends
/// or listens for, so a value another process writes into the defaults is never taken as consent.
struct PrivacySettingsSeal {
    enum Verdict: Equatable { case intact, unsealed, tampered }
    /// `.reset` means a loosened value was put back to its default, which the user hears about.
    enum Outcome: Equatable { case intact, sealed, reset }

    static let sealKey = "privacySettingsSeal"
    static let switches: [AppSettingsKey] = [
        .clipboardEnabled, .aiEnabled, .snippetsEnabled, .quickActionsEnabled
    ]
    static let sealedSettings = switches + [.clipboardRetention, .clipboardDisabledApps, .aiConnections]
    static let hotKeyPrefix = "hotkey."
    static let hotKeyIndexes = [
        "boundAppBundleIDs", "boundPaneBundleIDs", "boundQuickActionIDs", "boundSnippetIDs"
    ]

    let defaults: UserDefaults
    let key: SymmetricKey

    /// Every sealed key the defaults answer for, from any domain they read.
    func snapshot() -> [String: Any] {
        defaults.dictionaryRepresentation().filter { name, _ in Self.isSealed(name) }
    }

    func verdict() -> Verdict {
        guard let code = defaults.data(forKey: Self.sealKey) else { return .unsealed }
        return isValid(code, for: snapshot()) ? .intact : .tampered
    }

    func seal() {
        let code = HMAC<SHA256>.authenticationCode(for: Self.canonical(snapshot()), using: key)
        defaults.set(Data(code), forKey: Self.sealKey)
    }

    /// After Tachy's own write; only over a state it sealed, so a value slipped in stays caught.
    @discardableResult
    func reseal(from before: [String: Any]) -> Bool {
        guard let code = defaults.data(forKey: Self.sealKey), isValid(code, for: before) else {
            return false
        }
        seal()
        return true
    }

    /// Run before anything reads a sealed key. Unsealed is an install from before the seal.
    func enforce() -> Outcome {
        let values = snapshot()
        let outcome: Outcome
        switch verdict() {
        case .intact:
            return .intact
        case .tampered:
            reset(Array(values.keys))
            outcome = .reset
        case .unsealed:
            let loosened = values.filter { !Self.isSafe($0.key, $0.value) }.map(\.key)
            reset(loosened)
            outcome = loosened.isEmpty ? .sealed : .reset
        }
        seal()
        return outcome
    }

    /// Writes the safe value over a key still read from another domain, such as the global one.
    private func reset(_ names: [String]) {
        for name in names {
            defaults.removeObject(forKey: name)
            guard defaults.object(forKey: name) != nil else { continue }
            defaults.set(Self.safeValue(name), forKey: name)
        }
    }

    private func isValid(_ code: Data, for values: [String: Any]) -> Bool {
        HMAC<SHA256>.isValidAuthenticationCode(code, authenticating: Self.canonical(values), using: key)
    }

    static func isSealed(_ name: String) -> Bool {
        name.hasPrefix(hotKeyPrefix) || hotKeyIndexes.contains(name)
            || sealedSettings.contains { $0.rawValue == name }
    }

    /// No looser than the default; an unreadable value reads as the default, so it counts as safe.
    static func isSafe(_ name: String, _ value: Any) -> Bool {
        switch AppSettingsKey(rawValue: name) {
        case .clipboardRetention:
            guard let retention = (value as? Int).flatMap(ClipboardRetention.init) else { return true }
            return retention != .forever && retention.rawValue <= ClipboardRetention.standard.rawValue
        case .clipboardDisabledApps:
            guard let apps = value as? [String] else { return true }
            return Set(ClipboardCapturePolicy.defaultExcludedApps).isSubset(of: apps)
        case .aiConnections:
            guard let data = value as? Data,
                let connections = (try? JSONSerialization.jsonObject(with: data)) as? [Any]
            else { return true }
            return connections.isEmpty
        case let key? where switches.contains(key):
            return (value as? Bool) != true
        default:
            return true
        }
    }

    private static func safeValue(_ name: String) -> Any {
        switch AppSettingsKey(rawValue: name) {
        case .clipboardRetention: ClipboardRetention.standard.rawValue
        case .clipboardDisabledApps: ClipboardCapturePolicy.defaultExcludedApps
        case .aiConnections: Data("[]".utf8)
        case let key? where switches.contains(key): false
        default: hotKeyIndexes.contains(name) ? [String]() : ""
        }
    }

    /// Sorted names, each value as an XML property list, so equal settings give equal bytes.
    private static func canonical(_ values: [String: Any]) -> Data {
        var bytes = Data()
        for name in values.keys.sorted() {
            let value = (try? PropertyListSerialization.data(
                fromPropertyList: values[name] as Any, format: .xml, options: 0)) ?? Data()
            for part in [Data(name.utf8), value] {
                withUnsafeBytes(of: UInt64(part.count).bigEndian) { bytes.append(contentsOf: $0) }
                bytes.append(part)
            }
        }
        return bytes
    }
}
