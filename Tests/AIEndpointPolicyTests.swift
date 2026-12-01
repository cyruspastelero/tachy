import Foundation

@main
struct AIEndpointPolicyTests {
    static func main() {
        var failures = 0

        func check(_ description: String, _ condition: @autoclosure () -> Bool) {
            if condition() {
                print("PASS  \(description)")
            } else {
                print("FAIL  \(description)")
                failures += 1
            }
        }

        func allows(_ string: String) -> Bool {
            URL(string: string).map(AIEndpointPolicy.allows) ?? false
        }

        check("https to a remote host is allowed", allows("https://api.openai.com/v1"))
        check("https to a gateway on any port is allowed", allows("https://litellm.example.com:4000/v1"))
        check("http to localhost is allowed", allows("http://localhost:4000/v1"))
        check("http to LOCALHOST in capitals is allowed", allows("HTTP://LOCALHOST:11434/v1"))
        check("http to 127.0.0.1 is allowed", allows("http://127.0.0.1:11434/v1"))
        check("http to [::1] is allowed", allows("http://[::1]:8080/v1"))
        check("http to a remote host is refused", !allows("http://api.openai.com/v1"))
        check("http to a private network address is refused", !allows("http://192.168.1.20:4000/v1"))
        check("http to localhost.evil.com is refused", !allows("http://localhost.evil.com/v1"))
        check("http to 127.0.0.1.evil.com is refused", !allows("http://127.0.0.1.evil.com/v1"))
        check("localhost as userinfo does not make a host local", !allows("http://localhost@evil.com/v1"))
        check("file: is refused", !allows("file:///etc/hosts"))
        check("ftp: is refused, even to localhost", !allows("ftp://localhost/v1"))
        check("ws: is refused, even to localhost", !allows("ws://localhost:4000/v1"))
        check("http with no host is refused", !allows("http:///v1"))
        check("https with no host is refused", !allows("https://"))
        check("a bare host and port is refused", !allows("localhost:4000"))

        check(
            "validate returns the trimmed URL for an allowed endpoint",
            (try? AIEndpointPolicy.validate("  https://api.anthropic.com \n"))?.absoluteString
                == "https://api.anthropic.com")
        check(
            "validate names plain http to a remote host as insecure",
            validationError("http://api.openai.com/v1") == .insecureRemoteURL)
        check(
            "validate names a missing host as invalid",
            validationError("https://") == .invalidURL)
        check(
            "validate names another scheme as invalid",
            validationError("file:///etc/hosts") == .invalidURL)
        check(
            "the insecure error says why in words a reader can act on",
            AIEndpointPolicy.ValidationError.insecureRemoteURL.errorDescription?.contains("HTTPS")
                == true)
        check("isLoopback reads a whole base URL", AIEndpointPolicy.isLoopback("http://[::1]:8080"))
        check("isLoopback refuses a lookalike", !AIEndpointPolicy.isLoopback("http://localhost.evil.com"))

        print(failures == 0 ? "All AIEndpointPolicy tests passed" : "\(failures) failure(s)")
        if failures > 0 { exit(1) }
    }

    static func validationError(_ value: String) -> AIEndpointPolicy.ValidationError? {
        do {
            _ = try AIEndpointPolicy.validate(value)
            return nil
        } catch {
            return error as? AIEndpointPolicy.ValidationError
        }
    }
}
