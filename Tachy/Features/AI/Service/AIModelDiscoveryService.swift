import Foundation

final class AIModelDiscoveryService: Sendable {
    /// One session per process, not per editor sheet; cacheless so no response is cached on disk.
    private nonisolated static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        return URLSession(configuration: configuration, delegate: AIRedirectGuard(), delegateQueue: nil)
    }()

    /// A model list, even OpenRouter's, is a few hundred KB; more is read as unreadable.
    static let bodyLimit = 2 * 1_048_576

    func models(
        provider: AIProviderKind, baseURL: URL, apiKey: String, headers: [String: String]
    ) async throws -> [AIModelDiscovery.Model] {
        let query = try AIModelDiscovery.query(
            provider: provider, baseURL: baseURL, apiKey: apiKey,
            appTitle: Bundle.main.appDisplayName, headers: headers)
        guard let url = query.request.url, AIEndpointPolicy.allows(url) else {
            throw AIEndpointPolicy.ValidationError.insecureRemoteURL
        }
        let (bytes, response) = try await Self.session.bytes(for: query.request)
        var data = Data()
        for try await byte in bytes {
            data.append(byte)
            guard data.count <= Self.bodyLimit else {
                throw AIModelDiscovery.DiscoveryError.malformedResponse
            }
        }
        try Task.checkCancellation()
        guard let response = response as? HTTPURLResponse else {
            throw AIModelDiscovery.DiscoveryError.unavailable
        }
        switch response.statusCode {
        case let status where AIRedirectGuard.isRefusedRedirect(status):
            throw AIModelDiscovery.DiscoveryError.redirected
        case 200:
            do {
                return try AIModelDiscovery.decode(data, shape: query.responseShape)
            } catch {
                throw AIModelDiscovery.DiscoveryError.malformedResponse
            }
        case 401, 403:
            throw AIModelDiscovery.DiscoveryError.rejectedKey
        case 404, 405, 501:
            throw AIModelDiscovery.DiscoveryError.unsupported
        default:
            throw AIModelDiscovery.DiscoveryError.unavailable
        }
    }
}
