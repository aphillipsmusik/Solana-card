import SwiftUI

// MARK: - DashboardView

struct DashboardView: View {
    @ObservedObject var vm: DashboardViewModel
    @State private var selectedTab: Tab = .home
    @State private var showCardDetail: Bool = false

    enum Tab: Int, CaseIterable {
        case home, collateral, transactions, settings
        var title: String {
            switch self {
            case .home:         return "Home"
            case .collateral:   return "Collateral"
            case .transactions: return "Activity"
            case .settings:     return "Settings"
            }
        }
        var icon: String {
            switch self {
            case .home:         return "house.fill"
            case .collateral:   return "lock.shield.fill"
            case .transactions: return "list.bullet.rectangle.fill"
            case .settings:     return "gearshape.fill"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            LinearGradient.darkGradient.ignoresSafeArea()

            Group {
                switch selectedTab {
                case .home:
                    homeTab
                case .collateral:
                    CollateralManagerView(vm: vm)
                case .transactions:
                    TransactionHistoryView(transactions: vm.transactions)
                case .settings:
                    SettingsView(vm: vm)
                }
            }

            // Tab bar
            customTabBar
        }
        .task {
            await vm.loadAll()
        }
        .sheet(isPresented: $showCardDetail) {
            if let card = vm.creditCard {
                CardDetailView(card: card)
            }
        }
    }

    // MARK: - Home Tab

    private var homeTab: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Greeting + address
                headerRow
                    .padding(.horizontal, 20)
                    .padding(.top, 16)

                // Liquidation warnings
                if !vm.liquidationWarnings.isEmpty {
                    VStack(spacing: 8) {
                        ForEach(vm.liquidationWarnings, id: \.position.id) { warning in
                            LiquidationWarningBanner(warning: warning)
                        }
                    }
                    .padding(.horizontal, 20)
                }

                // Credit card
                cardSection
                    .padding(.horizontal, 20)

                // Stats grid
                statsGrid
                    .padding(.horizontal, 20)

                // Token balances
                tokenBalancesSection
                    .padding(.horizontal, 20)

                // Quick actions
                quickActions
                    .padding(.horizontal, 20)

