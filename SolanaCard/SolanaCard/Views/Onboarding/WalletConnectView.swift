import SwiftUI

// MARK: - WalletConnectView

struct WalletConnectView: View {
    @ObservedObject var vm: OnboardingViewModel
    @State private var showManualEntry: Bool = false
    @FocusState private var addressFocused: Bool

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Header
                header

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 20) {
                        // Wallet options
                        walletOptions

                        // Divider
                        dividerRow

                        // Manual entry toggle
                        manualEntrySection

                        if let error = vm.errorMessage {
                            ErrorBanner(message: error)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }

                        Spacer(minLength: 40)
                    }
                    .padding(.horizontal, 24)
                    .padding(.top, 8)
                }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: showManualEntry)
        .animation(.easeInOut(duration: 0.25), value: vm.errorMessage)
    }

    // MARK: - Header

    private var header: some View {
        VStack(spacing: 8) {
            HStack {
                Button(action: vm.back) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(10)
                        .background(Color.white.opacity(0.1))
                        .clipShape(Circle())
                }
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)

            VStack(spacing: 6) {
                Text("Connect Wallet")
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                Text("We'll calculate your credit limit\nbased on your holdings.")
                    .font(.system(size: 14))
                    .foregroundColor(.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .padding(.bottom, 20)
        }
    }

    // MARK: - Wallet Options

    private var walletOptions: some View {
        VStack(spacing: 12) {
            ForEach(Wallet.ConnectionType.allCases.filter { $0 != .manual }, id: \.self) { type in
                WalletOptionButton(
                    type: type,
                    isLoading: vm.isConnecting,
                    action: { vm.connectViaDeepLink(type: type) }
                )
            }
        }
    }

    // MARK: - Divider

    private var dividerRow: some View {
        HStack(spacing: 12) {
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
            Text("or enter manually")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.secondaryText)
            Rectangle()
                .fill(Color.white.opacity(0.12))
                .frame(height: 1)
        }
    }

    // MARK: - Manual Entry

    private var manualEntrySection: some View {
        VStack(spacing: 12) {
            Button(action: { showManualEntry.toggle() }) {
                HStack {
                    Image(systemName: "keyboard")
                        .font(.system(size: 14))
                    Text("Enter Address Manually")
                        .font(.system(size: 14, weight: .medium))
                    Spacer()
                    Image(systemName: showManualEntry ? "chevron.up" : "chevron.down")
                        .font(.system(size: 12))
                }
                .foregroundColor(.white.opacity(0.7))
                .padding(14)
                .glassCard()
            }
            .buttonStyle(.plain)

            if showManualEntry {
                manualAddressForm
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
    }

    private var manualAddressForm: some View {
        VStack(spacing: 12) {
            // Address field
            VStack(alignment: .leading, spacing: 6) {
                Text("Solana Wallet Address")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondaryText)

                HStack {
                    TextField("e.g. 7EcDhSYGx...", text: $vm.manualAddress)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.white)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($addressFocused)

                    if !vm.manualAddress.isEmpty {
                        Button(action: { vm.manualAddress = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.secondaryText)
                        }
                    }
                }
                .padding(14)
                .background(Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            vm.manualAddress.isEmpty ? Color.white.opacity(0.12) :
                                vm.isManualAddressValid ? Color.accentGreen.opacity(0.5) : Color.accentRed.opacity(0.4),
                            lineWidth: 1.5
                        )
                )
            }

            // Cardholder name
            VStack(alignment: .leading, spacing: 6) {
                Text("Name on Card")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.secondaryText)

                TextField("Full Name", text: $vm.cardholderName)
                    .font(.system(size: 14))
                    .foregroundColor(.white)
                    .textInputAutocapitalization(.words)
                    .padding(14)
                    .background(Color.white.opacity(0.07))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.white.opacity(0.12), lineWidth: 1)
                    )
            }

            // Connect button
            Button(action: {
                addressFocused = false
                Task { await vm.connectManual() }
            }) {
                HStack(spacing: 8) {
                    if vm.isConnecting {
                        ProgressView()
                            .tint(.white)
                            .scaleEffect(0.8)
                    } else {
                        Image(systemName: "key.fill")
                    }
                    Text(vm.isConnecting ? "Verifying..." : "Connect Wallet")
                        .font(.system(size: 16, weight: .bold))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(
                    vm.isManualAddressValid && vm.isCardholderNameValid
                        ? LinearGradient.solanaGradient
                        : LinearGradient(colors: [Color.white.opacity(0.15)], startPoint: .leading, endPoint: .trailing)
                )
                .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
            .disabled(!vm.isManualAddressValid || !vm.isCardholderNameValid || vm.isConnecting)
        }
    }
}

// MARK: - WalletOptionButton

struct WalletOptionButton: View {
    let type: Wallet.ConnectionType
    let isLoading: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                // Wallet icon placeholder
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(iconBackground)
                        .frame(width: 44, height: 44)
                    Image(systemName: "wallet.pass.fill")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(type.rawValue)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    Text("Connect via \(type.rawValue) wallet app")
                        .font(.system(size: 12))
                        .foregroundColor(.secondaryText)
                }

                Spacer()

                Image(systemName: "arrow.right")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.secondaryText)
            }
            .padding(16)
            .glassCard()
        }
        .buttonStyle(.plain)
        .disabled(isLoading)
    }

    private var iconBackground: LinearGradient {
        switch type {
        case .phantom:
            return LinearGradient(colors: [Color(red: 0.53, green: 0.29, blue: 0.95), Color(red: 0.40, green: 0.20, blue: 0.80)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .solflare:
            return LinearGradient(colors: [Color(red: 0.95, green: 0.50, blue: 0.10), Color(red: 0.80, green: 0.35, blue: 0.05)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .backpack:
            return LinearGradient(colors: [Color(red: 0.10, green: 0.10, blue: 0.10), Color(red: 0.25, green: 0.25, blue: 0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .manual:
            return LinearGradient(colors: [.accentPurple], startPoint: .leading, endPoint: .trailing)
        }
    }
}

// MARK: - ErrorBanner

struct ErrorBanner: View {
    let message: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.accentRed)
            Text(message)
                .font(.system(size: 13))
                .foregroundColor(.white.opacity(0.9))
            Spacer()
        }
        .padding(14)
        .background(Color.accentRed.opacity(0.12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.accentRed.opacity(0.4), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    WalletConnectView(vm: OnboardingViewModel(walletService: WalletConnectService()))
}
