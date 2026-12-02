import FoundationModels
import Foundation

@MainActor
enum AIProviderFactory {
    /// `guardrails` reaches only the on-device model, the one route that filters locally.
    static func make(
        selection: AIModelSelection,
        settings: AISettingsStore,
        keyStore: KeychainSecretStore = .aiAPIKeys,
        guardrails: SystemLanguageModel.Guardrails = .default
    ) throws -> any AIProvider {
        switch selection {
        case .appleIntelligence:
            guard settings.isRouteEnabled(.appleIntelligence) else {
                throw AIProviderError.unavailable(
                    String(localized: "Apple Intelligence is disabled in AI Settings."))
            }
            if let message = AppleIntelligenceProvider.status().message {
                throw AIProviderError.unavailable(message)
            }
            return AppleIntelligenceProvider(guardrails: guardrails)
        case .api(let connectionID, let model, let savedEffort):
            guard let connection = settings.connection(id: connectionID) else {
                throw AIProviderError.unavailable(String(localized: "Choose an API connection in Settings."))
            }
            guard settings.isRouteEnabled(.api(connectionID)) else {
                throw AIProviderError.unavailable(
                    String(localized: "\(connection.title) is disabled in AI Settings."))
            }
            let baseURL: URL
            do {
                baseURL = try AIEndpointPolicy.validate(connection.baseURL)
            } catch let error as AIEndpointPolicy.ValidationError {
                throw AIProviderError.unavailable(error.localizedDescription)
            }
            let key: String
            let headers: [String: String]
            do {
                key = try released(
                    keyStore.secret(for: connection.id, boundTo: connection.baseURL), or: "")
            } catch let error as AIProviderError {
                throw error
            } catch {
                throw AIProviderError.unavailable(
                    String(localized: "The API key could not be read from Keychain."))
            }
            do {
                headers = try released(
                    KeychainSecretStore.aiRequestHeaders.values(
                        for: connection.id, boundTo: connection.baseURL),
                    or: [:])
            } catch let error as AIProviderError {
                throw error
            } catch {
                throw AIProviderError.unavailable(
                    String(localized: "The request headers could not be read from Keychain."))
            }
            guard AIEndpointPolicy.isLoopback(connection.baseURL) || !key.isEmpty || !headers.isEmpty
            else {
                throw AIProviderError.unavailable(String(localized: "Add an API key in Settings."))
            }
            let effort = connection.offeredEffort(savedEffort, for: model)
            return HTTPAIProvider(
                configuration: AIHTTPConfiguration(
                    provider: connection.provider, baseURL: baseURL, model: model, effort: effort,
                    disablesThinking: effort == AIConnection.ReasoningOptions.noEffort
                        && connection.takesThinkingField,
                    maxOutputTokens: connection.outputLimits?[model], headers: headers),
                apiKey: key)
        }
    }

    /// A secret saved for another origin is refused, never sent: the base URL changed under it.
    private static func released<Value: Equatable & Sendable>(
        _ read: AISecretBinding.Read<Value>, or missing: Value
    ) throws -> Value {
        switch read {
        case .missing: return missing
        case .unbound: throw AIProviderError.unavailable(AISecretBinding.endpointChangedMessage)
        case .value(let value): return value
        }
    }
}
