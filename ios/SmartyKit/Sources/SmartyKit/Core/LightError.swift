import Foundation

/// Errors any provider can raise, with user-facing text.
public enum LightError: Error, Equatable, Sendable {
    /// The bridge didn't answer: wrong network, powered off, or Local Network
    /// permission denied.
    case bridgeUnreachable
    /// The bridge rejected the application key (HTTP 401/403).
    case unauthorized
    /// Pairing was attempted before the link button was pressed.
    case linkButtonNotPressed
    /// No bridge has been paired yet, or its key is missing from the Keychain.
    case notPaired
    /// The bulb is switched off at the wall or out of Zigbee range.
    case lightUnreachable(lightName: String)
    /// Discovery ran but found nothing.
    case noBridgesFound
    /// discovery.meethue.com couldn't be reached.
    case discoveryUnavailable
    /// discovery.meethue.com is rate-limited (HTTP 429).
    case discoveryRateLimited
    /// The manually entered address isn't a valid IPv4 address or hostname.
    case invalidAddress(String)
    /// Something answered at that address, but it isn't a Hue Bridge.
    case notAHueBridge
    /// The bridge returned an error description.
    case bridgeError(String)
    /// The response couldn't be understood.
    case invalidResponse(String)
    /// The provider doesn't support this operation (yet).
    case unsupported(String)
    /// Reading or writing the Keychain failed.
    case secureStorage(String)
}

extension LightError: LocalizedError {
    public var errorDescription: String? {
        switch self {
        case .bridgeUnreachable:
            return "Can't reach the bridge."
        case .unauthorized:
            return "The bridge no longer accepts this app."
        case .linkButtonNotPressed:
            return "The link button hasn't been pressed."
        case .notPaired:
            return "No bridge is paired yet."
        case .lightUnreachable(let name):
            return "\(name) isn't responding."
        case .noBridgesFound:
            return "No Hue Bridge found."
        case .discoveryUnavailable:
            return "Automatic bridge search is unavailable."
        case .discoveryRateLimited:
            return "Too many bridge searches."
        case .invalidAddress:
            return "That isn't a valid IP address."
        case .notAHueBridge:
            return "That address isn't a Hue Bridge."
        case .bridgeError(let message):
            return "The bridge reported an error: \(message)"
        case .invalidResponse:
            return "The bridge sent a response Smarty doesn't understand."
        case .unsupported(let what):
            return "\(what) isn't supported."
        case .secureStorage:
            return "Smarty couldn't access the Keychain."
        }
    }

    public var recoverySuggestion: String? {
        switch self {
        case .bridgeUnreachable:
            return "Check that your iPhone is on the same Wi-Fi as the bridge, the bridge is powered on, and Local Network access is allowed in Settings → Privacy & Security → Local Network."
        case .unauthorized:
            return "Pair with the bridge again. The app may have been removed in the Hue app."
        case .linkButtonNotPressed:
            return "Press the round button on top of the bridge, then tap Pair within 30 seconds."
        case .notPaired:
            return "Find your bridge and pair with it."
        case .lightUnreachable:
            return "Make sure the light switch on the wall is on and the bulb is within range, then try again."
        case .noBridgesFound, .discoveryUnavailable:
            return "Enter the bridge's IP address manually. You can find it in the Hue app under Settings → Bridges."
        case .discoveryRateLimited:
            return "Wait 15 minutes, or enter the bridge's IP address manually."
        case .invalidAddress:
            return "Enter an address like 192.168.1.20."
        case .notAHueBridge:
            return "Double-check the IP address in the Hue app under Settings → Bridges."
        case .bridgeError, .invalidResponse:
            return "Try again. If it keeps happening, restart the bridge."
        case .unsupported:
            return nil
        case .secureStorage:
            return "Try again. If it keeps happening, restart your iPhone."
        }
    }

    /// Whether a plain "Retry" makes sense for this error.
    public var isRetryable: Bool {
        switch self {
        case .bridgeUnreachable, .linkButtonNotPressed, .lightUnreachable, .noBridgesFound,
             .discoveryUnavailable, .bridgeError, .invalidResponse, .secureStorage:
            return true
        case .unauthorized, .notPaired, .discoveryRateLimited, .invalidAddress, .notAHueBridge, .unsupported:
            return false
        }
    }

    /// Whether the user has to pair again to recover.
    public var requiresPairing: Bool {
        self == .unauthorized || self == .notPaired
    }
}
