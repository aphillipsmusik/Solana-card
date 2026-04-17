import Foundation

// MARK: - SolanaRPCService
// Queries the Solana JSON-RPC API to fetch SOL and SPL token balances.

final class SolanaRPCService {

    // MARK: - Endpoints

    private let rpcEndpoints = [
        "https://api.mainnet-beta.solana.com",
        "https://solana-api.projectserum.com",
        "https://rpc.ankr.com/solana"
    ]

    private var currentEndpointIndex = 0
    private var rpcURL: URL { URL(string: rpcEndpoints[currentEndpointIndex])! }

    private let session: URLSession = {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 15
        config.timeoutIntervalForResource = 30
        return URLSession(configuration: config)
    }()

    // MARK: - Public API

    /// Fetch native SOL balance in lamports, then convert to SOL.
    func fetchSOLBalance(address: String) async throws -> Double {
        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": 1,
            "method": "getBalance",
            "params": [address, ["commitment": "confirmed"]]
        ]
        let response: RPCResponse<BalanceResult> = try await sendRPC(payload)
        let lamports = response.result.value
        return Double(lamports) / 1_000_000_000  // 1 SOL = 10^9 lamports
    }

    /// Fetch all SPL token accounts for a wallet.
    func fetchTokenAccounts(address: String) async throws -> [SPLTokenAccount] {
        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": 2,
            "method": "getTokenAccountsByOwner",
            "params": [
                address,
                ["programId": "TokenkegQfeZyiNwAJbNbGKPFXCWuBvf9Ss623VQ5DA"],
                ["encoding": "jsonParsed", "commitment": "confirmed"]
            ]
        ]
        let response: RPCResponse<TokenAccountsResult> = try await sendRPC(payload)
        return response.result.value.map { account in
            let info = account.account.data.parsed.info
            return SPLTokenAccount(
                mint: info.mint,
                owner: info.owner,
                amount: UInt64(info.tokenAmount.amount) ?? 0,
                decimals: info.tokenAmount.decimals,
                uiAmount: info.tokenAmount.uiAmount ?? 0
            )
        }
    }

    /// Fetch recent transaction signatures for address.
    func fetchRecentSignatures(address: String, limit: Int = 20) async throws -> [String] {
        let payload: [String: Any] = [
            "jsonrpc": "2.0",
            "id": 3,
            "method": "getSignaturesForAddress",
            "params": [address, ["limit": limit, "commitment": "confirmed"]]
        ]
        let response: RPCResponse<[SignatureInfo]> = try await sendRPC(payload)
        return response.result.map(\.signature)
    }

    // MARK: - Private RPC Transport

    private func sendRPC<T: Decodable>(_ payload: [String: Any]) async throws -> T {
        var request = URLRequest(url: rpcURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw RPCError.httpError
        }

        // Check for JSON-RPC error
        if let errorCheck = try? JSONDecoder().decode(RPCErrorResponse.self, from: data),
           errorCheck.error != nil {
            throw RPCError.rpcError(errorCheck.error?.message ?? "Unknown RPC error")
        }

        return try JSONDecoder().decode(T.self, from: data)
    }

    // MARK: - Errors

    enum RPCError: LocalizedError {
        case httpError
        case rpcError(String)
        case invalidAddress
        case networkUnavailable

        var errorDescription: String? {
            switch self {
            case .httpError:           return "Network request failed."
            case .rpcError(let msg):   return "RPC Error: \(msg)"
            case .invalidAddress:      return "Invalid Solana address."
            case .networkUnavailable:  return "No internet connection."
            }
        }
    }
}

// MARK: - RPC Response Models

private struct RPCResponse<T: Decodable>: Decodable {
    let jsonrpc: String
    let id: Int
    let result: T
}

private struct RPCErrorResponse: Decodable {
    struct RPCErr: Decodable {
        let code: Int
        let message: String
    }
    let error: RPCErr?
}

private struct BalanceResult: Decodable {
    let value: UInt64
}

private struct TokenAccountsResult: Decodable {
    let value: [TokenAccountEntry]
}

private struct TokenAccountEntry: Decodable {
    let account: AccountData
}

private struct AccountData: Decodable {
    let data: ParsedAccountData
}

private struct ParsedAccountData: Decodable {
    let parsed: ParsedInfo
}

private struct ParsedInfo: Decodable {
    let info: TokenInfo
}

private struct TokenInfo: Decodable {
    let mint: String
    let owner: String
    let tokenAmount: TokenAmount
}

private struct TokenAmount: Decodable {
    let amount: String
    let decimals: Int
    let uiAmount: Double?
}

private struct SignatureInfo: Decodable {
    let signature: String
    let blockTime: Int?
    let err: AnyCodable?
}

// MARK: - SPLTokenAccount

struct SPLTokenAccount {
    let mint: String
    let owner: String
    let amount: UInt64
    let decimals: Int
    let uiAmount: Double
}

// MARK: - AnyCodable helper

private struct AnyCodable: Codable {
    init(from decoder: Decoder) throws { _ = try? decoder.singleValueContainer() }
    func encode(to encoder: Encoder) throws {}
}
