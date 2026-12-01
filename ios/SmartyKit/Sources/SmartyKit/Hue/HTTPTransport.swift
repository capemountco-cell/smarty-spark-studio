import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Sends one HTTP request. `URLSessionTransport` is the real implementation;
/// tests inject a mock bridge.
public protocol HTTPTransport: Sendable {
    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse)
}

public final class URLSessionTransport: HTTPTransport, @unchecked Sendable {
    private let session: URLSession

    /// Uses system TLS validation. Right for discovery.meethue.com.
    public init(session: URLSession = .shared) {
        self.session = session
    }

    /// A transport for talking to one Hue Bridge. The bridge's self-signed
    /// certificate is accepted for `host` only; every other host still gets
    /// full system validation.
    public static func bridge(host: String) -> URLSessionTransport {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 15
        configuration.waitsForConnectivity = false
        configuration.urlCache = nil
        configuration.httpCookieStorage = nil
        #if canImport(Security)
        let delegate = BridgeTrustDelegate(trustedHost: host)
        return URLSessionTransport(session: URLSession(configuration: configuration, delegate: delegate, delegateQueue: nil))
        #else
        return URLSessionTransport(session: URLSession(configuration: configuration))
        #endif
    }

    deinit {
        if session !== URLSession.shared {
            session.finishTasksAndInvalidate()
        }
    }

    public func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }
        return (data, http)
    }
}

#if canImport(Security)
import Security

/// Accepts the Hue Bridge's certificate, which is signed by Signify's private
/// CA rather than a public one, but ONLY when the server is the exact host the
/// user paired with. Any other host falls back to default system handling.
final class BridgeTrustDelegate: NSObject, URLSessionDelegate, Sendable {
    let trustedHost: String

    init(trustedHost: String) {
        self.trustedHost = trustedHost
    }

    func urlSession(
        _ session: URLSession,
        didReceive challenge: URLAuthenticationChallenge
    ) async -> (URLSession.AuthChallengeDisposition, URLCredential?) {
        let space = challenge.protectionSpace
        guard space.authenticationMethod == NSURLAuthenticationMethodServerTrust,
              space.host.caseInsensitiveCompare(trustedHost) == .orderedSame,
              let trust = space.serverTrust
        else {
            return (.performDefaultHandling, nil)
        }

        // TODO: Pin the bridge certificate. Either store the leaf certificate's
        // SHA-256 on first successful pairing and compare it here on every
        // connection, or bundle the Hue Bridge root CA, evaluate `trust`
        // against it with SecTrustSetAnchorCertificates, and check that the
        // certificate's Common Name equals the bridge ID.
        return (.useCredential, URLCredential(trust: trust))
    }
}
#endif
