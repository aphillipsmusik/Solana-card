import Foundation

// MARK: - Wallet

struct Wallet: Identifiable, Codable, Equatable {
    let id: UUID
    var address: String
    var displayName: String
    var connectionType: ConnectionType
    var connectedAt: Date
    var isActive: Bool

    enum ConnectionType: String, Codable, CaseIterable {
        case phantom = "Phantom"
        case solflare = "Solflare"
        case manual = "Manual"
        case backpack = "Backpack"

        var iconName: String {
            switch self {
            case .phantom:  return "phantom_icon"
            case .solflare: return "solflare_icon"
            case .backpack: return "backpack_icon"
            case .manual:   return "key.fill"
            }
        }

        var deepLinkScheme: String? {
            switch self {
            case .phantom:  return "phantom"
            case .solflare: return "solflare"
            case .backpack: return "backpack"
            case .manual:   return nil
            }
        }
    }

    var truncatedAddress: String {
        guard address.count > 8 else { return address }
        return "\(address.prefix(4))...\(address.suffix(4))"
    }

    init(
        id: UUID = UUID(),
        address: String,
        displayName: String = "",
        connectionType: ConnectionType = .manual,
        connectedAt: Date = Date(),
        isActive: Bool = true
    ) {
        self.id = id
        self.address = address
        self.displayName = displayName.isEmpty ? "\(connectionType.rawValue) Wallet" : displayName
        self.connectionType = connectionType
        self.connectedAt = connectedAt
        self.isActive = isActive
    }
}

// MARK: - WalletBalance

struct WalletBalance {
    var solBalance: Double
    var tokens: [TokenBalance]
    var lastUpdated: Date

    var totalUSDValue: Double {
        tokens.reduce(0) { $0 + $1.usdValue }
    }

    static let empty = WalletBalance(solBalance: 0, tokens: [], lastUpdated: .distantPast)
}

// MARK: - TokenBalance

struct TokenBalance: Identifiable {
    let id: UUID = UUID()
    var mint: String
    var symbol: String
    var name: String
    var decimals: Int
    var rawBalance: UInt64
    var usdPrice: Double
    var logoURL: URL?
    var chain: Chain

    enum Chain: String, Codable {
        case solana = "Solana"
        case ethereum = "Ethereum"
        case bitcoin = "Bitcoin"
    }

    var balance: Double {
        Double(rawBalance) / pow(10.0, Double(decimals))
    }

    var usdValue: Double {
        balance * usdPrice
    }

    var formattedBalance: String {
        if balance >= 1_000_000 {
            return String(format: "%.2fM", balance / 1_000_000)
        } else if balance >= 1_000 {
            return String(format: "%.2fK", balance / 1_000)
        } else if balance >= 1 {
            return String(format: "%.4f", balance)
        } else {
            return String(format: "%.6f", balance)
        }
    }

    var formattedUSDValue: String {
        usdValue.formattedAsCurrency()
    }
}

// MARK: - Known Token Mints (Solana)

enum SolanaTokenMint {
    static let SOL   = "So11111111111111111111111111111111111111112"
    static let USDC  = "EPjFWdd5AufqSSqeM2qN1xzybapC8G4wEGGkZwyTDt1v"
    static let USDT  = "Es9vMFrzaCERmJfrF4H2FYD4KCoNkY11McCe8BenwNYB"
    static let mSOL  = "mSoLzYCxHdYgdzU16g5QSh3i5K3z3KZK7ytfqcJm7So"
    static let stSOL = "7dHbWXmci3dT8UFYWYZweBLXgycu7Y3iL6trKn1Y7ARj"
    static let BONK  = "DezXAZ8z7PnrnRJjz3wXBoRgixCa6xjnB7YaB1pPB263"
    static let RAY   = "4k3Dyjzvzp8eMZWUXbBCjEvwSkkk59S5iCNLY3QrkX6R"
    static let JUP   = "JUPyiwrYJFskUPiHa7hkeR8VUtAeFoSYbKedZNsDvCN"
    static let WIF   = "EKpQGSJtjMFqKZ9KQanSqYXRcF8fBopzLHYxdM65zcjm"
}
