import Foundation

/// Open on a copied file shows it; one that would run instead is revealed in Finder.
enum ClipOpenPolicy {
    static let runnableExtensions: Set<String> = [
        "app", "command", "tool", "sh", "zsh", "bash", "csh", "ksh", "pkg", "mpkg", "terminal",
        "workflow", "action", "scpt", "scptd", "applescript", "prefpane", "jar"
    ]

    /// The file's facts are gathered by the caller, so the rule stays testable off the disk.
    static func revealsInstead(path: String, isExecutableFile: Bool, isPackage: Bool) -> Bool {
        isExecutableFile || isPackage
            || runnableExtensions.contains((path as NSString).pathExtension.lowercased())
    }
}
