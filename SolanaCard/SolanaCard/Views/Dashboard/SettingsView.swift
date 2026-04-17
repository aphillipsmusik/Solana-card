import SwiftUI

// MARK: - SettingsView

struct SettingsView: View {
    @ObservedObject var vm: DashboardViewModel

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Header
                Text("Settings")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                // Wallet info
                walletSection

                // Card info
                cardSection

                // Security
                securitySection

                // Legal
                legalSection

                // Disconnect
                disconnectButton

                Spacer(minLength: 90)
            }
        }
    }

    // MARK: - Wallet Section

    private var walletSection: some View {
        SettingGroup(title: "Wallet") {
            if let wallet = vm.wallet {
                SettingRow(icon: "wallet.pass.fill", label: "Address") {
                    Text(wallet.truncatedAddress)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.secondaryText)
                }
                SettingRow(icon: "link", label: "Connection") {
                    Text(wallet.connectionType.rawValue)
                        .font(.system(size: 13))
                        .foregroundColor(.secondaryText)
                }
                SettingRow(icon: "bitcoinsign.circle.fill", label: "Network") {
                    Text("Solana Mainnet")
                        .font(.system(size: 13))
                        .foregroundColor(.accentGreen)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Card Section

    private var cardSection: some View {
        SettingGroup(title: "Card") {
            if let card = vm.creditCard {
                SettingRow(icon: "creditcard.fill", label: "Card Status") {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(card.status == .active ? Color.accentGreen : Color.warningOrange)
                            .frame(width: 6, height: 6)
                        Text(card.status.rawValue)
                            .font(.system(size: 13))
                            .foregroundColor(.secondaryText)
                    }
                }
                SettingRow(icon: "lock.fill", label: "Freeze Card") {
                    Toggle("", isOn: .constant(card.status == .frozen))
                        .tint(Color.accentRed)
                }
                SettingRow(icon: "bell.badge.fill", label: "Spend Alerts") {
                    Toggle("", isOn: .constant(true))
                        .tint(Color.accentPurple)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Security Section

    private var securitySection: some View {
        SettingGroup(title: "Security") {
            SettingRow(icon: "faceid", label: "Face ID / Biometrics") {
                Toggle("", isOn: .constant(true))
                    .tint(Color.accentPurple)
            }
            SettingRow(icon: "lock.shield.fill", label: "Auto-Lock") {
                Text("1 minute")
                    .font(.system(size: 13))
                    .foregroundColor(.secondaryText)
            }
            SettingRow(icon: "exclamationmark.triangle.fill", label: "Liquidation Alerts") {
                Toggle("", isOn: .constant(true))
                    .tint(Color.warningOrange)
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Legal Section

    private var legalSection: some View {
        SettingGroup(title: "Legal & Support") {
            SettingRow(icon: "doc.text.fill", label: "Terms of Service") { EmptyView() }
            SettingRow(icon: "hand.raised.fill", label: "Privacy Policy") { EmptyView() }
            SettingRow(icon: "questionmark.circle.fill", label: "Help & Support") { EmptyView() }
            SettingRow(icon: "info.circle.fill", label: "Version") {
                Text("1.0.0 (1)")
                    .font(.system(size: 13))
                    .foregroundColor(.secondaryText)
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Disconnect

    private var disconnectButton: some View {
        Button(action: {}) {
            HStack {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                Text("Disconnect Wallet")
            }
            .font(.system(size: 15, weight: .semibold))
            .foregroundColor(.accentRed)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 16)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.accentRed.opacity(0.4), lineWidth: 1.5)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 20)
    }
}

// MARK: - SettingGroup

struct SettingGroup<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title.uppercased())
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.secondaryText)
                .padding(.leading, 4)

            VStack(spacing: 0) {
                content()
            }
            .glassCard()
        }
    }
}

// MARK: - SettingRow

struct SettingRow<Trailing: View>: View {
    let icon: String
    let label: String
    @ViewBuilder let trailing: () -> Trailing

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15))
                .foregroundStyle(LinearGradient.solanaGradient)
                .frame(width: 20)

            Text(label)
                .font(.system(size: 14))
                .foregroundColor(.white)

            Spacer()

            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)

        if label != "Version" && label != "Help & Support" {
            Divider()
                .background(Color.white.opacity(0.06))
        }
    }
}
