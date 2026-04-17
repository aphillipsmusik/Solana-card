import SwiftUI

// MARK: - CollateralManagerView

struct CollateralManagerView: View {
    @ObservedObject var vm: DashboardViewModel
    @State private var showAddSheet: Bool = false
    @State private var selectedToken: TokenBalance? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Collateral")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Lock crypto to increase your credit limit.")
                        .font(.system(size: 14))
                        .foregroundColor(.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 16)

                // Summary card
                collateralSummary
                    .padding(.horizontal, 20)

                // Active positions
                activePositions
                    .padding(.horizontal, 20)

                // Available to lock
                availableToLock
                    .padding(.horizontal, 20)

                // LTV rates reference
                ltvRatesCard
                    .padding(.horizontal, 20)

                Spacer(minLength: 90)
            }
        }
        .sheet(isPresented: $showAddSheet) {
            if let token = selectedToken {
                LockCollateralSheet(token: token, vm: vm)
            }
        }
    }

    // MARK: - Summary

    private var collateralSummary: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Total Locked")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondaryText)
                    Text(vm.totalCollateralUSD.formattedAsCurrency())
                        .font(.system(size: 24, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text("Credit from Collateral")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.secondaryText)
                    Text((vm.creditCard?.creditLimit ?? 0).formattedAsCurrency())
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(LinearGradient.solanaGradient)
                }
            }

            // Collateral ratio bar
            if let card = vm.creditCard, card.currentBalance > 0 {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text("Collateralization Ratio")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.secondaryText)
                        Spacer()
                        Text(String(format: "%.0f%%", card.collateralizationRatio))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(ratioColor(card.collateralizationRatio))
                    }
                    UtilizationBar(
                        used: card.currentBalance,
                        total: vm.totalCollateralUSD
                    )
                }
            }
        }
        .padding(16)
        .glassCard()
    }

    private func ratioColor(_ ratio: Double) -> Color {
        if ratio > 200 { return .healthyGreen }
        if ratio > 130 { return .warningYellow }
        return .criticalRed
    }

    // MARK: - Active Positions

    @ViewBuilder
    private var activePositions: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Active Positions")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                Spacer()
                Text("\(vm.collateralPositions.count)")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.accentPurple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.accentPurple.opacity(0.15))
                    .clipShape(Capsule())
            }

            if vm.collateralPositions.isEmpty {
                Text("No collateral locked yet. Lock tokens below to activate your credit line.")
                    .font(.system(size: 13))
                    .foregroundColor(.secondaryText)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .glassCard()
            } else {
                ForEach(vm.collateralPositions) { position in
                    CollateralPositionRow(position: position) {
                        vm.unlockCollateral(position: position)
                    }
                }
            }
        }
    }

    // MARK: - Available to Lock

    @ViewBuilder
    private var availableToLock: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Available to Lock")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            ForEach(vm.walletBalance.tokens.filter { $0.usdValue >= 10 }.sorted(by: { $0.usdValue > $1.usdValue })) { token in
                AvailableTokenRow(token: token) {
                    selectedToken = token
                    showAddSheet = true
                }
            }
        }
    }

    // MARK: - LTV Rates

    private var ltvRatesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Collateral Rates")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)

            let rates: [(String, Double, String)] = [
                ("USDC/USDT", 0.90, "Stablecoins"),
                ("SOL",       0.55, "Native token"),
                ("ETH/BTC",   0.65, "Blue chip"),
                ("mSOL/stSOL",0.50, "Liquid staking"),
                ("RAY/JUP",   0.35, "DeFi tokens"),
                ("BONK/WIF",  0.20, "Meme tokens"),
            ]

            ForEach(rates, id: \.0) { (symbol, ltv, label) in
                HStack {
                    Text(symbol)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Text(label)
                        .font(.system(size: 11))
                        .foregroundColor(.secondaryText)
                    Spacer()
                    Text(String(format: "%.0f%% LTV", ltv * 100))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(ltv >= 0.75 ? .healthyGreen : ltv >= 0.50 ? .warningYellow : .warningOrange)
                }
                if symbol != "BONK/WIF" {
                    Divider().background(Color.white.opacity(0.06))
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}

// MARK: - CollateralPositionRow

struct CollateralPositionRow: View {
    let position: CollateralPosition
    let onUnlock: () -> Void
    @State private var showUnlockAlert = false

    var body: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                // Token icon
                ZStack {
                    Circle()
                        .fill(statusColor.opacity(0.15))
                        .frame(width: 40, height: 40)
                    Text(String(position.tokenSymbol.prefix(2)))
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(statusColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(position.tokenSymbol)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                    Text(String(format: "%.4f tokens locked", position.lockedAmount))
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.secondaryText)
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(position.currentUSDValue.formattedAsCurrency())
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                    Text("+\(position.creditContribution.formattedAsCurrency()) credit")
                        .font(.system(size: 11))
                        .foregroundColor(.accentGreen)
                }
            }

            // Health bar
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Circle()
                        .fill(statusColor)
                        .frame(width: 6, height: 6)
                    Text(position.computedStatus.rawValue)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(statusColor)
                    Spacer()
                    Text(String(format: "LTV: %.0f%%", position.ltv * 100))
                        .font(.system(size: 11))
                        .foregroundColor(.secondaryText)
                    Button(action: { showUnlockAlert = true }) {
                        Text("Unlock")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.accentRed)
                    }
                }
            }
        }
        .padding(14)
        .glassCard()
        .alert("Unlock Collateral", isPresented: $showUnlockAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Unlock", role: .destructive) { onUnlock() }
        } message: {
            Text("This will reduce your credit limit by \(position.creditContribution.formattedAsCurrency()). Make sure your balance allows it.")
        }
    }

    private var statusColor: Color {
        switch position.computedStatus {
        case .healthy:     return .healthyGreen
        case .warning:     return .warningYellow
        case .critical:    return .criticalRed
        case .liquidating: return .criticalRed
        }
    }
}

