import Foundation

struct AIModelOption: Identifiable {
    let selection: AIModelSelection
    let title: String
    let sourceTitle: String
    let menuIcon: PopoverMenuIcon

    static let appleIntelligenceIcon = PopoverMenuIcon.symbol("apple.intelligence")

    @MainActor
    static func availableGroups(settings: AISettingsStore) -> [AIModelOptionGroup] {
        // The default stays listed even when unticked, or the picker could not show what it holds.
        func shown(_ model: String, _ source: AIModelSource) -> Bool {
            settings.isModelShown(model, in: source)
                || (settings.defaultModel?.source == source && settings.defaultModel?.model == model)
        }
        return groupedCatalog(
            appleIntelligence: settings.isAppleIntelligenceAvailable()
                && settings.isRouteEnabled(.appleIntelligence),
            connections: settings.connections.compactMap { connection in
                guard settings.isRouteEnabled(.api(connection.id)) else { return nil }
                var trimmed = connection
                trimmed.models.removeAll { !shown($0, .api(connection.id)) }
                return trimmed
            })
    }

    /// An unrecognised model keeps the generic sparkle rather than borrowing someone's mark.
    static func icon(_ brand: AIBrand?) -> PopoverMenuIcon {
        brand.map { .asset($0.assetName) } ?? .symbol("sparkles")
    }

    /// Every route the Mac can reach, on-device first: it is the one an unconfigured Mac has.
    private static func catalog(
        appleIntelligence: Bool, connections: [AIConnection]
    ) -> [AIModelOption] {
        let onDevice =
            appleIntelligence
            ? [
                AIModelOption(
                    selection: .appleIntelligence, title: AppleIntelligence.title,
                    sourceTitle: String(localized: "On device"), menuIcon: appleIntelligenceIcon)
            ] : []
        let api = connections.flatMap { connection in
            connection.models.map { model in
                AIModelOption(
                    selection: .api(connection: connection.id, model: model, effort: nil),
                    title: model,
                    sourceTitle: connection.title,
                    menuIcon: icon(AIBrand.resolve(provider: connection.provider, model: model)))
            }
        }
        return onDevice + api
    }

    private static func groupedCatalog(
        appleIntelligence: Bool, connections: [AIConnection]
    ) -> [AIModelOptionGroup] {
        var groups: [AIModelOptionGroup] = []
        for option in catalog(appleIntelligence: appleIntelligence, connections: connections) {
            if groups.last?.id == option.selection.source {
                groups[groups.count - 1].options.append(option)
            } else {
                groups.append(
                    AIModelOptionGroup(
                        source: option.selection.source, title: option.sourceTitle,
                        options: [option]))
            }
        }
        return groups
    }

    /// The model list only names a route; the effort it comes with is the one that route defaults to.
    @MainActor
    static func withDefaultEffort(
        _ selection: AIModelSelection, settings: AISettingsStore
    ) -> AIModelSelection {
        switch selection.source {
        case .appleIntelligence:
            return selection
        case .api(let connection):
            return selection.withEffort(
                settings.connection(id: connection)?
                    .reasoningOptions(for: selection.model)?.resolvedEffort(nil))
        }
    }

    @MainActor
    static func efforts(
        for selection: AIModelSelection?, settings: AISettingsStore
    ) -> [AIReasoningEffort] {
        guard let selection else { return [] }
        switch selection.source {
        case .appleIntelligence:
            return []
        case .api(let connection):
            return settings.connection(id: connection)?.reasoningOptions(for: selection.model)?
                .efforts.map { AIReasoningEffort(id: $0) } ?? []
        }
    }

    var id: AIModelSelection { selection }
    func matches(_ other: AIModelSelection) -> Bool {
        selection.source == other.source && selection.model == other.model
    }
}

struct AIModelOptionGroup: Identifiable {
    let source: AIModelSource
    let title: String
    var options: [AIModelOption]
    var id: AIModelSource { source }
}
