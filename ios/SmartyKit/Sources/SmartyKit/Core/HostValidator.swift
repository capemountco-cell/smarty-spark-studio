import Foundation

/// Validates addresses typed by the user before any request is made.
public enum HostValidator {
    /// Returns a cleaned-up host (IPv4 address or local hostname), or `nil` if
    /// the input isn't usable. Schemes, ports and paths are rejected so the
    /// TLS exception can only ever apply to a bare host.
    public static func normalize(_ input: String) -> String? {
        let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 253 else { return nil }
        if isIPv4(trimmed) { return trimmed }

        let allowed = Set("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-")
        guard trimmed.allSatisfy({ allowed.contains($0) }),
              trimmed.contains(where: { $0.isLetter }),
              !trimmed.hasPrefix("."), !trimmed.hasPrefix("-"),
              !trimmed.hasSuffix("-"), !trimmed.contains("..")
        else { return nil }
        return trimmed.lowercased()
    }

    public static func isIPv4(_ string: String) -> Bool {
        let parts = string.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            guard (1...3).contains(part.count),
                  part.allSatisfy({ $0.isASCII && $0.isNumber }),
                  let value = Int(part)
            else { return false }
            return (0...255).contains(value)
        }
    }
}
