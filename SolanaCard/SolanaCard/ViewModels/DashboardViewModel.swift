import Foundation
import Combine

// MARK: - DashboardViewModel

@MainActor
final class DashboardViewModel: ObservableObject {

    // MARK: - Published State

    @Published var wallet: Wallet?
    @Published var walletBalance: WalletBalance = .empty
    @Published var creditCard: CreditCard?
    @Published var collateralPositions: [CollateralPosition] = []
    @Published var transactions: [Transaction] = []
    @Published var liquidationWarnings: [LiquidationWarning] = []
    @Published var healthScore: Int = 100

    @Published var isLoading: Bool = false
    @Published var isRefreshing: Bool = false
    @Published var errorMessage: String?
    @Published var showCardDetails: Bool = false
    @Published var cardholderName: String = ""

    // MARK: - Services

    private let rpcService = SolanaRPCService()
    private let priceService = PriceService()
    private var refreshTask: Task<Void, Never>?
    private var autoRefreshTimer: Timer?

    // MARK: - Computed

    var totalCollateralUSD: Double {
        collateralPositions.reduce(0) { $0 + $1.currentUSDValue }
    }

    var availableToBorrow: Double {
        guard let card = creditCard else { return 0 }
        return card.availableCredit
    }

    var utilizationPercent: Double {
        creditCard?.utilizationRate ?? 0
    }

    var hasLiquidationRisk: Bool {
        !liquidationWarnings.isEmpty
    }

    // MARK: - Init

    init(wallet: Wallet? = nil) {
        self.wallet = wallet
    }

    // MARK: - Load Data

    func loadAll() async {
        guard let wallet = wallet else { return }
        isLoading = true
        errorMessage = nil

        async let balanceTask: Void = fetchBalances(address: wallet.address)
        async let txTask: Void = fetchTransactions()

        _ = await (balanceTask, txTask)
        isLoading = false
        startAutoRefresh()
    }

    func refresh() async {
        guard !isRefreshing, let wallet = wallet else { return }
        isRefreshing = true
        await fetchBalances(address: wallet.address)
        isRefreshing = false
    }

    // MARK: - Balance Fetch

    private func fetchBalances(address: String) async {
        do {
            // 1. Fetch native SOL balance
            let solLamports = try await rpcService.fetchSOLBalance(address: address)
            let solToken = TokenBalance(
                mint: SolanaTokenMint.SOL,
                symbol: "SOL",
                name: "Solana",
                decimals: 9,
                rawBalance: UInt64(solLamports * 1_000_000_000),
                usdPrice: 0,
                chain: .solana
            )

            // 2. Fetch SPL token accounts
            var splAccounts = try await rpcService.fetchTokenAccounts(address: address)

            // 3. Map to TokenBalance, filter dust (< $0.01)
            var tokens: [TokenBalance] = [solToken]
            for acct in splAccounts {
                guard acct.uiAmount > 0 else { continue }
                let tb = TokenBalance(
                    mint: acct.mint,
                    symbol: symbolForMint(acct.mint),
                    name: nameForMint(acct.mint),
                    decimals: acct.decimals,
                    rawBalance: acct.amount,
                    usdPrice: 0,
                    chain: .solana
                )
                tokens.append(tb)
            }

            // 4. Enrich with prices
            let enriched = await priceService.enrichTokenBalances(tokens)
            let filtered = enriched.filter { $0.usdValue >= 0.01 }

            walletBalance = WalletBalance(
                solBalance: solLamports,
                tokens: filtered,
                lastUpdated: Date()
            )

            // 5. Update card limit based on current balances
            refreshCreditLimit()

        } catch {
            errorMessage = error.localizedDescription
            // Load mock data for demo/preview
            loadMockData()
        }
    }

    // MARK: - Credit Card

    func applyForCard() {
        guard !walletBalance.tokens.isEmpty else { return }
        let limit = CreditEngine.calculateCreditLimit(from: walletBalance.tokens)
        guard limit >= CreditEngine.Constants.minCreditLimit else {
            errorMessage = "Minimum collateral of \(CreditEngine.Constants.minCollateralUSD.formattedAsCurrency()) required."
            return
        }

        let totalUSD = walletBalance.totalUSDValue
        let card = CreditCard.generate(
            walletAddress: wallet?.address ?? "",
            cardholderName: cardholderName,
            creditLimit: limit,
            collateralLocked: totalUSD * 0.60
        )

        KeychainService.shared.saveCardDetails(pan: card.cardNumber, cvv: card.cvv)
        self.creditCard = card
    }