                Spacer(minLength: 90)
            }
        }
        .refreshable {
            await vm.refresh()
        }
    }

    // MARK: - Header

    private var headerRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Portfolio Value")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.secondaryText)
                if vm.isLoading {
                    ProgressView().tint(.white).scaleEffect(0.7)
                } else {
                    Text(vm.walletBalance.totalUSDValue.formattedAsCurrency())
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                if let wallet = vm.wallet {
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.accentGreen)
                            .frame(width: 6, height: 6)
                        Text(wallet.truncatedAddress)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(.secondaryText)
                    }
                }
            }

            Spacer()

            HealthMeterView(score: vm.healthScore, label: "Health")
        }
    }

    // MARK: - Card Section

    private var cardSection: some View {
        VStack(spacing: 12) {
            if let card = vm.creditCard {
                Button(action: { showCardDetail = true }) {
                    GradientCreditCardView(card: card, scale: 0.95)
                }
                .buttonStyle(.plain)

                // Credit usage bar
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("Credit Used")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.secondaryText)
                        Spacer()
                        Text("\(card.currentBalance.formattedAsCurrency()) / \(card.creditLimit.formattedAsCurrency())")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                    }
                    UtilizationBar(used: card.currentBalance, total: card.creditLimit)
                }
            } else {
                applyForCardPlaceholder
            }
        }
    }

    private var applyForCardPlaceholder: some View {
        Button(action: vm.applyForCard) {
            VStack(spacing: 12) {
                Image(systemName: "creditcard.and.123")
                    .font(.system(size: 32))
                    .foregroundStyle(LinearGradient.solanaGradient)
                Text("Activate Your Card")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Text("Use your wallet balance as collateral to unlock a crypto-backed credit line.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondaryText)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 20)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 32)
            .glassCard()
        }
        .buttonStyle(.plain)
    }

    // MARK: - Stats Grid

    private var statsGrid: some View {
        let card = vm.creditCard
        return LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            StatBadge(
                title: "Credit Limit",
                value: card?.formattedCreditLimit ?? "$—",
                subtitle: "Based on collateral",
                icon: "creditcard.fill"
            )
            StatBadge(
                title: "Available",
                value: card?.formattedAvailableCredit ?? "$—",
                valueColor: .accentGreen,
                icon: "checkmark.circle.fill"
            )
            StatBadge(
                title: "APR",
                value: card?.formattedAPR ?? "—",
                subtitle: card != nil ? "Variable rate" : nil,
                icon: "percent"
            )
            StatBadge(
                title: "Utilization",
                value: vm.utilizationPercent.formattedAsPercent(),
                valueColor: vm.utilizationPercent < 50 ? .healthyGreen : vm.utilizationPercent < 75 ? .warningYellow : .criticalRed,
                icon: "chart.bar.fill"
            )
        }
    }

    // MARK: - Token Balances

    private var tokenBalancesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Wallet Holdings")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Text("Updated \(vm.walletBalance.lastUpdated.relativeString)")
                    .font(.system(size: 11))
                    .foregroundColor(.secondaryText)
            }

            if vm.walletBalance.tokens.isEmpty && !vm.isLoading {
                Text("No tokens found. Connect a funded wallet.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondaryText)
                    .frame(maxWidth: .infinity)
                    .padding(20)
                    .glassCard()
            } else {
                ForEach(vm.walletBalance.tokens.sorted(by: { $0.usdValue > $1.usdValue })) { token in
                    TokenBalanceRow(token: token)
                }
            }
        }
    }

    // MARK: - Quick Actions

    private var quickActions: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Quick Actions")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            HStack(spacing: 10) {
                quickActionButton(icon: "plus.circle.fill", label: "Add\nCollateral", color: .accentPurple) {
                    selectedTab = .collateral
                }
                quickActionButton(icon: "arrow.down.circle.fill", label: "Pay\nBalance", color: .accentGreen) {}
                quickActionButton(icon: "creditcard.fill", label: "Card\nDetails", color: Color(red: 0.2, green: 0.6, blue: 0.9)) {
                    showCardDetail = true
                }
                quickActionButton(icon: "chart.line.uptrend.xyaxis", label: "Market\nRates", color: .warningOrange) {}
            }
        }
    }

    private func quickActionButton(icon: String, label: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(color.opacity(0.2))
                        .frame(width: 52, height: 52)
                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(color)
                }
                Text(label)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.secondaryText)
                    .multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Tab Bar

    private var customTabBar: some View {
        HStack(spacing: 0) {
            ForEach(Tab.allCases, id: \.self) { tab in
                Button(action: { withAnimation(.spring(response: 0.3)) { selectedTab = tab } }) {
                    VStack(spacing: 4) {
                        Image(systemName: tab.icon)
                            .font(.system(size: selectedTab == tab ? 22 : 20))
                            .foregroundColor(selectedTab == tab ? .white : .secondaryText)
                            .scaleEffect(selectedTab == tab ? 1.1 : 1.0)

                        Text(tab.title)
                            .font(.system(size: 10, weight: selectedTab == tab ? .semibold : .regular))
                            .foregroundColor(selectedTab == tab ? .white : .secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
        .background(.ultraThinMaterial)
        .overlay(
            Rectangle()
                .fill(Color.white.opacity(0.06))
                .frame(height: 1),
            alignment: .top
        )
    }
}

// MARK: - Date Extension

private extension Date {
    var relativeString: String {
        let f = RelativeDateTimeFormatter()
        f.unitsStyle = .abbreviated
        return f.localizedString(for: self, relativeTo: Date())
    }
}

// MARK: - TokenBalanceRow

struct TokenBalanceRow: View {
    let token: TokenBalance

    var body: some View {
        HStack(spacing: 12) {
            // Token icon placeholder
            ZStack {
                Circle()
                    .fill(tokenColor.opacity(0.2))
                    .frame(width: 40, height: 40)
                Text(String(token.symbol.prefix(2)))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(tokenColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(token.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text(token.name)
                    .font(.system(size: 12))
                    .foregroundColor(.secondaryText)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text(token.formattedUSDValue)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.white)
                Text(token.formattedBalance + " \(token.symbol)")
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundColor(.secondaryText)
            }
        }
        .padding(12)
        .glassCard()
    }

    private var tokenColor: Color {
        switch token.symbol.uppercased() {
        case "SOL":           return Color(red: 0.58, green: 0.27, blue: 0.94)
        case "USDC":          return Color(red: 0.16, green: 0.50, blue: 0.90)
        case "USDT":          return Color(red: 0.18, green: 0.67, blue: 0.47)
        case "MSOL", "STSOL": return Color(red: 0.35, green: 0.75, blue: 0.40)
        case "BONK", "WIF":   return Color(red: 0.95, green: 0.65, blue: 0.10)
        default:              return Color.accentPurple
        }
    }
}

#Preview {
    let vm = DashboardViewModel(wallet: Wallet(address: "Demo111111111111111111111111111"))
    vm.loadMockData()
    return DashboardView(vm: vm)
}
