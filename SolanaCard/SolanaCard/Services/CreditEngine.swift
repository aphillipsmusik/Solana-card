import Foundation

// MARK: - CreditEngine
// Determines credit limits based on crypto collateral using LTV ratios.
// Each asset class has a risk-adjusted LTV and liquidation threshold.

enum CreditEngine {

    // MARK: - LTV Rates per Asset

    static func ltvRate(for symbol: String) -> Double {
        switch symbol.uppercased() {
        case "USDC", "USDT", "DAI", "BUSD", "PYUSD":
            return 0.90   // Stablecoins: 90% LTV
        case "SOL":
            return 0.55   // SOL: 55% LTV
        case "ETH", "WETH":
            return 0.65   // ETH: 65% LTV
        case "BTC", "WBTC":
            return 0.65   // BTC: 65% LTV
        case "MSOL", "STSOL", "JITOSOL":
            return 0.50   // Liquid staking: 50% LTV (unlock risk)
        case "RAY", "JUP", "ORCA":
            return 0.35   // DeFi tokens: 35% LTV
        case "BONK", "WIF", "POPCAT":
            return 0.20   // Meme tokens: 20% LTV
        default:
            return 0.30   // Unknown altcoins: 30% LTV
        }
    }

    static func liquidationThreshold(for symbol: String) -> Double {
        // Liquidation triggers when LTV ratio reaches this fraction of max LTV
        switch symbol.uppercased() {
        case "USDC", "USDT", "DAI", "BUSD":
            return 0.95
        case "SOL", "ETH", "BTC", "WETH", "WBTC":
            return 0.75
        case "MSOL", "STSOL", "JITOSOL":
            return 0.70
        default:
            return 0.65
        }
    }

    // MARK: - Credit Limit Calculation

    static func calculateCreditLimit(from positions: [CollateralPosition]) -> Double {
        let raw = positions.reduce(0.0) { $0 + $1.creditContribution }
        return min(max(raw, 0), Constants.maxCreditLimit)
    }

    static func calculateCreditLimit(from tokens: [TokenBalance]) -> Double {
        let raw = tokens.reduce(0.0) { total, token in
            total + (token.usdValue * ltvRate(for: token.symbol))
        }
        return min(max(raw, 0), Constants.maxCreditLimit)
    }

    // MARK: - APR Calculation

    static func calculateAPR(creditLimit: Double, collateralLocked: Double) -> Double {
        guard creditLimit > 0 else { return Constants.maxAPR }
        let ratio = collateralLocked / creditLimit
        switch ratio {
        case 2.0...:    return 8.99   // Very overcollateralized
        case 1.75..<2:  return 10.99
        case 1.5..<1.75: return 12.99
        case 1.25..<1.5: return 14.99
        default:         return 17.99
        }
    }

    // MARK: - Health Score (0-100)

    static func healthScore(positions: [CollateralPosition], currentBalance: Double) -> Int {
        guard !positions.isEmpty else { return 100 }
        guard currentBalance > 0 else { return 100 }

        let totalCollateral = positions.reduce(0.0) { $0 + $1.currentUSDValue }
        guard totalCollateral > 0 else { return 0 }

        let collateralizationRatio = totalCollateral / currentBalance
        let score = min(Int((collateralizationRatio / 2.0) * 100), 100)
        return max(score, 0)
    }

    // MARK: - Liquidation Risk Assessment

    static func assessLiquidationRisk(
        positions: [CollateralPosition],
        currentBalance: Double
    ) -> [LiquidationWarning] {
        positions.compactMap { position in
            let currentLTV = currentBalance > 0
                ? (position.creditContribution / position.currentUSDValue)
                : 0
            let threshold = position.liquidationThreshold
            guard currentLTV > threshold * 0.80 else { return nil }

            let bufferPct = (threshold - currentLTV) / threshold * 100
            let message: String
            if currentLTV >= threshold {
                message = "LIQUIDATION IMMINENT: Add collateral immediately or pay down balance."
            } else if bufferPct < 10 {
                message = "Critical: Only \(String(format: "%.1f", bufferPct))% buffer before liquidation."
            } else {
                message = "Warning: Approaching liquidation threshold. Consider adding collateral."
            }

            let requiredTopUp = max(
                (currentBalance * threshold / ltvRate(for: position.tokenSymbol)) - position.currentUSDValue,
                0
            )

            return LiquidationWarning(
                position: position,
                requiredTopUp: requiredTopUp,
                hoursUntilLiquidation: currentLTV >= threshold ? 0 : nil,
                message: message
            )
        }
    }

    // MARK: - Suggested Collateral Amount

    static func suggestedCollateral(
        for token: TokenBalance,
        desiredCreditLimit: Double
    ) -> Double {
        let ltv = ltvRate(for: token.symbol)
        guard ltv > 0, token.usdPrice > 0 else { return 0 }
        let requiredUSD = desiredCreditLimit / ltv
        return requiredUSD / token.usdPrice
    }

    // MARK: - Constants

    enum Constants {
        static let maxCreditLimit: Double    = 50_000
        static let minCreditLimit: Double    = 100
        static let minCollateralUSD: Double  = 200
        static let maxAPR: Double            = 24.99
        static let gracePeriodDays: Int      = 25
        static let cashAdvanceFeePercent     = 3.0
        static let foreignTransactionFee     = 1.0
    }
}
