// Fails when a process, AppleScript or network API appears in Tinycast/ outside its allow-list.
// Each entry names why that file needs the API; adding one is a security review, not a formality.
import Foundation

@MainActor
struct SecurityBoundaryTests {
    static var failures = 0
    static var passes = 0

    struct Boundary {
        let api: String
        let pattern: String
        /// Path prefixes under `Tinycast/`, each with the reason it may use the API.
        let allowed: [String: String]
    }

    static let boundaries = [
        Boundary(
            api: "NSAppleScript", pattern: #"NSAppleScript"#,
            allowed: [
                "Features/SystemActions/Service/SystemActionRunner.swift":
                    "constant System Events and Finder scripts for restart, shut down, log out, "
                    + "dark mode and Empty Trash; no user input reaches the source"
            ]),
        Boundary(
            api: "Process(", pattern: #"\bProcess\("#,
            allowed: [
                "Features/SystemActions/Service/SystemActionRunner.swift":
                    "pmset, defaults and killall with constant arguments",
                "Features/Clipboard/Service/ClipboardTextWorker.swift":
                    "the bundled OCR helper, fixed modes, killed on every exit path",
                "Platform/Images/ImageThumbnail.swift":
                    "the bundled helper's thumbnail mode, so a full-size decode leaves the app",
                "Platform/ProcessLink.swift": "launches this executable as the Settings role",
                "Platform/RelaunchRunner.swift":
                    "/bin/sh waits for this pid, then opens our own bundle path, single-quoted"
            ]),
        Boundary(
            api: "URLSession", pattern: #"URLSession"#,
            allowed: [
                "Features/AI/Service/":
                    "the user-configured AI provider, on a private ephemeral session"
            ]),
        Boundary(api: "NWConnection", pattern: #"NWConnection"#, allowed: [:])
    ]

    static func main() throws {
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
            .appending(path: "Tinycast", directoryHint: .isDirectory)
        let sources = try swiftSources(under: root)
        expect(sources.count > 100, "the scan found the app's sources (\(sources.count) files)")
        for boundary in boundaries {
            let regex = try NSRegularExpression(pattern: boundary.pattern)
            var users: Set<String> = []
            for (path, text) in sources
            where regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil {
                users.insert(path)
                let allowed = boundary.allowed.keys.contains { path.hasPrefix($0) }
                expect(allowed, "\(path) uses \(boundary.api) but is not on its allow-list")
            }
            for prefix in boundary.allowed.keys {
                expect(
                    users.contains { $0.hasPrefix(prefix) },
                    "\(prefix) is allowed \(boundary.api) but no longer uses it; drop the entry")
            }
        }

        print("\(passes)/\(passes + failures) passed")
        if failures > 0 { exit(1) }
    }

    static func swiftSources(under root: URL) throws -> [(path: String, text: String)] {
        guard let walker = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
        else { return [] }
        var sources: [(path: String, text: String)] = []
        let prefix = root.standardizedFileURL.path + "/"
        for case let url as URL in walker where url.pathExtension == "swift" {
            let path = String(url.standardizedFileURL.path.dropFirst(prefix.count))
            sources.append((path, try String(contentsOf: url, encoding: .utf8)))
        }
        return sources
    }

    static func expect(_ condition: Bool, _ label: String) {
        if condition {
            passes += 1
        } else {
            failures += 1
            print("FAIL: \(label)")
        }
    }
}

// A lone source compiles as main.swift, where `@main` is not allowed.
try SecurityBoundaryTests.main()