    private func refreshCreditLimit() {
        guard var card = creditCard else { return }
        let newLimit = CreditEngine.calculateCreditLimit(from: walletBalance.tokens)
        let delta = newLimit - card.creditLimit
        card.creditLimit = newLimit
        card.availableCredit = max(card.availableCredit + delta, 0)

        // Recalculate warnings
        liquidationWarnings = CreditEngine.assessLiquidationRisk(
            positions: collateralPositions,
            currentBalance: card.currentBalance
        )
        healthScore = CreditEngine.healthScore(
            positions: collateralPositions,
            currentBalance: card.currentBalance
        )
        self.creditCard = card
    }

    // MARK: - Collateral

    func lockCollateral(token: TokenBalance, amount: Double) {
        guard token.usdPrice > 0 else { return }
        let position = CollateralPosition.create(
            token: token,
            amountToLock: amount,
            currentUSDPrice: token.usdPrice
        )
        collateralPositions.append(position)
        refreshCreditLimit()
    }

    func unlockCollateral(position: CollateralPosition) {
        guard let card = creditCard else { return }
        let newTotal = collateralPositions
            .filter { $0.id != position.id }
            .reduce(0) { $0 + $1.creditContribution }
        guard newTotal >= card.currentBalance else {
            errorMessage = "Cannot unlock: would exceed safe collateralization. Pay down balance first."
            return
        }
        collateralPositions.removeAll { $0.id == position.id }
        refreshCreditLimit()
    }

    // MARK: - Transactions

    private func fetchTransactions() async {
        // Load mock transactions for now; production would query a card processor API
        try? await Task.sleep(nanoseconds: 500_000_000)
        transactions = Transaction.mockTransactions
    }

    // MARK: - Auto Refresh (30s interval)

    private func startAutoRefresh() {
        autoRefreshTimer?.invalidate()
        autoRefreshTimer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                await self?.refresh()
            }
        }
    }

    func stopAutoRefresh() {
        autoRefreshTimer?.invalidate()
        autoRefreshTimer = nil
    }

    // MARK: - Mock / Demo Data

    func loadMockData() {
        let mockTokens: [TokenBalance] = [
            TokenBalance(mint: SolanaTokenMint.SOL,  symbol: "SOL",  name: "Solana",
                        decimals: 9, rawBalance: 50_000_000_000, usdPrice: 148.50, chain: .solana),
            TokenBalance(mint: SolanaTokenMint.USDC, symbol: "USDC", name: "USD Coin",
                        decimals: 6, rawBalance: 2_500_000_000,  usdPrice: 1.00,   chain: .solana),
            TokenBalance(mint: SolanaTokenMint.mSOL, symbol: "mSOL", name: "Marinade SOL",
                        decimals: 9, rawBalance: 10_000_000_000, usdPrice: 155.20, chain: .solana),
            TokenBalance(mint: SolanaTokenMint.BONK, symbol: "BONK", name: "Bonk",
                        decimals: 5, rawBalance: 50_000_000_000_000, usdPrice: 0.00002145, chain: .solana),
        ]

        walletBalance = WalletBalance(solBalance: 50, tokens: mockTokens, lastUpdated: Date())

        let creditLimit = CreditEngine.calculateCreditLimit(from: mockTokens)
        let collateralUSD = mockTokens.reduce(0) { $0 + ($1.usdValue * 0.6) }

        creditCard = CreditCard.generate(
            walletAddress: wallet?.address ?? "DemoWallet1111111111111111111111",
            cardholderName: cardholderName.isEmpty ? "DEMO USER" : cardholderName,
            creditLimit: creditLimit,
            collateralLocked: collateralUSD
        )

        transactions = Transaction.mockTransactions
    }

    // MARK: - Helpers

    private func symbolForMint(_ mint: String) -> String {
        let map: [String: String] = [
            SolanaTokenMint.SOL:   "SOL",
            SolanaTokenMint.USDC:  "USDC",
            SolanaTokenMint.USDT:  "USDT",
            SolanaTokenMint.mSOL:  "mSOL",
            SolanaTokenMint.stSOL: "stSOL",
            SolanaTokenMint.BONK:  "BONK",
            SolanaTokenMint.RAY:   "RAY",
            SolanaTokenMint.JUP:   "JUP",
            SolanaTokenMint.WIF:   "WIF",
        ]
        return map[mint] ?? String(mint.prefix(6))
    }

    private func nameForMint(_ mint: String) -> String {
        let map: [String: String] = [
            SolanaTokenMint.SOL:   "Solana",
            SolanaTokenMint.USDC:  "USD Coin",
            SolanaTokenMint.USDT:  "Tether",
            SolanaTokenMint.mSOL:  "Marinade SOL",
            SolanaTokenMint.stSOL: "Lido Staked SOL",
            SolanaTokenMint.BONK:  "Bonk",
            SolanaTokenMint.RAY:   "Raydium",
            SolanaTokenMint.JUP:   "Jupiter",
            SolanaTokenMint.WIF:   "dogwifhat",
        ]
        return map[mint] ?? "Unknown Token"
    }
}
