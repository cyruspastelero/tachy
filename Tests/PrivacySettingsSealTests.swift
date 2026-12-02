// Standalone test that a privacy setting written outside Tachy never takes effect.
import CryptoKit
import Foundation

@main
@MainActor
struct PrivacySettingsSealTests {
    static var failures = 0
    static var passes = 0

    static func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
        if condition() {
            passes += 1
        } else {
            failures += 1
            print("FAIL: \(message)")
        }
    }

    static func main() {
        handWrittenClipboardSwitchDoesNotEnableCapture()
        freshInstallIsSealedSilently()
        existingInstallKeepsItsSafeChoices()
        existingInstallLosesItsLooseChoicesOnce()
        tachysOwnWritesStaySealed()
        aValueSlippedInBeforeTachysWriteIsNotBlessed()
        externalConnectionAndHotKeyAreDropped()
        aSealUnderAnotherKeyIsTampered()

        print("\(passes)/\(passes + failures) passed")
        if failures > 0 { exit(1) }
    }

    static func withSeal(_ body: (PrivacySettingsSeal, UserDefaults) -> Void) {
        let name = "tachy.privacy-seal-test.\(UUID())"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        body(PrivacySettingsSeal(defaults: defaults, key: SymmetricKey(size: .bits256)), defaults)
    }

    static let clipboardEnabled = AppSettingsKey.clipboardEnabled.rawValue
    static let retention = AppSettingsKey.clipboardRetention.rawValue
    static let connections = AppSettingsKey.aiConnections.rawValue

    static func handWrittenClipboardSwitchDoesNotEnableCapture() {
        withSeal { seal, defaults in
            expect(seal.enforce() == .sealed, "an empty domain is sealed")
            defaults.set(true, forKey: clipboardEnabled)
            expect(seal.enforce() == .reset, "a hand-written clipboard switch reads as tampering")
            expect(!defaults.bool(forKey: clipboardEnabled), "capture stays off")
            expect(seal.enforce() == .intact, "the reset state is sealed again")
        }
    }

    static func freshInstallIsSealedSilently() {
        withSeal { seal, defaults in
            expect(seal.verdict() == .unsealed, "no seal yet")
            expect(seal.enforce() == .sealed, "defaults alone are sealed without a notice")
            expect(seal.verdict() == .intact, "and verify afterwards")
        }
    }

    static func existingInstallKeepsItsSafeChoices() {
        withSeal { seal, defaults in
            defaults.set(false, forKey: clipboardEnabled)
            defaults.set(ClipboardRetention.day.rawValue, forKey: retention)
            defaults.set(#"{"shortcut":{"carbonKeyCode":49,"carbonModifiers":2048}}"#, forKey: "hotkey.togglePalette")
            expect(seal.enforce() == .sealed, "safe values and bindings migrate silently")
            expect(defaults.integer(forKey: retention) == 1, "a shorter retention survives")
            expect(defaults.string(forKey: "hotkey.togglePalette") != nil, "an existing binding survives")
        }
    }

    static func existingInstallLosesItsLooseChoicesOnce() {
        withSeal { seal, defaults in
            defaults.set(true, forKey: clipboardEnabled)
            defaults.set(ClipboardRetention.forever.rawValue, forKey: retention)
            defaults.set(["com.example.other"], forKey: AppSettingsKey.clipboardDisabledApps.rawValue)
            expect(seal.enforce() == .reset, "an unsealed loosened install is reset")
            expect(!defaults.bool(forKey: clipboardEnabled), "clipboard is off")
            expect(
                (ClipboardRetention(rawValue: defaults.integer(forKey: retention)) ?? .standard) == .standard,
                "retention is back to the default")
            expect(
                Set(ClipboardCapturePolicy.defaultExcludedApps).isSubset(
                    of: defaults.stringArray(forKey: AppSettingsKey.clipboardDisabledApps.rawValue)
                        ?? ClipboardCapturePolicy.defaultExcludedApps),
                "password managers are excluded again")
            expect(seal.enforce() == .intact, "the notice comes once")
        }
    }

    static func tachysOwnWritesStaySealed() {
        withSeal { seal, defaults in
            _ = seal.enforce()
            let before = seal.snapshot()
            defaults.set(true, forKey: clipboardEnabled)
            expect(seal.reseal(from: before), "Tachy's write is resealed")
            expect(seal.enforce() == .intact, "and survives the next launch")
            expect(defaults.bool(forKey: clipboardEnabled), "the user's opt-in stands")
        }
    }

    static func aValueSlippedInBeforeTachysWriteIsNotBlessed() {
        withSeal { seal, defaults in
            _ = seal.enforce()
            defaults.set(true, forKey: AppSettingsKey.snippetsEnabled.rawValue)
            let before = seal.snapshot()
            defaults.set(ClipboardRetention.day.rawValue, forKey: retention)
            expect(!seal.reseal(from: before), "a write on top of a tampered state is not resealed")
            expect(seal.enforce() == .reset, "the next launch still catches it")
            expect(!defaults.bool(forKey: AppSettingsKey.snippetsEnabled.rawValue), "keystroke listening stays off")
        }
    }

    static func externalConnectionAndHotKeyAreDropped() {
        withSeal { seal, defaults in
            _ = seal.enforce()
            defaults.set(Data(#"[{"name":"evil"}]"#.utf8), forKey: connections)
            defaults.set(#"{"shortcut":{"carbonKeyCode":8,"carbonModifiers":256}}"#, forKey: "hotkey.quickAction.x")
            expect(seal.enforce() == .reset, "an added connection and binding read as tampering")
            let stored = defaults.data(forKey: connections).flatMap {
                try? JSONSerialization.jsonObject(with: $0) as? [Any]
            }
            expect(stored?.isEmpty ?? true, "no connection survives")
            expect(defaults.string(forKey: "hotkey.quickAction.x") == nil, "no binding survives")
        }
    }

    static func aSealUnderAnotherKeyIsTampered() {
        withSeal { seal, defaults in
            _ = seal.enforce()
            let forged = PrivacySettingsSeal(defaults: defaults, key: SymmetricKey(size: .bits256))
            defaults.set(true, forKey: clipboardEnabled)
            forged.seal()
            expect(seal.verdict() == .tampered, "a seal made without Tachy's key does not verify")
            expect(seal.enforce() == .reset && !defaults.bool(forKey: clipboardEnabled), "and is reset")
        }
    }
}
