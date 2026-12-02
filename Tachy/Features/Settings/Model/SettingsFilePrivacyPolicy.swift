import Foundation

/// What settings.json may loosen: any same-user process can write it, so mostly nothing.
enum SettingsFilePrivacyPolicy {
    static func allowsClipboardEnabled(_ current: Bool, _ proposed: Bool) -> Bool {
        !proposed || current
    }

    /// Days, with -1 meaning forever, as `ClipboardRetention` and `AIRetention` store them.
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

    /// Web search sends prompts to a search engine, so only the Settings window may switch it on.
    static func allowsWebSearch(_ current: Bool, _ proposed: Bool) -> Bool {
        !proposed || current
    }

    /// The prompt rides on every request, so the file may clear it but never write one.
    static func allowsSystemPrompt(_ current: String, _ proposed: String) -> Bool {
        proposed.isEmpty || proposed == current
    }

    private static func span(_ days: Int) -> Int {
        days < 0 ? .max : days
    }
}
