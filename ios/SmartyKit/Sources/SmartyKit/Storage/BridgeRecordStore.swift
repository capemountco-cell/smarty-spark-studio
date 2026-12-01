import Foundation

/// The non-secret details of the paired bridge. The application key is NOT
/// part of this record; it lives in the Keychain.
public struct HueBridgeRecord: Codable, Hashable, Sendable {
    public var bridgeID: String
    public var host: String
    public var name: String

    public init(bridgeID: String, host: String, name: String) {
        self.bridgeID = bridgeID
        self.host = host
        self.name = name
    }
}

public protocol BridgeRecordStore: Sendable {
    func load() -> HueBridgeRecord?
    func save(_ record: HueBridgeRecord)
    func clear()
}

/// Persists the bridge record in UserDefaults (safe: no secrets inside).
public struct UserDefaultsBridgeRecordStore: BridgeRecordStore {
    private let key: String
    private let suiteName: String?

    public init(key: String = "smarty.hue.bridge", suiteName: String? = nil) {
        self.key = key
        self.suiteName = suiteName
    }

    private var defaults: UserDefaults {
        suiteName.flatMap { UserDefaults(suiteName: $0) } ?? .standard
    }

    public func load() -> HueBridgeRecord? {
        guard let data = defaults.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(HueBridgeRecord.self, from: data)
    }

    public func save(_ record: HueBridgeRecord) {
        guard let data = try? JSONEncoder().encode(record) else { return }
        defaults.set(data, forKey: key)
    }

    public func clear() {
        defaults.removeObject(forKey: key)
    }
}

/// In-memory record store for tests and previews.
public final class InMemoryBridgeRecordStore: BridgeRecordStore, @unchecked Sendable {
    private let lock = NSLock()
    private var record: HueBridgeRecord?

    public init(_ record: HueBridgeRecord? = nil) {
        self.record = record
    }

    public func load() -> HueBridgeRecord? {
        lock.lock(); defer { lock.unlock() }
        return record
    }

    public func save(_ record: HueBridgeRecord) {
        lock.lock(); defer { lock.unlock() }
        self.record = record
    }

    public func clear() {
        lock.lock(); defer { lock.unlock() }
        record = nil
    }
}
