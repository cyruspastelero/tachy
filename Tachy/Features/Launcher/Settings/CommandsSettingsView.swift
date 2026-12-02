import SwiftUI

struct CommandsSettingsView: View {
    var body: some View {
        Form {
            LauncherCategorySwitchSection(
                kind: .command, anchor: .commandsCommands, title: "Enable Commands")

            LauncherItemsSection(
                kind: .command,
                anchor: .commandsCommands,
                searchPrompt: "Search commands…",
                emptyMessage: LocalizedStringResource("commands-empty", defaultValue: "Nothing here yet."))
        }
        .formStyle(.grouped)
        .settingsScrollTarget(.commands)
        .releasesFocusOnOutsideClick()
    }
}
