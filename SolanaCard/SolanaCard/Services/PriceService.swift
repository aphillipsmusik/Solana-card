import Foundation

// MARK: - PriceService
// Fetches token prices from CoinGecko's public API and maps Solana mint addresses
// to pricing data. Falls back to cached prices if network is unavailable.

final class PriceService {

    private let baseURL = "https://api.coingecko.com/api/v3"

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 10
        return URLSession(configuration: config)
    }()

    // In-memory price cache keyed by CoinGecko ID
    private var priceCache: [String: PriceData] = [:]

    // MARK: - Mint → CoinGecko ID mapping

    private let mintToCoingeckoID: [String: String] = [
        SolanaTokenMint.SOL:   "solana",
        SolanaTokenMint.USDC:  "usd-coin",
        SolanaTokenMint.USDT:  "tether",
        SolanaTokenMint.mSOL:  "msol",
        SolanaTokenMint.stSOL: "lido-staked-sol",
        SolanaTokenMint.BONK:  "bonk",
        SolanaTokenMint.RAY:   "raydium",
        SolanaTokenMint.JUP:   "jupiter-exchange-solana",
        SolanaTokenMint.WIF:   "dogwifcoin",
    ]

    // Symbol → CoinGecko ID fallback
    private let symbolToCoingeckoID: [String: String] = [
        "SOL":   "solana",
        "ETH":   "ethereum",
        "BTC":   "bitcoin",
        "USDC":  "usd-coin",
        "USDT":  "tether",
        "MSOL":  "msol",
        "STSOL": "lido-staked-sol",
        "BONK":  "bonk",
        "RAY":   "raydium",
        "JUP":   "jupiter-exchange-solana",
        "WIF":   "dogwifcoin",
        "ORCA":  "orca",
    ]

    // MARK: - Fetch Prices

    /// Fetch USD prices for an array of CoinGecko IDs in bulk.
    func fetchPrices(for coinIDs: [String]) async throws -> [String: PriceData] {
        guard !coinIDs.isEmpty else { return [:] }

        let ids = coinIDs.joined(separator: ",")
        let urlString = "\(baseURL)/simple/price?ids=\(ids)&vs_currencies=usd&include_24hr_change=true&include_market_cap=true"

        guard let url = URL(string: urlString) else { throw PriceError.invalidURL }

        let (data, _) = try await session.data(from: url)
        let decoded = try JSONDecoder().decode([String: RawPriceEntry].self, from: data)

        var result: [String: PriceData] = [:]
        for (coinID, entry) in decoded {
            let priceData = PriceData(
                coinID: coinID,
                usdPrice: entry.usd,
                change24h: entry.usd_24h_change ?? 0,
                marketCap: entry.usd_market_cap ?? 0,
                fetchedAt: Date()
            )
            result[coinID] = priceData
            priceCache[coinID] = priceData
        }
        return result
    }

    /// Resolve USD price for a single token by mint or symbol.
    func price(forMint mint: String, symbol: String) async -> Double {
        let coinID = mintToCoingeckoID[mint]
            ?? symbolToCoingeckoID[symbol.uppercased()]

        // Return stablecoin prices immediately
        if ["USDC", "USDT", "DAI", "BUSD", "PYUSD"].contains(symbol.uppercased()) {
            return 1.0
        }

        if let id = coinID {
            if let cached = priceCache[id], cached.isRecent {
                return cached.usdPrice
            }
            if let fetched = try? await fetchPrices(for: [id]),
               let data = fetched[id] {
                return data.usdPrice
            }
        }
        return 0.0
    }

    /// Batch resolve prices for a list of tokens.
    func enrichTokenBalances(_ tokens: [TokenBalance]) async -> [TokenBalance] {
        var updatedTokens = tokens
        let coinIDs = tokens.compactMap { token -> String? in
            mintToCoingeckoID[token.mint] ?? symbolToCoingeckoID[token.symbol.uppercased()]
        }

        let prices = (try? await fetchPrices(for: coinIDs)) ?? [:]

        for i in updatedTokens.indices {
            let token = updatedTokens[i]
            // Stablecoins
            if ["USDC", "USDT", "DAI"].contains(token.symbol.uppercased()) {
                updatedTokens[i] = TokenBalance(
                    mint: token.mint, symbol: token.symbol, name: token.name,
                    decimals: token.decimals, rawBalance: token.rawBalance,
                    usdPrice: 1.0, logoURL: token.logoURL, chain: token.chain
                )
                continue
            }
            let coinID = mintToCoingeckoID[token.mint]
                ?? symbolToCoingeckoID[token.symbol.uppercased()]
            if let id = coinID, let priceData = prices[id] {
                updatedTokens[i] = TokenBalance(
                    mint: token.mint, symbol: token.symbol, name: token.name,
                    decimals: token.decimals, rawBalance: token.rawBalance,
                    usdPrice: priceData.usdPrice, logoURL: token.logoURL, chain: token.chain
                )
            }
        }
        return updatedTokens
    }

    // MARK: - CoinGecko ID helpers

    func coingeckoID(for mint: String, symbol: String) -> String? {
        mintToCoingeckoID[mint] ?? symbolToCoingeckoID[symbol.uppercased()]
    }

    // MARK: - Errors

    enum PriceError: LocalizedError {
        case invalidURL
        case decodingFailed
        case networkError(Error)

        var errorDescription: String? {
            switch self {
            case .invalidURL:        return "Invalid price API URL."
            case .decodingFailed:    return "Failed to decode price data."
            case .networkError(let e): return "Network error: \(e.localizedDescription)"
            }
        }
    }
}

// MARK: - Price Models

struct PriceData {
    let coinID: String
    let usdPrice: Double
    let change24h: Double
    let marketCap: Double
    let fetchedAt: Date

    var isRecent: Bool {
        Date().timeIntervalSince(fetchedAt) < 60  // 60-second cache
    }

    var change24hFormatted: String {
        let prefix = change24h >= 0 ? "+" : ""
        return "\(prefix)\(String(format: "%.2f", change24h))%"
    }

    var isPositiveChange: Bool { change24h >= 0 }
}

private struct RawPriceEntry: Decodable {
    let usd: Double
    let usd_24h_change: Double?
    let usd_market_cap: Double?
}
