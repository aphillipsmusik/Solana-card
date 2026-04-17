import SwiftUI
import LocalAuthentication

// MARK: - CardDetailView

struct CardDetailView: View {
    let card: CreditCard
    @Environment(\.dismiss) private var dismiss
    @State private var showSensitive: Bool = false
    @State private var isFlipped: Bool = false
    @State private var copiedField: String? = nil
    @State private var authError: String? = nil

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Nav bar
                navBar

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 24) {
                        // Card visual
                        GradientCreditCardView(
                            card: card,
                            showSensitive: showSensitive,
                            isFlipped: isFlipped
                        )
                        .padding(.top, 16)

                        // Flip / reveal controls
                        cardControls

                        // Card details list
                        cardDetailsList

                        // Credit summary
                        creditSummary

                        // Card status
                        statusSection

                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
    }

    // MARK: - Nav Bar

    private var navBar: some View {
        HStack {
            Text("Card Details")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            Spacer()
            Button(action: { dismiss() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.secondaryText)
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    // MARK: - Card Controls

    private var cardControls: some View {
        HStack(spacing: 12) {
            // Flip card
            Button(action: { withAnimation { isFlipped.toggle() } }) {
                Label(isFlipped ? "Front" : "Back", systemImage: isFlipped ? "arrow.turn.up.left" : "arrow.turn.up.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .glassCard()
            }
            .buttonStyle(.plain)

            // Reveal sensitive
            Button(action: toggleSensitiveData) {
                Label(
                    showSensitive ? "Hide Details" : "Reveal Details",
                    systemImage: showSensitive ? "eye.slash.fill" : "faceid"
                )
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(showSensitive ? .accentRed : .white)
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .glassCard()
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Card Details List

    private var cardDetailsList: some View {
        VStack(spacing: 1) {
            Group {
                cardDetailRow(
                    label: "Card Number",
                    value: showSensitive ? card.formattedNumber : card.maskedNumber,
                    icon: "creditcard",
                    copyValue: showSensitive ? card.cardNumber : nil
                )

                Divider().background(Color.white.opacity(0.06))

                cardDetailRow(
                    label: "Expiry Date",
                    value: card.formattedExpiry,
                    icon: "calendar",
                    copyValue: card.formattedExpiry
                )

                Divider().background(Color.white.opacity(0.06))

                cardDetailRow(
                    label: "CVV",
                    value: showSensitive ? card.cvv : "•••",
                    icon: "lock.fill",
                    copyValue: showSensitive ? card.cvv : nil
                )

                Divider().background(Color.white.opacity(0.06))

                cardDetailRow(
                    label: "Network",
                    value: card.network.rawValue,
                    icon: "globe"
                )
            }
        }
        .glassCard()
        .overlay(
            Group {
                if let field = copiedField {
                    Text("Copied \(field)!")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.accentGreen)
                        .clipShape(Capsule())
                        .transition(.opacity.combined(with: .scale))
                }
            }
        )
    }

    private func cardDetailRow(label: String, value: String, icon: String, copyValue: String? = nil) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundColor(.secondaryText)
                .frame(width: 20)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondaryText)
                Text(value)
                    .font(.system(size: 15, weight: .semibold, design: value.contains("•") ? .default : .monospaced))
                    .foregroundColor(.white)
            }

            Spacer()

            if let copyVal = copyValue {
                Button(action: { copyToClipboard(copyVal, label: label) }) {
                    Image(systemName: "doc.on.doc")
                        .font(.system(size: 13))
                        .foregroundColor(.secondaryText)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    // MARK: - Credit Summary

    private var creditSummary: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Credit Summary")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            VStack(spacing: 10) {
                summaryRow("Credit Limit", card.formattedCreditLimit, color: .white)
                summaryRow("Current Balance", card.formattedCurrentBalance, color: .white)
                summaryRow("Available Credit", card.formattedAvailableCredit, color: .accentGreen)
                Divider().background(Color.white.opacity(0.1))
                summaryRow("Interest Rate (APR)", card.formattedAPR, color: .warningOrange)
                summaryRow("Collateral Locked", card.collateralLocked.formattedAsCurrency(), color: .accentPurple)
                summaryRow("Collateralization Ratio", String(format: "%.0f%%", card.collateralizationRatio), color: .white)
            }
        }
        .padding(16)
        .glassCard()
    }

    private func summaryRow(_ label: String, _ value: String, color: Color) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(color)
        }
    }

    // MARK: - Status Section

    private var statusSection: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(card.status == .active ? Color.accentGreen : Color.warningOrange)
                .frame(width: 8, height: 8)
            Text(card.status.rawValue)
                .font(.system(size: 14, weight: .semibold))
                .foregroundColor(.white)
            Spacer()
            Text("Issued \(card.createdAt.formatted(.dateTime.month(.abbreviated).day().year()))")
                .font(.system(size: 12))
                .foregroundColor(.secondaryText)
        }
        .padding(14)
        .glassCard()
    }

    // MARK: - Biometric Auth

    private func toggleSensitiveData() {
        if showSensitive {
            showSensitive = false
            return
        }

        let context = LAContext()
        var error: NSError?

        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) {
            context.evaluatePolicy(
                .deviceOwnerAuthenticationWithBiometrics,
                localizedReason: "Authenticate to reveal card details"
            ) { success, _ in
                DispatchQueue.main.async {
                    if success { self.showSensitive = true }
                }
            }
        } else {
            // Fallback: show without biometrics (simulator / no biometrics)
            showSensitive = true
        }
    }

    private func copyToClipboard(_ value: String, label: String) {
        UIPasteboard.general.string = value
        withAnimation { copiedField = label }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation { copiedField = nil }
        }
    }
}
