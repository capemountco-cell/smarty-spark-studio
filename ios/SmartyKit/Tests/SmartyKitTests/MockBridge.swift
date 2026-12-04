import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif
@testable import SmartyKit

/// A fake Hue Bridge. Responses are stubbed per "METHOD /path"; every request
/// is recorded so tests can check headers and bodies.
final class MockBridge: HTTPTransport, @unchecked Sendable {
    private struct Stub {
        let status: Int
        let body: Data
    }

    private let lock = NSLock()
    private var stubs: [String: Stub] = [:]
    private var failures: [String: Error] = [:]
    private var recorded: [URLRequest] = []

    var requests: [URLRequest] {
        lock.lock(); defer { lock.unlock() }
        return recorded
    }

    func stub(_ method: String, _ path: String, status: Int = 200, json: String) {
        lock.lock(); defer { lock.unlock() }
        stubs["\(method) \(path)"] = Stub(status: status, body: Data(json.utf8))
    }

    func fail(_ method: String, _ path: String, with error: Error) {
        lock.lock(); defer { lock.unlock() }
        failures["\(method) \(path)"] = error
    }

    /// Stubs the standard CLIP v2 GET endpoints with the fixtures.
    func stubStandardResources() {
        stub("GET", "/clip/v2/resource/light", json: Fixtures.lights)
        stub("GET", "/clip/v2/resource/room", json: Fixtures.rooms)
        stub("GET", "/clip/v2/resource/scene", json: Fixtures.scenes)
        stub("GET", "/clip/v2/resource/zigbee_connectivity", json: Fixtures.zigbeeConnectivity)
    }

    func recordedRequests(_ method: String, _ path: String) -> [URLRequest] {
        requests.filter { $0.httpMethod == method && $0.url?.path == path }
    }

    func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let key = "\(request.httpMethod ?? "GET") \(request.url?.path ?? "")"
        let (failure, stub): (Error?, Stub?) = lock.withLock {
            recorded.append(request)
            return (failures[key], stubs[key])
        }

        if let failure { throw failure }
        let url = request.url ?? URL(string: "https://invalid.example")!
        guard let stub else {
            let body = Data(#"{"errors":[{"description":"resource not found"}],"data":[]}"#.utf8)
            return (body, HTTPURLResponse(url: url, statusCode: 404, httpVersion: "HTTP/1.1", headerFields: nil)!)
        }
        let response = HTTPURLResponse(
            url: url,
            statusCode: stub.status,
            httpVersion: "HTTP/1.1",
            headerFields: ["Content-Type": "application/json"]
        )!
        return (stub.body, response)
    }
}

extension URLRequest {
    /// The JSON body as a dictionary, for assertions.
    var jsonBody: [String: Any]? {
        guard let httpBody else { return nil }
        return (try? JSONSerialization.jsonObject(with: httpBody)) as? [String: Any]
    }
}
