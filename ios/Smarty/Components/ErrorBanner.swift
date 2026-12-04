import SwiftUI
import SmartyKit

/// Banner with the error, what to do about it, and Retry / Pair again.
struct ErrorBanner: View {
    let error: LightError
    var onRetry: (() -> Void)? = nil
    var onPairAgain: (() -> Void)? = nil
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(Theme.coral)
                .frame(width: 36, height: 36)
                .background(Theme.coral.opacity(0.14), in: Circle())
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(error.errorDescription ?? "Something went wrong.")
                    .font(.smarty(15, .medium))
                    .foregroundStyle(Theme.textPrimary)
                if let suggestion = error.recoverySuggestion {
                    Text(suggestion)
                        .font(.smarty(13))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let action = actionTitle {
                    Button(action: performAction) {
                        Text(action)
                            .font(.smarty(14, .semibold))
                            .foregroundStyle(Theme.background)
                            .padding(.horizontal, 16)
                            .frame(minHeight: 36)
                            .background(Theme.textPrimary, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 6)
                }
            }
            Spacer(minLength: 0)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 32, height: 32)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Dismiss")
            }
        }
        .padding(14)
        .glass(radius: 20, border: Theme.coral.opacity(0.35))
    }

    private var icon: String {
        switch error {
        case .bridgeUnreachable, .discoveryUnavailable: return "wifi.slash"
        case .unauthorized, .notPaired: return "lock"
        default: return "exclamationmark"
        }
    }

    private var actionTitle: String? {
        if error.requiresPairing, onPairAgain != nil { return "Pair again" }
        if error.isRetryable, onRetry != nil { return "Retry" }
        return nil
    }

    private func performAction() {
        if error.requiresPairing, let onPairAgain { onPairAgain() } else { onRetry?() }
    }
}
