import SwiftUI
import SmartyKit

/// Red banner with the error, what to do about it, and Retry / Pair again.
struct ErrorBanner: View {
    let error: LightError
    var onRetry: (() -> Void)? = nil
    var onPairAgain: (() -> Void)? = nil
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(Theme.errorIcon)
                .padding(.top, 1)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(error.errorDescription ?? "Something went wrong.")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.errorText)
                if let suggestion = error.recoverySuggestion {
                    Text(suggestion)
                        .font(.footnote)
                        .foregroundStyle(Theme.textPrimary.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)
                }
                if let action = actionTitle {
                    Button(action: performAction) {
                        Text(action)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Theme.textPrimary)
                            .padding(.horizontal, 14)
                            .frame(minHeight: 36)
                            .background(Theme.surfaceRaised, in: Capsule())
                    }
                    .padding(.top, 8)
                }
            }
            Spacer(minLength: 0)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel("Dismiss")
            }
        }
        .padding(14)
        .background(Theme.errorBackground, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private var icon: String {
        switch error {
        case .bridgeUnreachable, .discoveryUnavailable: return "wifi.slash"
        case .unauthorized, .notPaired: return "lock"
        default: return "exclamationmark.circle"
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
