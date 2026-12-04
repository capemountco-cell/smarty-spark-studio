import Foundation
import Observation

/// Drives the Find-your-bridge and Pair screens.
@MainActor
@Observable
public final class SetupViewModel {
    public private(set) var hubs: [DiscoveredHub] = []
    public private(set) var isSearching = false
    public private(set) var hasSearched = false
    /// Error from searching or from the manual address. Shown on the
    /// discovery screen.
    public private(set) var discoveryError: LightError?

    public var manualAddress = ""
    public private(set) var isConnecting = false

    /// The bridge being paired. Setting it opens the Pair screen.
    public var selectedHub: DiscoveredHub? {
        didSet { if oldValue != selectedHub { pairingError = nil } }
    }
    public private(set) var isPairing = false
    public private(set) var pairingError: LightError?

    private let provider: any LightProvider

    public init(provider: any LightProvider) {
        self.provider = provider
    }

    public var canConnectManually: Bool {
        !manualAddress.trimmingCharacters(in: .whitespaces).isEmpty && !isConnecting
    }

    public func discover() async {
        guard !isSearching else { return }
        isSearching = true
        discoveryError = nil
        defer {
            isSearching = false
            hasSearched = true
        }
        do {
            hubs = try await provider.discover()
        } catch {
            hubs = []
            discoveryError = presentable(error)
        }
    }

    public func connectManually() async {
        guard canConnectManually else { return }
        isConnecting = true
        discoveryError = nil
        defer { isConnecting = false }
        do {
            let hub = try await provider.hub(atManualAddress: manualAddress)
            if !hubs.contains(hub) { hubs.append(hub) }
            selectedHub = hub
        } catch {
            discoveryError = presentable(error)
        }
    }

    /// Returns `true` once the bridge accepted the app.
    @discardableResult
    public func pair() async -> Bool {
        guard let hub = selectedHub, !isPairing else { return false }
        isPairing = true
        pairingError = nil
        defer { isPairing = false }
        do {
            try await provider.pair(with: hub)
            return true
        } catch {
            pairingError = presentable(error)
            return false
        }
    }
}
