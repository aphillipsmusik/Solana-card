import Foundation
import SwiftUI

// MARK: - OnboardingViewModel

@MainActor
final class OnboardingViewModel: ObservableObject {

    @Published var currentStep: Step = .welcome
    @Published var manualAddress: String = ""
    @Published var cardholderName: String = ""
    @Published var isConnecting: Bool = false
    @Published var errorMessage: String?
    @Published var connectedWallet: Wallet?
    @Published var estimatedLimit: Double = 0

    let walletService: WalletConnectService
    private let rpcService = SolanaRPCService()
    private let priceService = PriceService()

    enum Step: Int, CaseIterable {
        case welcome
        case connectWallet
        case estimateLImit
        case cardSetup
        case success
    }

    init(walletService: WalletConnectService) {
        self.walletService = walletService
    }

    // MARK: - Navigation

    func advance() {
        guard let next = Step(rawValue: currentStep.rawValue + 1) else { return }
        withAnimation(.easeInOut(duration: 0.35)) {
            currentStep = next
        }
    }

    func back() {
        guard currentStep.rawValue > 0 else { return }
        let prev = Step(rawValue: currentStep.rawValue - 1)!
        withAnimation(.easeInOut(duration: 0.35)) {
            currentStep = prev
        }
    }

    // MARK: - Manual Connect

    func connectManual() async {
        let addr = manualAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !addr.isEmpty else {
            errorMessage = "Please enter a wallet address."
            return
        }
        guard walletService.isValidSolanaAddress(addr) else {
            errorMessage = "Invalid Solana address. Must be 32–44 base58 characters."
            return
        }

        isConnecting = true
        errorMessage = nil

        do {
            try await walletService.connectManual(address: addr)
            connectedWallet = walletService.connectedWallet
            await estimateCreditLimit(address: addr)
            advance()
        } catch {
            errorMessage = error.localizedDescription
        }
        isConnecting = false
    }

    // MARK: - Deep Link Connect

    func connectViaDeepLink(type: Wallet.ConnectionType) {
        guard let url = walletService.initiateDeepLinkConnect(type: type) else {
            errorMessage = "Deep link not supported for this wallet."
            return
        }
        // For demo, we simulate a successful connection
        // In production: open(url) and wait for callback via SceneDelegate
        simulateDeepLinkConnect(type: type)
    }

    private func simulateDeepLinkConnect(type: Wallet.ConnectionType) {
        isConnecting = true
        // Simulate connection delay
        Task {
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            let demoAddress = "7EcDhSYGxXyscszYEp35KHN8vvw3svAuLKTzXwCFLtV"
            try? await walletService.connectManual(address: demoAddress)
            connectedWallet = walletService.connectedWallet
            await estimateCreditLimit(address: demoAddress)
            isConnecting = false
            advance()
        }
    }

    // MARK: - Estimate Limit

    private func estimateCreditLimit(address: String) async {
        do {
            let solBalance = try await rpcService.fetchSOLBalance(address: address)
            let solToken = TokenBalance(
                mint: SolanaTokenMint.SOL,
                symbol: "SOL",
                name: "Solana",
                decimals: 9,
                rawBalance: UInt64(solBalance * 1_000_000_000),
                usdPrice: 0,
                chain: .solana
            )
            let enriched = await priceService.enrichTokenBalances([solToken])
            estimatedLimit = CreditEngine.calculateCreditLimit(from: enriched)
        } catch {
            // Use a demo estimate
            estimatedLimit = 3_250.00
        }
    }

    // MARK: - Validation

    var isManualAddressValid: Bool {
        walletService.isValidSolanaAddress(
            manualAddress.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    var isCardholderNameValid: Bool {
        cardholderName.trimmingCharacters(in: .whitespacesAndNewlines).count >= 2
    }
}
