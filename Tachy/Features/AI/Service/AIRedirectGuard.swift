import Foundation

/// Follows a redirect only within the request's own origin, so a key or header never leaves it.
final class AIRedirectGuard: NSObject, URLSessionTaskDelegate, Sendable {
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest
    ) async -> URLRequest? {
        guard let original = task.originalRequest?.url, let target = request.url,
            AIEndpointPolicy.allowsRedirect(from: original, to: target)
        else { return nil }
        return request
    }

    /// A refused redirect hands back the 3xx itself, which is reported rather than parsed.
    static func isRefusedRedirect(_ status: Int) -> Bool {
        (300..<400).contains(status)
    }

    static var refusedMessage: String {
        AIModelDiscovery.DiscoveryError.redirected.localizedDescription
    }
}
