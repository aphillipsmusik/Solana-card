import XCTest
@testable import SolanaCard

final class CreditEngineTests: XCTestCase {

    // MARK: - LTV Rate Tests

    func test_ltv_stablecoins_return90Percent() {
        XCTAssertEqual(CreditEngine.ltvRate(for: "USDC"), 0.90)
        XCTAssertEqual(CreditEngine.ltvRate(for: "USDT"), 0.90)
        XCTAssertEqual(CreditEngine.ltvRate(for: "DAI"),  0.90)
    }

    func test_ltv_sol_returns55Percent() {
        XCTAssertEqual(CreditEngine.ltvRate(for: "SOL"), 0.55)
    }

    func test_ltv_eth_btc_return65Percent() {
        XCTAssertEqual(CreditEngine.ltvRate(for: "ETH"),  0.65)
        XCTAssertEqual(CreditEngine.ltvRate(for: "BTC"),  0.65)
        XCTAssertEqual(CreditEngine.ltvRate(for: "WBTC"), 0.65)
    }

    func test_ltv_memecoins_return20Percent() {
        XCTAssertEqual(CreditEngine.ltvRate(for: "BONK"), 0.20)
        XCTAssertEqual(CreditEngine.ltvRate(for: "WIF"),  0.20)
    }

    func test_ltv_unknownToken_returns30Percent() {
        XCTAssertEqual(CreditEngine.ltvRate(for: "UNKNOWN123"), 0.30)
    }

    // MARK: - Credit Limit Tests

    func test_creditLimit_singleSOLPosition() {
        // $1000 SOL at 55% LTV = $550 credit
        let token = makeToken(symbol: "SOL", usdPrice: 100, balance: 10)
        let limit = CreditEngine.calculateCreditLimit(from: [token])
        XCTAssertEqual(limit, 550, accuracy: 0.01)
    }

    func test_creditLimit_stablecoinGivesHigherCredit() {
        // $1000 USDC at 90% LTV = $900 credit
        let token = makeToken(symbol: "USDC", usdPrice: 1, balance: 1000)
        let limit = CreditEngine.calculateCreditLimit(from: [token])
        XCTAssertEqual(limit, 900, accuracy: 0.01)
    }

    func test_creditLimit_cappedAt50k() {
        // $200k SOL at 55% LTV = $110k but capped at $50k
        let token = makeToken(symbol: "SOL", usdPrice: 100, balance: 2000)
        let limit = CreditEngine.calculateCreditLimit(from: [token])
        XCTAssertEqual(limit, CreditEngine.Constants.maxCreditLimit)
    }

    func test_creditLimit_multipleTokens() {
        let sol   = makeToken(symbol: "SOL",  usdPrice: 100, balance: 5)    // $500 * 0.55 = $275
        let usdc  = makeToken(symbol: "USDC", usdPrice: 1,   balance: 500)  // $500 * 0.90 = $450
        let bonk  = makeToken(symbol: "BONK", usdPrice: 0.00002, balance: 1_000_000) // $20 * 0.20 = $4
        let limit = CreditEngine.calculateCreditLimit(from: [sol, usdc, bonk])
        XCTAssertEqual(limit, 729, accuracy: 1.0)
    }

    func test_creditLimit_emptyTokens_returnsZero() {
        let limit = CreditEngine.calculateCreditLimit(from: [])
        XCTAssertEqual(limit, 0)
    }

    // MARK: - APR Tests

    func test_apr_highCollateral_returns899() {
        // 2.5x overcollateralized → lowest APR tier
        let apr = CreditEngine.calculateAPR(creditLimit: 1000, collateralLocked: 2500)
        XCTAssertEqual(apr, 8.99)
    }

    func test_apr_lowCollateral_returnsHigherRate() {
        let apr = CreditEngine.calculateAPR(creditLimit: 1000, collateralLocked: 1100)
        XCTAssertGreaterThan(apr, 12.0)
    }

    func test_apr_zeroLimit_returnsMaxAPR() {
        let apr = CreditEngine.calculateAPR(creditLimit: 0, collateralLocked: 500)
        XCTAssertEqual(apr, CreditEngine.Constants.maxAPR)
    }

    // MARK: - Health Score Tests

    func test_healthScore_noBalance_returns100() {
        let score = CreditEngine.healthScore(positions: [], currentBalance: 0)
        XCTAssertEqual(score, 100)
    }

