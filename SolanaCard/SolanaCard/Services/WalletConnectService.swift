import Foundation

// MARK: - WalletConnectService
// Handles wallet connections via deep links (Phantom, Solflare, Backpack)
// and manual address entry. Manages connect/disconnect lifecycle.

@MainActor
final class WalletConnectService: ObservableObject {

    @Published var connectedWallet: Wallet?
    @Published var connectionState: ConnectionState = .disconnected
    @Published var pendingConnection: PendingConnection?

    private let solanaRPC = SolanaRPCService()
    private let storageKey = "connected_wallet"

    enum ConnectionState {
        case disconnected
        case connecting
        case connected
        case error(String)

        var isConnecting: Bool { if case .connecting = self { return true }; return false }
        var isConnected: Bool  { if case .connected = self { return true }; return false }
    }

    struct PendingConnection {
        let type: Wallet.ConnectionType
        let deepLinkURL: URL
    }

    // MARK: - Init

    init() {
        restoreSession()
    }

    // MARK: - Connect via Deep Link (Phantom/Solflare/Backpack)

    func initiateDeepLinkConnect(type: Wallet.ConnectionType) -> URL? {
        guard let scheme = type.deepLinkScheme else { return nil }

        // Build callback URL for this app
        let appScheme = "solanacard"
        let callbackURL = "\(appScheme)://wallet/connect"

        let urlString: String
        switch type {
        case .phantom:
            // Phantom connect deep link
            let params = [
                "app_url": "https://solanacard.app",
                "dapp_encryption_public_key": generateEphemeralPublicKey(),
                "redirect_link": callbackURL,
                "cluster": "mainnet-beta"
            ].map { "\($0.key)=\($0.value)" }
             .joined(separator: "&")
            urlString = "\(scheme)://ul/v1/connect?\(params)"

        case .solflare:
            let params = "ref=\(callbackURL.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
            urlString = "\(scheme)://onboard/connect?\(params)"

        case .backpack:
            urlString = "\(scheme)://connect?redirect=\(callbackURL)"

        case .manual:
            return nil
        }

        return URL(string: urlString)
    }

    // MARK: - Connect Manually (address entry)

    func connectManual(address: String) async throws {
        connectionState = .connecting

        guard isValidSolanaAddress(address) else {
            connectionState = .error("Invalid Solana address.")
            throw ConnectError.invalidAddress
        }

        // Verify address exists on-chain by fetching balance
        do {
            _ = try await solanaRPC.fetchSOLBalance(address: address)
        } catch {
            // Proceed anyway — address might be a new account (zero balance)
        }

        let wallet = Wallet(
            address: address,
            displayName: "Manual Wallet",
            connectionType: .manual
        )

        await MainActor.run {
            self.connectedWallet = wallet
            self.connectionState = .connected
        }
        saveSession(wallet)
    }

    // MARK: - Handle Deep Link Callback

    func handleCallback(url: URL) {
        guard url.scheme == "solanacard",
              url.host == "wallet",
              url.path == "/connect" else { return }

        // Parse wallet address from callback parameters
        let components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        guard let address = components?.queryItems?.first(where: { $0.name == "phantom_encryption_public_key" || $0.name == "public_key" })?.value else {
            connectionState = .error("Failed to retrieve wallet address from deep link.")
            return
        }

        let type: Wallet.ConnectionType
        if url.absoluteString.contains("phantom") {
            type = .phantom
        } else if url.absoluteString.contains("solflare") {
            type = .solflare
        } else {
            type = .backpack
        }

        let wallet = Wallet(address: address, connectionType: type)
        connectedWallet = wallet
        connectionState = .connected
        saveSession(wallet)
    }

    // MARK: - Disconnect

    func disconnect() {
        connectedWallet = nil
        connectionState = .disconnected
        UserDefaults.standard.removeObject(forKey: storageKey)
    }

    // MARK: - Session Persistence

    private func saveSession(_ wallet: Wallet) {
        if let data = try? JSONEncoder().encode(wallet) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private func restoreSession() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let wallet = try? JSONDecoder().decode(Wallet.self, from: data) else { return }
        connectedWallet = wallet
        connectionState = .connected
    }

    // MARK: - Validation

    func isValidSolanaAddress(_ address: String) -> Bool {
        // Solana addresses are base58-encoded 32-byte public keys (32–44 chars)
        let base58Chars = CharacterSet(charactersIn: "123456789ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz")
        return address.count >= 32
            && address.count <= 44
            && address.unicodeScalars.allSatisfy { base58Chars.contains($0) }
    }

    // MARK: - Helpers

    private func generateEphemeralPublicKey() -> String {
        // In production, generate a real X25519 key pair for Phantom's encryption protocol
        // For demo, return a placeholder
        return "demo_ephem_key_\(UUID().uuidString.prefix(8))"
    }

    // MARK: - Errors

    enum ConnectError: LocalizedError {
        case invalidAddress
        case connectionFailed(String)
        case walletNotInstalled

        var errorDescription: String? {
            switch self {
            case .invalidAddress:           return "Invalid Solana address format."
            case .connectionFailed(let m):  return "Connection failed: \(m)"
            case .walletNotInstalled:       return "Wallet app not installed."
            }
        }
    }
}
