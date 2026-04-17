import SwiftUI

// MARK: - RootView
// Routes between onboarding and the main dashboard based on wallet connection state.

struct RootView: View {
    @EnvironmentObject var walletService: WalletConnectService
    @StateObject private var onboardingVM: OnboardingViewModel
    @StateObject private var dashboardVM: DashboardViewModel

    init() {
        let service = WalletConnectService()
        _onboardingVM = StateObject(wrappedValue: OnboardingViewModel(walletService: service))
        _dashboardVM  = StateObject(wrappedValue: DashboardViewModel())
    }

    var body: some View {
        Group {
            if walletService.connectionState.isConnected,
               let wallet = walletService.connectedWallet {
                DashboardView(vm: makeDashboardVM(for: wallet))
                    .transition(.opacity.combined(with: .scale(scale: 0.97)))
            } else {
                OnboardingFlow(vm: onboardingVM)
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.4), value: walletService.connectionState.isConnected)
        .onOpenURL { url in
            walletService.handleCallback(url: url)
        }
    }

    private func makeDashboardVM(for wallet: Wallet) -> DashboardViewModel {
        let vm = DashboardViewModel(wallet: wallet)
        vm.cardholderName = onboardingVM.cardholderName
        return vm
    }
}

// MARK: - OnboardingFlow

struct OnboardingFlow: View {
    @ObservedObject var vm: OnboardingViewModel

    var body: some View {
        ZStack {
            switch vm.currentStep {
            case .welcome:
                WelcomeView(vm: vm)
                    .transition(stepTransition)

            case .connectWallet:
                WalletConnectView(vm: vm)
                    .transition(stepTransition)

            case .estimateLImit:
                EstimateLimitView(vm: vm)
                    .transition(stepTransition)

            case .cardSetup:
                CardSetupView(vm: vm)
                    .transition(stepTransition)

            case .success:
                OnboardingSuccessView(vm: vm)
                    .transition(stepTransition)
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.85), value: vm.currentStep)
    }

    private var stepTransition: AnyTransition {
        .asymmetric(
            insertion: .move(edge: .trailing).combined(with: .opacity),
            removal: .move(edge: .leading).combined(with: .opacity)
        )
    }
}

// MARK: - EstimateLimitView

struct EstimateLimitView: View {
    @ObservedObject var vm: OnboardingViewModel

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()

            VStack(spacing: 32) {
                backButton

                Spacer()

                // Animated limit reveal
                VStack(spacing: 16) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 52))
                        .foregroundStyle(LinearGradient.solanaGradient)

                    Text("Your Estimated Limit")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.secondaryText)

                    Text(vm.estimatedLimit.formattedAsCompact())
                        .font(.system(size: 52, weight: .black, design: .rounded))
                        .foregroundStyle(LinearGradient.solanaGradient)
                        .contentTransition(.numericText())

                    Text("Based on your current wallet holdings.\nLock more collateral to increase your limit.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondaryText)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }

                // Breakdown chips
                HStack(spacing: 12) {
                    limitChip(icon: "lock.fill", label: "50% LTV", sublabel: "SOL")
                    limitChip(icon: "star.fill", label: "90% LTV", sublabel: "Stables")
                    limitChip(icon: "flame.fill", label: "20% LTV", sublabel: "Memes")
                }
                .padding(.horizontal, 24)

                Spacer()

                // Continue
                Button(action: vm.advance) {
                    Text("Continue")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(LinearGradient.solanaGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
            }
        }
    }

    private var backButton: some View {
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
        .padding(.top, 16)
    }

    private func limitChip(icon: String, label: String, sublabel: String) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(LinearGradient.solanaGradient)
            Text(label)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.white)
            Text(sublabel)
                .font(.system(size: 10))
                .foregroundColor(.secondaryText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .glassCard()
    }
}

// MARK: - CardSetupView

struct CardSetupView: View {
    @ObservedObject var vm: OnboardingViewModel
    @FocusState private var nameFocused: Bool

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()

