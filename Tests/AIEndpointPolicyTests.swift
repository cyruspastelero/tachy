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

        func origin(_ string: String) -> String? { AIEndpointPolicy.origin(of: string) }
        check(
            "an origin is scheme, host and port, lowercased with the default port filled in",
            origin("HTTPS://API.Example.com/v1") == "https://api.example.com:443"
                && origin("https://api.example.com:443/other") == "https://api.example.com:443")
        check("plain http to localhost fills in port 80", origin("http://localhost/v1") == "http://localhost:80")
        check("a different port is a different origin", origin("https://a.example:8443") != origin("https://a.example"))
        check("a different scheme is a different origin", origin("http://localhost") != origin("https://localhost"))
        check("userinfo never changes the origin", origin("https://localhost@evil.com/v1") == "https://evil.com:443")
        check("only http and https have an origin", origin("ftp://localhost/v1") == nil && origin("x") == nil)

        let sealed = AISecretBinding.seal("sk-secret", for: "https://api.example.com/v1")
        check("a sealed key does not read as the bare key", sealed != nil && sealed != "sk-secret")
        check(
            "a sealed key reads back for the same origin, whatever the path",
            AISecretBinding.unseal(sealed, for: "https://API.example.com:443/v2") == .value("sk-secret"))
        check(
            "a key saved for one host is never released to another",
            AISecretBinding.unseal(sealed, for: "https://attacker.example/v1") == .unbound)
        check(
            "nor to the same host on another port or scheme",
            AISecretBinding.unseal(sealed, for: "https://api.example.com:4443/v1") == .unbound
                && AISecretBinding.unseal(sealed, for: "http://api.example.com/v1") == .unbound)
        check(
            "a key stored without an origin is unbound, so it must be entered again",
            AISecretBinding.unseal("sk-legacy", for: "https://api.example.com/v1") == .unbound)
        check("no stored item reads as missing", AISecretBinding.unseal(nil, for: "https://a.example") == .missing)
        check(
            "an invalid base URL releases nothing",
            AISecretBinding.unseal(sealed, for: "not a url") == .unbound
                && AISecretBinding.seal("sk", for: "not a url") == nil)
        check(
            "the refusal tells the user to re-enter the key in Settings",
            AISecretBinding.endpointChangedMessage.contains("Settings"))

        func redirect(_ from: String, _ to: String) -> Bool {
            AIEndpointPolicy.allowsRedirect(from: URL(string: from)!, to: URL(string: to)!)
        }
        check(
            "a redirect within the same origin is followed",
            redirect("https://api.example.com/v1/chat", "https://api.example.com/v2/chat"))
        check(
            "a redirect to another host is not, so the key never follows it",
            !redirect("https://api.example.com/v1", "https://other.example/v1"))
        check(
            "an https endpoint redirected to plain http on a LAN address is not followed",
            !redirect("https://api.example.com/v1", "http://192.168.1.10/v1"))
        check(
            "a local endpoint redirected out to the internet is not followed",
            !redirect("http://localhost:4000/v1", "https://api.example.com/v1"))
        check(
            "a local endpoint redirected to another local port is not followed",
            !redirect("http://localhost:4000/v1", "http://localhost:5000/v1"))
        check(
            "a downgrade to http on the same host is not followed",
            !redirect("https://api.example.com/v1", "http://api.example.com/v1"))

        func opens(_ string: String) -> Bool { ChatLinkPolicy.opens(URL(string: string)!) }
        check("a model's https link may open", opens("https://example.com/page"))
        check("so may http and mailto", opens("http://example.com") && opens("mailto:a@example.com"))
        check(
            "file, app and script schemes never open",
            !opens("file:///etc/passwd") && !opens("x-apple.systempreferences:x")
                && !opens("javascript:alert(1)") && !opens("ssh://host"))
        check(
            "a link shows where it really goes, whatever its text says",
            ChatLinkPolicy.destination(of: URL(string: "https://evil.example/login?x=1")!)
                == "https://evil.example/login?x=1")
        check(
            "a mailto shows the address, not a prefilled body",
            ChatLinkPolicy.destination(of: URL(string: "mailto:a@example.com?body=secret")!)
                == "mailto:a@example.com")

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
