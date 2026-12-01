import Foundation

/// Sample bridge responses. All IDs are made up and the bridge address is the
/// documentation-only 192.0.2.10. No real keys or addresses.
enum Fixtures {
    static let bridgeHost = "192.0.2.10"
    static let bridgeID = "001788fffe000000"
    static let applicationKey = "TEST-APPLICATION-KEY-PLACEHOLDER"

    static let sofaLampID = "3f0b6b1e-0000-4000-8000-000000000001"
    static let hallwayID = "3f0b6b1e-0000-4000-8000-000000000002"
    static let deskStripID = "3f0b6b1e-0000-4000-8000-000000000003"

    static let sofaDeviceID = "d0000000-0000-4000-8000-000000000001"
    static let hallwayDeviceID = "d0000000-0000-4000-8000-000000000002"
    static let deskDeviceID = "d0000000-0000-4000-8000-000000000003"

    static let livingRoomID = "a0000000-0000-4000-8000-000000000001"
    static let hallRoomID = "a0000000-0000-4000-8000-000000000002"

    static let relaxSceneID = "c0000000-0000-4000-8000-000000000001"
    static let brightSceneID = "c0000000-0000-4000-8000-000000000002"

    static let lights = #"""
    {
      "errors": [],
      "data": [
        {
          "id": "3f0b6b1e-0000-4000-8000-000000000001",
          "id_v1": "/lights/1",
          "owner": { "rid": "d0000000-0000-4000-8000-000000000001", "rtype": "device" },
          "metadata": { "name": "Sofa lamp", "archetype": "sultan_bulb" },
          "on": { "on": true },
          "dimming": { "brightness": 75.5, "min_dim_level": 0.2 },
          "color_temperature": { "mirek": null, "mirek_valid": false,
                                 "mirek_schema": { "mirek_minimum": 153, "mirek_maximum": 500 } },
          "color": {
            "xy": { "x": 0.4573, "y": 0.41 },
            "gamut": {
              "red": { "x": 0.6915, "y": 0.3083 },
              "green": { "x": 0.17, "y": 0.7 },
              "blue": { "x": 0.1532, "y": 0.0475 }
            },
            "gamut_type": "C"
          },
          "mode": "normal",
          "type": "light"
        },
        {
          "id": "3f0b6b1e-0000-4000-8000-000000000002",
          "owner": { "rid": "d0000000-0000-4000-8000-000000000002", "rtype": "device" },
          "metadata": { "name": "Hallway", "archetype": "classic_bulb" },
          "on": { "on": false },
          "dimming": { "brightness": 40.0 },
          "mode": "normal",
          "type": "light"
        },
        {
          "id": "3f0b6b1e-0000-4000-8000-000000000003",
          "owner": { "rid": "d0000000-0000-4000-8000-000000000003", "rtype": "device" },
          "metadata": { "name": "Desk strip", "archetype": "hue_lightstrip" },
          "on": { "on": true },
          "dimming": { "brightness": 100.0 },
          "color": { "xy": { "x": 0.2, "y": 0.3 }, "gamut_type": "B" },
          "mode": "normal",
          "type": "light"
        }
      ]
    }
    """#

    static let rooms = #"""
    {
      "errors": [],
      "data": [
        {
          "id": "a0000000-0000-4000-8000-000000000001",
          "metadata": { "name": "Living room", "archetype": "living_room" },
          "children": [
            { "rid": "d0000000-0000-4000-8000-000000000001", "rtype": "device" },
            { "rid": "d0000000-0000-4000-8000-000000000003", "rtype": "device" }
          ],
          "services": [ { "rid": "b0000000-0000-4000-8000-000000000001", "rtype": "grouped_light" } ],
          "type": "room"
        },
        {
          "id": "a0000000-0000-4000-8000-000000000002",
          "metadata": { "name": "Hall", "archetype": "hallway" },
          "children": [
            { "rid": "d0000000-0000-4000-8000-000000000002", "rtype": "device" }
          ],
          "services": [],
          "type": "room"
        }
      ]
    }
    """#

    static let scenes = #"""
    {
      "errors": [],
      "data": [
        {
          "id": "c0000000-0000-4000-8000-000000000001",
          "metadata": { "name": "Relax" },
          "group": { "rid": "a0000000-0000-4000-8000-000000000001", "rtype": "room" },
          "actions": [],
          "speed": 0.6,
          "auto_dynamic": false,
          "status": { "active": "static" },
          "type": "scene"
        },
        {
          "id": "c0000000-0000-4000-8000-000000000002",
          "metadata": { "name": "Bright" },
          "group": { "rid": "a0000000-0000-4000-8000-000000000001", "rtype": "room" },
          "actions": [],
          "status": { "active": "inactive" },
          "type": "scene"
        }
      ]
    }
    """#

    static let zigbeeConnectivity = #"""
    {
      "errors": [],
      "data": [
        { "id": "e0000000-0000-4000-8000-000000000001",
          "owner": { "rid": "d0000000-0000-4000-8000-000000000001", "rtype": "device" },
          "status": "connected", "mac_address": "00:00:00:00:00:00:00:01", "type": "zigbee_connectivity" },
        { "id": "e0000000-0000-4000-8000-000000000002",
          "owner": { "rid": "d0000000-0000-4000-8000-000000000002", "rtype": "device" },
          "status": "connectivity_issue", "type": "zigbee_connectivity" },
        { "id": "e0000000-0000-4000-8000-000000000003",
          "owner": { "rid": "d0000000-0000-4000-8000-000000000003", "rtype": "device" },
          "status": "connected", "type": "zigbee_connectivity" }
      ]
    }
    """#

    static let discovery = #"""
    [ { "id": "001788fffe000000", "internalipaddress": "192.0.2.10", "port": 443 } ]
    """#

    static let bridgeConfig = #"""
    { "name": "Hue Bridge", "datastoreversion": "160", "swversion": "1965111030",
      "apiversion": "1.65.0", "mac": "00:00:00:00:00:00", "bridgeid": "001788FFFE000000",
      "factorynew": false, "replacesbridgeid": null, "modelid": "BSB002" }
    """#

    static let pairingSuccess = #"""
    [ { "success": { "username": "TEST-APPLICATION-KEY-PLACEHOLDER" } } ]
    """#

    static let pairingLinkButtonNotPressed = #"""
    [ { "error": { "type": 101, "address": "", "description": "link button not pressed" } } ]
    """#

    static let putSuccess = #"""
    { "errors": [], "data": [ { "rid": "3f0b6b1e-0000-4000-8000-000000000001", "rtype": "light" } ] }
    """#

    static let unauthorized = #"""
    { "errors": [ { "description": "unauthorized user" } ], "data": [] }
    """#
}
