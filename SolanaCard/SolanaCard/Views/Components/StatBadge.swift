import SwiftUI

// MARK: - StatBadge
// Reusable tile for displaying a labeled metric on the dashboard.

struct StatBadge: View {
    let title: String
    let value: String
    var subtitle: String? = nil
    var valueColor: Color = .primaryText
    var icon: String? = nil
    var trend: Trend? = nil

    enum Trend {
        case up(String)
        case down(String)
        case neutral(String)

        var color: Color {
            switch self {
            case .up:      return .accentGreen
            case .down:    return .accentRed
            case .neutral: return .secondaryText
            }
        }

        var icon: String {
            switch self {
            case .up:      return "arrow.up.right"
            case .down:    return "arrow.down.right"
            case .neutral: return "minus"
            }
        }

        var text: String {
            switch self {
            case .up(let s), .down(let s), .neutral(let s): return s
            }
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.secondaryText)
                }
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.secondaryText)
                    .lineLimit(1)
            }

            Text(value)
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundColor(valueColor)
                .lineLimit(1)
                .minimumScaleFactor(0.7)

            if let trend = trend {
                HStack(spacing: 3) {
                    Image(systemName: trend.icon)
                        .font(.system(size: 9, weight: .bold))
                    Text(trend.text)
                        .font(.system(size: 11, weight: .medium))
                }
                .foregroundColor(trend.color)
            } else if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(.secondaryText)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassCard()
    }
}

// MARK: - HealthMeter

struct HealthMeterView: View {
    let score: Int  // 0-100
    let label: String

    private var color: Color {
        switch score {
        case 80...100: return .healthyGreen
        case 50..<80:  return .warningYellow
        default:       return .criticalRed
        }
    }

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.1), lineWidth: 8)
                    .frame(width: 72, height: 72)

                Circle()
                    .trim(from: 0, to: CGFloat(score) / 100)
                    .stroke(
                        AngularGradient(
                            gradient: Gradient(colors: [color.opacity(0.6), color]),
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 72, height: 72)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 0.8), value: score)

                VStack(spacing: 0) {
                    Text("\(score)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundColor(color)
                    Text("%")
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.secondaryText)
                }
            }

            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.secondaryText)
        }
    }
}

// MARK: - UtilizationBar

struct UtilizationBar: View {
    let used: Double
    let total: Double

    private var fraction: Double {
        guard total > 0 else { return 0 }
        return min(used / total, 1.0)
    }

    private var barColor: Color {
        switch fraction {
        case 0..<0.5:    return .healthyGreen
        case 0.5..<0.75: return .warningYellow
        default:          return .criticalRed
        }
    }

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white.opacity(0.1))

                RoundedRectangle(cornerRadius: 4)
                    .fill(
                        LinearGradient(
                            colors: [barColor.opacity(0.7), barColor],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geo.size.width * fraction)
                    .animation(.easeInOut(duration: 0.6), value: fraction)
            }
        }
        .frame(height: 6)
    }
}

// MARK: - LiquidationWarningBanner

struct LiquidationWarningBanner: View {
    let warning: LiquidationWarning
    var onDismiss: (() -> Void)? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.warningOrange)

            VStack(alignment: .leading, spacing: 4) {
                Text("Liquidation Risk — \(warning.position.tokenSymbol)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(.warningOrange)
                Text(warning.message)
                    .font(.system(size: 12))
                    .foregroundColor(.white.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                if warning.requiredTopUp > 0 {
                    Text("Top up \(warning.requiredTopUp.formattedAsCurrency()) to restore health")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.warningOrange)
                }
            }

            Spacer()

            if let dismiss = onDismiss {
                Button(action: dismiss) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white.opacity(0.5))
                }
            }
        }
        .padding(14)
        .background(Color.warningOrange.opacity(0.15))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.warningOrange.opacity(0.4), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
