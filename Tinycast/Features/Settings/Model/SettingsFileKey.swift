import Foundation

/// Every key settings.json holds, in the order the file lists them; the raw value is its path.
enum SettingsFileKey: String, CaseIterable, Sendable {
    // Spelled out, so renaming a case can never rename a key in someone's file.
    case launcherShortcut = "general.launcherShortcut"
    case showInMenuBar = "general.showInMenuBar"
    case popToRootTimeout = "general.popToRootSeconds"
    case escapeKeyBehavior = "general.escapeKeyBehavior"
    case autoSwitchInputSource = "general.autoSwitchInputSource"
    case language = "general.language"
    case appearance = "appearance.theme"
    case animationsEnabled = "appearance.animations"
    case iconStyle = "appearance.iconStyle"
    case interfaceSize = "appearance.interfaceSize"
    case compactMode = "appearance.compactMode"
    case compactBarCommands = "appearance.compactBarCommands"
    case openOnCursorScreen = "appearance.followCursorAcrossDisplays"
    case paletteDraggable = "appearance.dragToReposition"
    case hyperKey = "hyperKey.key"
    case hyperKeyIncludesShift = "hyperKey.includesShift"
    case hyperKeyQuickPress = "hyperKey.quickPress"
    case hyperKeySecureInputCompatibility = "hyperKey.secureInputCompatibility"
    case calcNumberStyle = "calculator.numberStyle"
    case launcherShowsSuggestions = "search.showsSuggestions"
    case rootSearchSensitivity = "search.sensitivity"
    case applicationsEnabled = "applications.enabled"
    case searchScopes = "applications.searchScopes"
    case applications = "applications.apps"
    case systemSettingsEnabled = "systemSettings.enabled"
    case systemSettings = "systemSettings.panes"
    case systemActionsEnabled = "systemActions.enabled"
    case systemActions = "systemActions.actions"
    case builtInCommandsEnabled = "commands.builtInEnabled"
    case builtInCommands = "commands.builtIn"
    case aiEnabled = "ai.enabled"
    case aiWebSearch = "ai.webSearch"
    case aiChoices = "ai.choices"
    case aiExpandsReasoning = "ai.expandsReasoning"
    case aiUsageMenuBar = "ai.usageMenuBar"
    case aiUsageAlerts = "ai.usageAlerts"
    case aiSystemPrompt = "ai.systemPrompt"
    case aiSystemPromptEnabled = "ai.systemPromptEnabled"
    case aiRetention = "ai.retentionDays"
    case aiOpensTo = "ai.opensTo"
    case aiNewChatAfter = "ai.newChatAfterMinutes"
    case aiToolRounds = "ai.toolRounds"
    case aiCommands = "ai.commands"
    case quickActionLanguage = "quickActions.targetLanguage"
    case quickActionCommands = "quickActions.commands"
    case snippetsShowInLauncher = "snippets.showInLauncher"
    case snippetsFolder = "snippets.folder"
    case snippetDefaultAction = "snippets.defaultAction"
    case snippetsCommands = "snippets.commands"
    case clipboardEnabled = "clipboard.enabled"
    case clipboardRetention = "clipboard.retentionDays"
    case clipboardDefaultAction = "clipboard.defaultAction"
    case clipboardDisabledApps = "clipboard.disabledApps"
    case clipboardCommands = "clipboard.commands"
    case extensionsShowInLauncher = "extensions.showInLauncher"

    var section: String { String(rawValue.prefix { $0 != "." }) }

    var name: String { String(rawValue.drop { $0 != "." }.dropFirst()) }

    /// Every section, in file order.
    static let sections: [String] = allCases.reduce(into: []) { sections, key in
        if sections.last != key.section { sections.append(key.section) }
    }
}
