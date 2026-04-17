import SwiftUI

// MARK: - WelcomeView

struct WelcomeView: View {
    @ObservedObject var vm: OnboardingViewModel
    @State private var logoScale: CGFloat = 0.6
    @State private var contentOffset: CGFloat = 40

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()

            // Background glow orbs
            backgroundOrbs

            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    Spacer(minLength: 60)

                    // Logo + Title
                    logoSection
                        .scaleEffect(logoScale)
                        .offset(y: -contentOffset)

                    Spacer(minLength: 40)

                    // Feature pills
                    featurePills
                        .offset(y: contentOffset)

                    Spacer(minLength: 50)

                    // CTA button
                    ctaButton
                        .padding(.horizontal, 32)

                    // Terms
                    termsText
                        .padding(.top, 16)
                        .padding(.bottom, 40)
                }
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.7, dampingFraction: 0.7).delay(0.1)) {
                logoScale = 1.0
                contentOffset = 0
            }
        }
    }

    // MARK: - Logo Section

    private var logoSection: some View {
        VStack(spacing: 16) {
            // App icon
            ZStack {
                Circle()
                    .fill(LinearGradient.solanaGradient)
                    .frame(width: 88, height: 88)
                    .shadow(color: .solanaGradientStart.opacity(0.5), radius: 20)

                Image(systemName: "creditcard.fill")
                    .font(.system(size: 36, weight: .bold))
                    .foregroundColor(.white)
            }

            VStack(spacing: 6) {
                Text("SolanaCard")
                    .font(.system(size: 34, weight: .black, design: .rounded))
                    .foregroundColor(.white)

                Text("Your crypto is your credit.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.secondaryText)
                    .multilineTextAlignment(.center)
            }

            // Stats row
            HStack(spacing: 24) {
                miniStat(value: "50% LTV", label: "SOL Rate")
                Divider().frame(height: 28).background(Color.white.opacity(0.15))
                miniStat(value: "$50K", label: "Max Credit")
                Divider().frame(height: 28).background(Color.white.opacity(0.15))
                miniStat(value: "8.99%", label: "Low APR")
            }
            .padding(.top, 8)
        }
    }

    private func miniStat(value: String, label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundColor(.white)
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundColor(.secondaryText)
        }
    }

    // MARK: - Feature Pills

    private var featurePills: some View {
        VStack(spacing: 10) {
            ForEach(features, id: \.title) { feature in
                FeatureRow(icon: feature.icon, title: feature.title, subtitle: feature.subtitle)
            }
        }
        .padding(.horizontal, 24)
    }

    private var features: [(icon: String, title: String, subtitle: String)] {
        [
            ("lock.shield.fill",    "Non-Custodial Collateral", "Your keys stay in your wallet"),
            ("chart.line.uptrend.xyaxis", "Limit Scales with Portfolio", "More SOL = higher credit line"),
            ("bolt.fill",           "Instant Virtual Card",     "Use anywhere Visa is accepted"),
            ("arrow.triangle.2.circlepath", "Auto-Rebalancing",  "Limit updates as prices move"),
        ]
    }

    // MARK: - CTA

    private var ctaButton: some View {
        Button(action: vm.advance) {
            HStack(spacing: 10) {
                Text("Get Started")
                    .font(.system(size: 17, weight: .bold))
                Image(systemName: "arrow.right")
                    .font(.system(size: 14, weight: .bold))
            }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 18)
            .background(LinearGradient.solanaGradient)
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .shadow(color: .solanaGradientStart.opacity(0.4), radius: 12, y: 6)
        }
        .buttonStyle(.plain)
    }

    private var termsText: some View {
        Text("By continuing you agree to our Terms of Service and Privacy Policy.")
            .font(.system(size: 11))
            .foregroundColor(.secondaryText.opacity(0.6))
            .multilineTextAlignment(.center)
            .padding(.horizontal, 40)
    }

    // MARK: - Background Orbs

    private var backgroundOrbs: some View {
        ZStack {
            Circle()
                .fill(Color.solanaGradientStart.opacity(0.12))
                .frame(width: 300, height: 300)
                .blur(radius: 60)
                .offset(x: -100, y: -200)

            Circle()
                .fill(Color.solanaGradientEnd.opacity(0.10))
                .frame(width: 250, height: 250)
                .blur(radius: 50)
                .offset(x: 120, y: 200)
        }
    }
}

// MARK: - FeatureRow

private struct FeatureRow: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(LinearGradient.solanaGradient.opacity(0.25))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(LinearGradient.solanaGradient)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(.secondaryText)
            }

            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .glassCard()
    }
}

#Preview {
    WelcomeView(vm: OnboardingViewModel(walletService: WalletConnectService()))
}
