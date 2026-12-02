import Foundation

/// What settings.json may loosen: any same-user process can write it, so mostly nothing.
enum SettingsFilePrivacyPolicy {
    static func allowsClipboardEnabled(_ current: Bool, _ proposed: Bool) -> Bool {
        !proposed || current
    }

    /// Days, with -1 meaning forever, as `ClipboardRetention` stores them.
    static func allowsRetentionDays(_ current: Int, _ proposed: Int) -> Bool {
        span(proposed) <= span(current)
    }

    static func allowsExcludedApps(_ current: [String], _ proposed: [String]) -> Bool {
        Set(current).isSubset(of: proposed)
    }

    /// Only back to the default: a folder elsewhere could hand the keyword listener any snippet.
    static func allowsSnippetsFolder(_ current: String?, _ proposed: String?) -> Bool {
        proposed == nil || proposed == current
    }

    private static func span(_ days: Int) -> Int {
        days < 0 ? .max : days
    }
}
