import Foundation

/// Stores secrets such as Hue application keys. The app uses the Keychain;
/// tests and previews use `InMemorySecretStore`.
public protocol SecretStore: Sendable {
    func read(account: String) throws -> String?
    func write(_ secret: String, account: String) throws
    func delete(account: String) throws
}

/// Keeps secrets in memory only. For tests and SwiftUI previews.
public final class InMemorySecretStore: SecretStore, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: String]

    public init(_ initial: [String: String] = [:]) {
        storage = initial
    }

    public func read(account: String) throws -> String? {
        lock.lock(); defer { lock.unlock() }
        return storage[account]
    }

    public func write(_ secret: String, account: String) throws {
        lock.lock(); defer { lock.unlock() }
        storage[account] = secret
    }

    public func delete(account: String) throws {
        lock.lock(); defer { lock.unlock() }
        storage[account] = nil
    }
}

#if canImport(Security)
import Security

/// Stores secrets as generic passwords in the iOS Keychain. Items are only
/// readable after the first unlock and never leave this device (they are
/// excluded from iCloud Keychain and backups restored to other devices).
public struct KeychainSecretStore: SecretStore {
    public let service: String

    public init(service: String = "smarty.hue.application-key") {
        self.service = service
    }

    public func read(account: String) throws -> String? {
        var query = baseQuery(account: account)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        switch status {
        case errSecSuccess:
            guard let data = item as? Data, let secret = String(data: data, encoding: .utf8) else {
                throw LightError.secureStorage("Stored item is unreadable")
            }
            return secret
        case errSecItemNotFound:
            return nil
        default:
            throw LightError.secureStorage("Keychain read failed (\(status))")
        }
    }

    public func write(_ secret: String, account: String) throws {
        let attributes: [String: Any] = [
            kSecValueData as String: Data(secret.utf8),
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        let updateStatus = SecItemUpdate(baseQuery(account: account) as CFDictionary, attributes as CFDictionary)
        switch updateStatus {
        case errSecSuccess:
            return
        case errSecItemNotFound:
            var addQuery = baseQuery(account: account)
            addQuery.merge(attributes) { _, new in new }
            let addStatus = SecItemAdd(addQuery as CFDictionary, nil)
            guard addStatus == errSecSuccess else {
                throw LightError.secureStorage("Keychain add failed (\(addStatus))")
            }
        default:
            throw LightError.secureStorage("Keychain update failed (\(updateStatus))")
        }
    }

    public func delete(account: String) throws {
        let status = SecItemDelete(baseQuery(account: account) as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw LightError.secureStorage("Keychain delete failed (\(status))")
        }
    }

    private func baseQuery(account: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }
}
#endif