    func test_healthScore_wellCollateralized_returnsHigh() {
        let position = CollateralPosition(
            id: UUID(), tokenMint: SolanaTokenMint.SOL, tokenSymbol: "SOL",
            tokenName: "Solana", lockedAmount: 10, lockedUSDValue: 1000,
            currentUSDValue: 1000, ltv: 0.55, creditContribution: 550,
            lockedAt: Date(), status: .healthy, liquidationThreshold: 0.75
        )
        let score = CreditEngine.healthScore(positions: [position], currentBalance: 200)
        XCTAssertGreaterThan(score, 80)
    }

    // MARK: - Card Generation Tests

    func test_cardGeneration_producesValidPAN() {
        let card = CreditCard.generate(
            walletAddress: "7EcDhSYGxXyscszYEp35KHN8vvw3svAuLKTzXwCFLtV",
            cardholderName: "TEST USER",
            creditLimit: 5000,
            collateralLocked: 8000
        )
        XCTAssertEqual(card.cardNumber.count, 16)
        XCTAssertTrue(card.cardNumber.hasPrefix("4"), "Should be Visa (starts with 4)")
        XCTAssertEqual(card.cvv.count, 3)
        XCTAssertEqual(card.status, .active)
        XCTAssertEqual(card.creditLimit, 5000)
    }

    func test_cardMaskedNumber_showsOnlyLast4() {
        let card = CreditCard.generate(
            walletAddress: "test", cardholderName: "X",
            creditLimit: 100, collateralLocked: 200
        )
        XCTAssertTrue(card.maskedNumber.hasPrefix("**** **** ****"))
        XCTAssertEqual(card.maskedNumber.count, 19) // "**** **** **** XXXX"
    }

    // MARK: - Wallet Validation Tests

    func test_validSolanaAddress() {
        let service = WalletConnectService()
        XCTAssertTrue(service.isValidSolanaAddress("7EcDhSYGxXyscszYEp35KHN8vvw3svAuLKTzXwCFLtV"))
        XCTAssertTrue(service.isValidSolanaAddress("So11111111111111111111111111111111111111112"))
    }

    func test_invalidSolanaAddress_tooShort() {
        let service = WalletConnectService()
        XCTAssertFalse(service.isValidSolanaAddress("abc"))
        XCTAssertFalse(service.isValidSolanaAddress(""))
    }

    func test_invalidSolanaAddress_invalidChars() {
        let service = WalletConnectService()
        XCTAssertFalse(service.isValidSolanaAddress("7EcDhSYGxXyscszYEp35KHN8vvw3svAuLKTzXwCFLtV!@#"))
    }

    // MARK: - Collateral Position Tests

    func test_collateralPosition_creditContribution() {
        let token = makeToken(symbol: "SOL", usdPrice: 100, balance: 10)
        let position = CollateralPosition.create(token: token, amountToLock: 5, currentUSDPrice: 100)
        // 5 SOL * $100 = $500 * 55% LTV = $275
        XCTAssertEqual(position.creditContribution, 275, accuracy: 0.01)
        XCTAssertEqual(position.lockedUSDValue, 500, accuracy: 0.01)
    }

    func test_collateralPosition_healthyStatus() {
        let token = makeToken(symbol: "SOL", usdPrice: 100, balance: 10)
        let position = CollateralPosition.create(token: token, amountToLock: 5, currentUSDPrice: 100)
        XCTAssertEqual(position.computedStatus, .healthy)
    }

    // MARK: - Suggested Collateral Tests

    func test_suggestedCollateral_SOL_for1000Credit() {
        let token = makeToken(symbol: "SOL", usdPrice: 100, balance: 100)
        // Want $1000 credit at 55% LTV: need $1818.18 worth, at $100/SOL = 18.18 SOL
        let suggested = CreditEngine.suggestedCollateral(for: token, desiredCreditLimit: 1000)
        XCTAssertEqual(suggested, 1000 / 0.55 / 100, accuracy: 0.1)
    }

    // MARK: - Helpers

    private func makeToken(symbol: String, usdPrice: Double, balance: Double) -> TokenBalance {
        TokenBalance(
            mint: "mint_\(symbol)",
            symbol: symbol,
            name: symbol,
            decimals: 6,
            rawBalance: UInt64(balance * 1_000_000),
            usdPrice: usdPrice,
            chain: .solana
        )
    }
}