// MARK: - AvailableTokenRow

struct AvailableTokenRow: View {
    let token: TokenBalance
    let onLock: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.accentPurple.opacity(0.15))
                    .frame(width: 38, height: 38)
                Text(String(token.symbol.prefix(2)))
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.accentPurple)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(token.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                let ltv = CreditEngine.ltvRate(for: token.symbol)
                Text(String(format: "%.0f%% LTV • Max credit: %@", ltv * 100,
                           (token.usdValue * ltv).formattedAsCurrency()))
                    .font(.system(size: 11))
                    .foregroundColor(.secondaryText)
            }

            Spacer()

            Button(action: onLock) {
                Text("Lock")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(LinearGradient.solanaGradient)
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(12)
        .glassCard()
    }
}

// MARK: - LockCollateralSheet

struct LockCollateralSheet: View {
    let token: TokenBalance
    @ObservedObject var vm: DashboardViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var amountText: String = ""
    @State private var sliderFraction: Double = 0.5

    private var amount: Double {
        Double(amountText) ?? 0
    }

    private var ltv: Double { CreditEngine.ltvRate(for: token.symbol) }
    private var creditFromAmount: Double { amount * token.usdPrice * ltv }
    private var maxAmount: Double { token.balance }

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()

            VStack(spacing: 24) {
                // Handle
                Capsule()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)

                // Title
                VStack(spacing: 4) {
                    Text("Lock \(token.symbol)")
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("Use as collateral for credit")
                        .font(.system(size: 14))
                        .foregroundColor(.secondaryText)
                }

                // Amount input
                VStack(alignment: .leading, spacing: 8) {
                    Text("Amount to Lock")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.secondaryText)

                    HStack {
                        TextField("0.00", text: $amountText)
                            .font(.system(size: 28, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .keyboardType(.decimalPad)
                        Spacer()
                        Button(action: {
                            amountText = String(format: "%.4f", maxAmount)
                            sliderFraction = 1.0
                        }) {
                            Text("MAX")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.accentPurple)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.accentPurple.opacity(0.15))
                                .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .glassCard()

                    // Slider
                    Slider(value: $sliderFraction, in: 0...1, step: 0.01)
                        .tint(Color.accentPurple)
                        .onChange(of: sliderFraction) { _, v in
                            amountText = String(format: "%.4f", maxAmount * v)
                        }

                    HStack {
                        Text("0 \(token.symbol)")
                        Spacer()
                        Text(String(format: "%.4f \(token.symbol)", maxAmount))
                    }
                    .font(.system(size: 11))
                    .foregroundColor(.secondaryText)
                }

                // Credit preview
                VStack(spacing: 10) {
                    creditPreviewRow("USD Value", (amount * token.usdPrice).formattedAsCurrency())
                    creditPreviewRow("LTV Rate", String(format: "%.0f%%", ltv * 100))
                    Divider().background(Color.white.opacity(0.1))
                    creditPreviewRow("Credit Added", creditFromAmount.formattedAsCurrency(), highlight: true)
                }
                .padding(16)
                .glassCard()

                Spacer()

                // Lock button
                Button(action: {
                    vm.lockCollateral(token: token, amount: amount)
                    dismiss()
                }) {
                    Text("Lock \(token.symbol)")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            amount > 0 && amount <= maxAmount
                                ? LinearGradient.solanaGradient
                                : LinearGradient(colors: [Color.white.opacity(0.15)], startPoint: .leading, endPoint: .trailing)
                        )
                        .clipShape(RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .disabled(amount <= 0 || amount > maxAmount)
                .padding(.bottom, 32)
            }
            .padding(.horizontal, 24)
        }
    }

    private func creditPreviewRow(_ label: String, _ value: String, highlight: Bool = false) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: highlight ? .bold : .semibold))
                .foregroundColor(highlight ? .accentGreen : .white)
        }
    }
}
