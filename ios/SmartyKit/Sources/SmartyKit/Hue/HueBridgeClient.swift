import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Thin async/await client for one Hue Bridge.
///
/// - CLIP v2 requests carry the `hue-application-key` header.
/// - Transport errors become `LightError.bridgeUnreachable`.
/// - HTTP 401/403 become `LightError.unauthorized`.
public struct HueBridgeClient: Sendable {
    public static let applicationKeyHeader = "hue-application-key"

    public let host: String
    private let applicationKey: String?
    private let transport: HTTPTransport

    public init(host: String, applicationKey: String?, transport: HTTPTransport) throws {
        guard let normalized = HostValidator.normalize(host) else {
            throw LightError.invalidAddress(host)
        }
        self.host = normalized
        self.applicationKey = applicationKey
        self.transport = transport
    }

    // MARK: CLIP v2

    /// GET /clip/v2/resource/{type}
    func resources<Resource: Decodable & Sendable>(_ type: HueResourceType) async throws -> [Resource] {
        let request = try makeRequest(method: "GET", path: "/clip/v2/resource/\(type.rawValue)", authenticated: true)
        let data = try await perform(request)
        let envelope: HueEnvelope<Resource>
        do {
            envelope = try Self.decoder().decode(HueEnvelope<Resource>.self, from: data)
        } catch {
            throw LightError.invalidResponse("Couldn't decode \(type.rawValue): \(error)")
        }
        if envelope.data.isEmpty, let first = envelope.errors.first {
            throw LightError.bridgeError(first.description)
        }
        return envelope.data
    }

    /// PUT /clip/v2/resource/{type}/{id}
    func update<Body: Encodable>(_ type: HueResourceType, id: String, body: Body) async throws {
        guard Self.isSafeResourceID(id) else {
            throw LightError.invalidResponse("Invalid resource ID")
        }
        var request = try makeRequest(method: "PUT", path: "/clip/v2/resource/\(type.rawValue)/\(id)", authenticated: true)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)

        let data = try await perform(request)
        // The bridge can answer 200/207 and still list errors.
        if let envelope = try? Self.decoder().decode(HueEnvelope<HueResourceIdentifier>.self, from: data),
           let first = envelope.errors.first {
            throw LightError.bridgeError(first.description)
        }
    }

    // MARK: Pairing and identification (v1 endpoints, still the official way)

    /// POST /api — creates an application key. The link button must have been
    /// pressed within the last 30 seconds.
    func createApplicationKey(deviceType: String) async throws -> String {
        var request = try makeRequest(method: "POST", path: "/api", authenticated: false)
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(HuePairingRequest(devicetype: deviceType))

        let data = try await perform(request)
        let results: [HuePairingResultDTO]
        do {
            results = try Self.decoder().decode([HuePairingResultDTO].self, from: data)
        } catch {
            throw LightError.invalidResponse("Unexpected pairing response")
        }

        if let key = results.lazy.compactMap({ $0.success?.username }).first, !key.isEmpty {
            return key
        }
        if let failure = results.lazy.compactMap(\.error).first {
            if failure.type == 101 { throw LightError.linkButtonNotPressed }
            throw LightError.bridgeError(failure.description)
        }
        throw LightError.invalidResponse("Unexpected pairing response")
    }

    /// GET /api/0/config — public bridge info, used to confirm a manually
    /// entered address is really a Hue Bridge and to read its ID.
    func bridgeConfig() async throws -> HueBridgeConfigDTO {
        let request = try makeRequest(method: "GET", path: "/api/0/config", authenticated: false)
        let data = try await perform(request)
        guard let config = try? Self.decoder().decode(HueBridgeConfigDTO.self, from: data),
              let bridgeID = config.bridgeid, !bridgeID.isEmpty
        else {
            throw LightError.notAHueBridge
        }
        return config
    }

    // MARK: Plumbing

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }

    static func isSafeResourceID(_ id: String) -> Bool {
        !id.isEmpty && id.count <= 64 && id.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "-") }
    }

    private func makeRequest(method: String, path: String, authenticated: Bool) throws -> URLRequest {
        var components = URLComponents()
        components.scheme = "https"
        components.host = host
        components.path = path
        guard let url = components.url else {
            throw LightError.invalidAddress(host)
        }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 8)
        request.httpMethod = method
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if authenticated {
            guard let applicationKey, !applicationKey.isEmpty else {
                throw LightError.notPaired
            }
            request.setValue(applicationKey, forHTTPHeaderField: Self.applicationKeyHeader)
        }
        return request
    }

    private func perform(_ request: URLRequest) async throws -> Data {
        let result: (Data, HTTPURLResponse)
        do {
            result = try await transport.send(request)
        } catch let error as LightError {
            throw error
        } catch is CancellationError {
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch {
            throw LightError.bridgeUnreachable
        }

        let (data, response) = result
        switch response.statusCode {
        case 200..<300:
            return data
        case 401, 403:
            throw LightError.unauthorized
        case 429, 503:
            throw LightError.bridgeError("The bridge is busy. Try again in a moment.")
        default:
            let description = (try? Self.decoder().decode(HueEnvelope<HueResourceIdentifier>.self, from: data))?
                .errors.first?.description
            throw LightError.bridgeError(description ?? "HTTP \(response.statusCode)")
        }
    }
}

/// Finds bridges through the official discovery endpoint.
public struct HueDiscoveryService: Sendable {
    public static let endpoint = URL(string: "https://discovery.meethue.com/")!

    private let transport: HTTPTransport

    public init(transport: HTTPTransport = URLSessionTransport()) {
        self.transport = transport
    }

    func discover() async throws -> [HueDiscoveredBridgeDTO] {
        var request = URLRequest(url: Self.endpoint, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 10)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let result: (Data, HTTPURLResponse)
        do {
            result = try await transport.send(request)
        } catch is CancellationError {
            throw CancellationError()
        } catch {
            throw LightError.discoveryUnavailable
        }

        let (data, response) = result
        switch response.statusCode {
        case 200..<300: break
        case 429: throw LightError.discoveryRateLimited
        default: throw LightError.discoveryUnavailable
        }

        guard let bridges = try? JSONDecoder().decode([HueDiscoveredBridgeDTO].self, from: data) else {
            throw LightError.discoveryUnavailable
        }
        // Drop anything that isn't a plain local address.
        return bridges.filter { HostValidator.normalize($0.internalipaddress) != nil }
    }
}
