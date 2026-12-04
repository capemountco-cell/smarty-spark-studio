import Foundation

// Wire formats for the Hue APIs. These mirror the bridge's JSON and are
// mapped to the brand-neutral `Light`, `Room` and `LightScene` types by
// `HueProvider`. Keys are decoded with `.convertFromSnakeCase`.

/// What CLIP v2 resource endpoints are used.
public enum HueResourceType: String, Sendable {
    case light
    case room
    case scene
    case device
    case zigbeeConnectivity = "zigbee_connectivity"
}

/// `{ "rid": "...", "rtype": "device" }`
struct HueResourceIdentifier: Codable, Hashable, Sendable {
    let rid: String
    let rtype: String
}

/// Every CLIP v2 response: `{ "errors": [...], "data": [...] }`.
struct HueEnvelope<Resource: Decodable>: Decodable {
    let errors: [HueAPIError]
    let data: [Resource]

    private enum CodingKeys: String, CodingKey {
        case errors, data
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        errors = try container.decodeIfPresent([HueAPIError].self, forKey: .errors) ?? []
        data = try container.decodeIfPresent([Resource].self, forKey: .data) ?? []
    }
}

struct HueAPIError: Codable, Hashable, Sendable {
    let description: String
}

struct HueXY: Codable, Hashable, Sendable {
    let x: Double
    let y: Double
}

/// GET /clip/v2/resource/light
struct HueLightDTO: Codable, Hashable, Sendable {
    struct Metadata: Codable, Hashable, Sendable {
        let name: String
        let archetype: String?
    }

    struct OnState: Codable, Hashable, Sendable {
        let on: Bool
    }

    struct Dimming: Codable, Hashable, Sendable {
        let brightness: Double
        let minDimLevel: Double?
    }

    struct Gamut: Codable, Hashable, Sendable {
        let red: HueXY
        let green: HueXY
        let blue: HueXY
    }

    struct ColorInfo: Codable, Hashable, Sendable {
        let xy: HueXY
        let gamut: Gamut?
        let gamutType: String?
    }

    struct ColorTemperature: Codable, Hashable, Sendable {
        let mirek: Int?
        let mirekValid: Bool?
    }

    let id: String
    /// The device that owns this light service (rtype "device").
    let owner: HueResourceIdentifier
    let metadata: Metadata
    let on: OnState
    let dimming: Dimming?
    let color: ColorInfo?
    let colorTemperature: ColorTemperature?
}

/// GET /clip/v2/resource/room
struct HueRoomDTO: Codable, Hashable, Sendable {
    struct Metadata: Codable, Hashable, Sendable {
        let name: String
        let archetype: String?
    }

    let id: String
    let metadata: Metadata
    /// Rooms group *devices* (rtype "device"), not light services.
    let children: [HueResourceIdentifier]
    let services: [HueResourceIdentifier]?
}

/// GET /clip/v2/resource/scene
struct HueSceneDTO: Codable, Hashable, Sendable {
    struct Metadata: Codable, Hashable, Sendable {
        let name: String
    }

    struct Status: Codable, Hashable, Sendable {
        /// "inactive", "static" or "dynamic_palette".
        let active: String
    }

    let id: String
    let metadata: Metadata
    /// The room or zone the scene belongs to.
    let group: HueResourceIdentifier
    let status: Status?
}

/// GET /clip/v2/resource/zigbee_connectivity
struct HueZigbeeConnectivityDTO: Codable, Hashable, Sendable {
    let id: String
    /// The device this connectivity service belongs to.
    let owner: HueResourceIdentifier
    /// "connected", "disconnected", "connectivity_issue" or
    /// "unidirectional_incoming".
    let status: String

    var reachability: Reachability {
        switch status {
        case "connected": return .reachable
        case "disconnected", "connectivity_issue", "unidirectional_incoming": return .unreachable
        default: return .unknown
        }
    }
}

/// GET https://discovery.meethue.com/
struct HueDiscoveredBridgeDTO: Codable, Hashable, Sendable {
    let id: String
    let internalipaddress: String
    let port: Int?
}

/// GET /api/0/config (public, no key needed)
struct HueBridgeConfigDTO: Codable, Hashable, Sendable {
    let name: String?
    let bridgeid: String?
    let modelid: String?
    let swversion: String?
}

/// POST /api response element: `{"success":{"username":"..."}}` or
/// `{"error":{"type":101,...}}`.
struct HuePairingResultDTO: Codable, Hashable, Sendable {
    struct Success: Codable, Hashable, Sendable {
        let username: String
        let clientkey: String?
    }

    struct Failure: Codable, Hashable, Sendable {
        let type: Int
        let address: String?
        let description: String
    }

    let success: Success?
    let error: Failure?
}

// MARK: - Request bodies

struct HuePairingRequest: Encodable {
    let devicetype: String
}

struct HueLightUpdate: Encodable, Equatable {
    struct OnState: Encodable, Equatable { let on: Bool }
    struct Dimming: Encodable, Equatable { let brightness: Double }
    struct ColorUpdate: Encodable, Equatable { let xy: XY }
    struct XY: Encodable, Equatable { let x: Double; let y: Double }

    var on: OnState? = nil
    var dimming: Dimming? = nil
    var color: ColorUpdate? = nil
}

struct HueSceneRecall: Encodable, Equatable {
    struct Recall: Encodable, Equatable { let action: String }
    let recall: Recall

    static let activate = HueSceneRecall(recall: Recall(action: "active"))
}

// MARK: - Mapping

extension HueLightDTO {
    func toLight(reachability: Reachability, providerID: String) -> Light {
        var capabilities: LightCapabilities = [.power]
        if dimming != nil { capabilities.insert(.dimming) }
        if color != nil { capabilities.insert(.color) }
        if colorTemperature != nil { capabilities.insert(.colorTemperature) }

        return Light(
            id: id,
            name: metadata.name,
            isOn: on.on,
            brightness: dimming?.brightness,
            color: color.map { LightColor(x: $0.xy.x, y: $0.xy.y) },
            gamut: color.flatMap(\.resolvedGamut),
            capabilities: capabilities,
            reachability: reachability,
            providerID: providerID
        )
    }
}

extension HueLightDTO.ColorInfo {
    var resolvedGamut: ColorGamut? {
        if let gamut {
            return ColorGamut(
                red: LightColor(x: gamut.red.x, y: gamut.red.y),
                green: LightColor(x: gamut.green.x, y: gamut.green.y),
                blue: LightColor(x: gamut.blue.x, y: gamut.blue.y)
            )
        }
        switch gamutType {
        case "A": return .gamutA
        case "B": return .gamutB
        case "C": return .gamutC
        default: return nil
        }
    }
}