            VStack(spacing: 0) {
                // Back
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
                .padding(.top, 16)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 28) {
                        // Title
                        VStack(spacing: 6) {
                            Text("Set Up Your Card")
                                .font(.system(size: 26, weight: .bold, design: .rounded))
                                .foregroundColor(.white)
                            Text("Tell us how to personalize your card.")
                                .font(.system(size: 14))
                                .foregroundColor(.secondaryText)
                        }
                        .padding(.top, 16)

                        // Preview card (generic)
                        ZStack {
                            RoundedRectangle(cornerRadius: 20)
                                .fill(LinearGradient.cardGradient)
                                .frame(width: 320, height: 190)
                                .shadow(color: .solanaGradientStart.opacity(0.4), radius: 20, y: 10)

                            VStack(alignment: .leading) {
                                HStack {
                                    Text("SolanaCard").font(.system(size: 13, weight: .bold)).foregroundColor(.white.opacity(0.9))
                                    Spacer()
                                    Text("VISA").font(.system(size: 13, weight: .black)).foregroundColor(.white)
                                }
                                Spacer()
                                Text("**** **** **** ????")
                                    .font(.system(size: 15, weight: .medium, design: .monospaced))
                                    .foregroundColor(.white)
                                Spacer()
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("CARD HOLDER").font(.system(size: 7)).foregroundColor(.white.opacity(0.5))
                                        Text(vm.cardholderName.uppercased().isEmpty ? "YOUR NAME" : vm.cardholderName.uppercased())
                                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                            .foregroundColor(.white)
                                    }
                                    Spacer()
                                }
                            }
                            .padding(20)
                        }

                        // Name field
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Name on Card")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.secondaryText)
                            TextField("Full Name", text: $vm.cardholderName)
                                .font(.system(size: 16))
                                .foregroundColor(.white)
                                .textInputAutocapitalization(.words)
                                .focused($nameFocused)
                                .padding(16)
                                .background(Color.white.opacity(0.07))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.white.opacity(0.12), lineWidth: 1)
                                )
                        }
                        .padding(.horizontal, 32)

                        // Continue
                        Button(action: { nameFocused = false; vm.advance() }) {
                            Text("Activate Card")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 18)
                                .background(
                                    vm.isCardholderNameValid
                                        ? LinearGradient.solanaGradient
                                        : LinearGradient(colors: [Color.white.opacity(0.15)], startPoint: .leading, endPoint: .trailing)
                                )
                                .clipShape(RoundedRectangle(cornerRadius: 16))
                        }
                        .buttonStyle(.plain)
                        .disabled(!vm.isCardholderNameValid)
                        .padding(.horizontal, 32)
                        .padding(.bottom, 48)
                    }
                }
            }
        }
    }
}

// MARK: - OnboardingSuccessView

struct OnboardingSuccessView: View {
    @ObservedObject var vm: OnboardingViewModel
    @EnvironmentObject var walletService: WalletConnectService
    @State private var checkmarkScale: CGFloat = 0.1
    @State private var checkmarkOpacity: Double = 0

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()

            // Confetti-like background orbs
            ForEach(0..<6, id: \.self) { i in
                Circle()
                    .fill([Color.solanaGradientStart, Color.solanaGradientEnd, Color.accentGreen][i % 3].opacity(0.08))
                    .frame(width: CGFloat([120, 80, 140, 60, 100, 90][i]))
                    .blur(radius: 30)
                    .offset(x: CGFloat([-120, 100, 60, -80, 140, -60][i]),
                            y: CGFloat([-200, -100, 100, 200, -150, 50][i]))
            }

            VStack(spacing: 32) {
                Spacer()

                // Check animation
                ZStack {
                    Circle()
                        .fill(LinearGradient.solanaGradient)
                        .frame(width: 100, height: 100)
                    Image(systemName: "checkmark")
                        .font(.system(size: 44, weight: .bold))
                        .foregroundColor(.white)
                }
                .scaleEffect(checkmarkScale)
                .opacity(checkmarkOpacity)

                VStack(spacing: 10) {
                    Text("You're All Set!")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text("Your SolanaCard is ready.\nStart spending your crypto credit.")
                        .font(.system(size: 16))
                        .foregroundColor(.secondaryText)
                        .multilineTextAlignment(.center)
                }

                // Summary
                VStack(spacing: 12) {
                    successSummaryRow("Credit Limit", vm.estimatedLimit.formattedAsCompact())
                    successSummaryRow("Card Network", "Visa")
                    successSummaryRow("Collateral Type", "SOL + SPL Tokens")
                    successSummaryRow("Min APR", "8.99%")
                }
                .padding(20)
                .glassCard()
                .padding(.horizontal, 32)

                Spacer()

                Button(action: {
                    if let wallet = vm.walletService.connectedWallet {
                        // The RootView observes walletService and will transition automatically
                        _ = wallet
                    }
                }) {
                    Text("Go to Dashboard →")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 18)
                        .background(LinearGradient.solanaGradient)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .shadow(color: .solanaGradientStart.opacity(0.4), radius: 12, y: 6)
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 32)
                .padding(.bottom, 48)
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6).delay(0.2)) {
                checkmarkScale = 1.0
                checkmarkOpacity = 1.0
            }
        }
    }

    private func successSummaryRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.system(size: 13)).foregroundColor(.secondaryText)
            Spacer()
            Text(value).font(.system(size: 13, weight: .bold)).foregroundColor(.white)
        }
    }
}
