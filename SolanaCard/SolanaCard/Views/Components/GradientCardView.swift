import SwiftUI

// MARK: - GradientCreditCardView
// The visual credit card that appears on dashboard and card detail screens.

struct GradientCreditCardView: View {
    let card: CreditCard
    var showSensitive: Bool = false
    var isFlipped: Bool = false
    var scale: CGFloat = 1.0

    @State private var flipDegrees: Double = 0

    var body: some View {
        ZStack {
            if flipDegrees < 90 {
                frontFace
                    .rotation3DEffect(.degrees(flipDegrees), axis: (x: 0, y: 1, z: 0))
            } else {
                backFace
                    .rotation3DEffect(.degrees(flipDegrees - 180), axis: (x: 0, y: 1, z: 0))
            }
        }
        .frame(width: 340 * scale, height: 200 * scale)
        .onChange(of: isFlipped) { _, flipped in
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                flipDegrees = flipped ? 180 : 0
            }
        }
    }

    // MARK: - Front

    private var frontFace: some View {
        ZStack {
            // Background gradient
            RoundedRectangle(cornerRadius: 20 * scale)
                .fill(LinearGradient.cardGradient)
                .shadow(color: Color.solanaGradientStart.opacity(0.4), radius: 20, y: 10)

            // Holographic shimmer overlay
            RoundedRectangle(cornerRadius: 20 * scale)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.12),
                            Color.clear,
                            Color.white.opacity(0.06)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            // Circuit pattern overlay
            CardPatternOverlay(scale: scale)

            VStack(alignment: .leading, spacing: 0) {
                // Top row
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SolanaCard")
                            .font(.system(size: 13 * scale, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.9))
                        Text("Crypto-Backed Credit")
                            .font(.system(size: 9 * scale, weight: .medium))
                            .foregroundColor(.white.opacity(0.6))
                    }

                    Spacer()

                    // Network logo
                    Text(card.network.rawValue.uppercased())
                        .font(.system(size: 11 * scale, weight: .black, design: .rounded))
                        .foregroundColor(.white.opacity(0.9))
                        .padding(.horizontal, 8 * scale)
                        .padding(.vertical, 4 * scale)
                        .background(Color.white.opacity(0.15))
                        .clipShape(Capsule())
                }
                .padding(.horizontal, 20 * scale)
                .padding(.top, 20 * scale)

                Spacer()

                // Chip + card number
                HStack(alignment: .center, spacing: 12 * scale) {
                    // EMV chip
                    RoundedRectangle(cornerRadius: 4 * scale)
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.85), Color(white: 0.65)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 36 * scale, height: 28 * scale)
                        .overlay(chipLines(scale: scale))

                    Text(showSensitive ? card.formattedNumber : card.maskedNumber)
                        .font(.system(size: 15 * scale, weight: .medium, design: .monospaced))
                        .foregroundColor(.white)
                        .tracking(2)
                }
                .padding(.horizontal, 20 * scale)

                Spacer()

                // Bottom row
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("CARD HOLDER")
                            .font(.system(size: 7 * scale, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                        Text(card.cardholderName)
                            .font(.system(size: 12 * scale, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("EXPIRES")
                            .font(.system(size: 7 * scale, weight: .medium))
                            .foregroundColor(.white.opacity(0.5))
                        Text(card.formattedExpiry)
                            .font(.system(size: 12 * scale, weight: .semibold, design: .monospaced))
                            .foregroundColor(.white)
                    }
                }
                .padding(.horizontal, 20 * scale)
                .padding(.bottom, 20 * scale)
            }
        }
        .frame(width: 340 * scale, height: 200 * scale)
        .clipShape(RoundedRectangle(cornerRadius: 20 * scale))
    }

    // MARK: - Back

    private var backFace: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20 * scale)
                .fill(LinearGradient.cardGradient)

            VStack(spacing: 16 * scale) {
                // Magnetic stripe
                Rectangle()
                    .fill(Color.black)
                    .frame(height: 40 * scale)
                    .padding(.top, 30 * scale)

                // Signature strip + CVV
                HStack {
                    Rectangle()
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.92), Color(white: 0.80)],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(height: 36 * scale)
                        .clipShape(RoundedRectangle(cornerRadius: 4 * scale))

                    if showSensitive {
                        ZStack {
                            RoundedRectangle(cornerRadius: 4 * scale)
                                .fill(Color.white)
                            Text(card.cvv)
                                .font(.system(size: 14 * scale, weight: .bold, design: .monospaced))
                                .foregroundColor(.black)
                        }
                        .frame(width: 50 * scale, height: 36 * scale)
                    } else {
                        ZStack {
                            RoundedRectangle(cornerRadius: 4 * scale)
                                .fill(Color.white)
                            Text("CVV")
                                .font(.system(size: 10 * scale, weight: .bold))
                                .foregroundColor(.black)
                        }
                        .frame(width: 50 * scale, height: 36 * scale)
                    }
                }
                .padding(.horizontal, 20 * scale)

                Spacer()

                Text("This card is backed by crypto collateral on Solana.")
                    .font(.system(size: 7 * scale))
                    .foregroundColor(.white.opacity(0.6))
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20 * scale)
                    .padding(.bottom, 20 * scale)
            }
        }
        .frame(width: 340 * scale, height: 200 * scale)
        .clipShape(RoundedRectangle(cornerRadius: 20 * scale))
    }
}

// MARK: - Card Pattern Overlay

private struct CardPatternOverlay: View {
    let scale: CGFloat

    var body: some View {
        GeometryReader { geo in
            Path { path in
                let w = geo.size.width
                let h = geo.size.height
                // Decorative arcs
                for i in stride(from: 0, to: 5, by: 1) {
                    let r = CGFloat(i) * 35 * scale + 60 * scale
                    path.addArc(
                        center: CGPoint(x: w * 0.85, y: h * 0.15),
                        radius: r,
                        startAngle: .degrees(120),
                        endAngle: .degrees(250),
                        clockwise: false
                    )
                }
            }
            .stroke(Color.white.opacity(0.06), lineWidth: 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 20 * scale))
    }
}

// MARK: - Chip Lines

private func chipLines(scale: CGFloat) -> some View {
    VStack(spacing: 4 * scale) {
        ForEach(0..<3) { _ in
            Rectangle()
                .fill(Color(white: 0.50).opacity(0.6))
                .frame(height: 1 * scale)
        }
    }
    .padding(.horizontal, 4 * scale)
}

// MARK: - Preview

#Preview {
    ZStack {
        Color.cardBackground.ignoresSafeArea()
        GradientCreditCardView(
            card: CreditCard.generate(
                walletAddress: "Demo111",
                cardholderName: "SATOSHI NAKAMOTO",
                creditLimit: 5000,
                collateralLocked: 8000
            ),
            showSensitive: true
        )
    }
}
