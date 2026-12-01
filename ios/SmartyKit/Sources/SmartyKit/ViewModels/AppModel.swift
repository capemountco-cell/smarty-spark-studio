import Foundation
import Observation

/// Top-level app state: whether we still need to set up a bridge or can show
/// the lights.
@MainActor
@Observable
public final class AppModel {
    public enum Phase: Equatable, Sendable {
        case launching
        case setup
        case home
    }

    public private(set) var phase: Phase = .launching
    public private(set) var pairedHub: DiscoveredHub?
    public let provider: any LightProvider

    public init(provider: any LightProvider) {
        self.provider = provider
    }

    public func start() async {
        if await provider.isPaired() {
            pairedHub = await provider.pairedHub()
            phase = .home
        } else {
            phase = .setup
        }
    }

    public func didPair() async {
        pairedHub = await provider.pairedHub()
        phase = .home
    }

    /// Forgets the bridge and its Keychain key, then returns to setup.
    public func unpair() async {
        try? await provider.unpair()
        pairedHub = nil
        phase = .setup
    }
}

/// Turns any thrown error into a `LightError` to show, or `nil` for
/// cancellation (which should be silent).
func presentable(_ error: Error) -> LightError? {
    if error is CancellationError { return nil }
    if let lightError = error as? LightError { return lightError }
    return .invalidResponse(error.localizedDescription)
}
