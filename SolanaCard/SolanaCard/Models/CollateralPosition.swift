import Foundation

// MARK: - CollateralPosition

struct CollateralPosition: Identifiable, Codable {
    let id: UUID
    var tokenMint: String
    var tokenSymbol: String
    var tokenName: String
    var lockedAmount: Double        // in token units
    var lockedUSDValue: Double      // snapshot at lock time
    var currentUSDValue: Double     // live value
    var ltv: Double                 // loan-to-value ratio (e.g. 0.50 = 50%)
    var creditContribution: Double  // USD credit this position provides
    var lockedAt: Date
    var status: PositionStatus
    var liquidationThreshold: Double // LTV at which auto-liquidation triggers

    enum PositionStatus: String, Codable {
        case healthy = "Healthy"
        case warning = "Warning"       // approaching liquidation
        case critical = "Critical"     // near liquidation threshold
        case liquidating = "Liquidating"
    }

    var currentLTVRatio: Double {
        guard currentUSDValue > 0 else { return 0 }
        return creditContribution / currentUSDValue
    }

    var healthFactor: Double {
        guard currentLTVRatio > 0 else { return 2.0 }
        return ltv / currentLTVRatio
    }

    var unrealizedPnLPercent: Double {
        guard lockedUSDValue > 0 else { return 0 }
        return ((currentUSDValue - lockedUSDValue) / lockedUSDValue) * 100
    }

    var computedStatus: PositionStatus {
        let ratio = currentLTVRatio
        if ratio >= liquidationThreshold { return .critical }
        if ratio >= liquidationThreshold * 0.85 { return .warning }
        return .healthy
    }

    static func create(
        token: TokenBalance,
        amountToLock: Double,
        currentUSDPrice: Double
    ) -> CollateralPosition {
        let ltvRate = CreditEngine.ltvRate(for: token.symbol)
        let liquidationLTV = CreditEngine.liquidationThreshold(for: token.symbol)
        let usdValue = amountToLock * currentUSDPrice
        let credit = usdValue * ltvRate

        return CollateralPosition(
            id: UUID(),
            tokenMint: token.mint,
            tokenSymbol: token.symbol,
            tokenName: token.name,
            lockedAmount: amountToLock,
            lockedUSDValue: usdValue,
            currentUSDValue: usdValue,
            ltv: ltvRate,
            creditContribution: credit,
            lockedAt: Date(),
            status: .healthy,
            liquidationThreshold: liquidationLTV
        )
    }
}

// MARK: - LiquidationWarning

struct LiquidationWarning {
    var position: CollateralPosition
    var requiredTopUp: Double       // USD value needed to restore health
    var hoursUntilLiquidation: Int?
    var message: String
}
