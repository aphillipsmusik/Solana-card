import Foundation

// MARK: - CreditCard

struct CreditCard: Identifiable, Codable {
    let id: UUID
    var cardNumber: String          // 16-digit PAN (masked in UI)
    var expiryMonth: Int
    var expiryYear: Int
    var cvv: String                 // stored encrypted
    var cardholderName: String
    var network: CardNetwork
    var status: CardStatus
    var creditLimit: Double
    var availableCredit: Double
    var currentBalance: Double
    var minimumPayment: Double
    var apr: Double
    var statementDate: Date?
    var paymentDueDate: Date?
    var collateralLocked: Double    // USD value of locked collateral
    var createdAt: Date

    enum CardNetwork: String, Codable {
        case visa = "Visa"
        case mastercard = "Mastercard"

        var prefix: String {
            switch self {
            case .visa: return "4"
            case .mastercard: return "5"
            }
        }
    }

    enum CardStatus: String, Codable {
        case active = "Active"
        case frozen = "Frozen"
        case pendingActivation = "Pending Activation"
        case suspended = "Suspended"
        case closed = "Closed"

        var isUsable: Bool {
            self == .active
        }
    }

    var maskedNumber: String {
        let last4 = String(cardNumber.suffix(4))
        return "**** **** **** \(last4)"
    }

    var formattedNumber: String {
        let digits = cardNumber.filter(\.isNumber)
        guard digits.count == 16 else { return cardNumber }
        return [
            String(digits.prefix(4)),
            String(digits.dropFirst(4).prefix(4)),
            String(digits.dropFirst(8).prefix(4)),
            String(digits.dropFirst(12))
        ].joined(separator: " ")
    }

    var formattedExpiry: String {
        String(format: "%02d/%02d", expiryMonth, expiryYear % 100)
    }

    var utilizationRate: Double {
        guard creditLimit > 0 else { return 0 }
        return (currentBalance / creditLimit) * 100
    }

    var collateralizationRatio: Double {
        guard currentBalance > 0 else { return Double.infinity }
        return (collateralLocked / currentBalance) * 100
    }

    var formattedCreditLimit: String { creditLimit.formattedAsCurrency() }
    var formattedAvailableCredit: String { availableCredit.formattedAsCurrency() }
    var formattedCurrentBalance: String { currentBalance.formattedAsCurrency() }
    var formattedAPR: String { String(format: "%.2f%%", apr) }

    static func generate(
        walletAddress: String,
        cardholderName: String,
        creditLimit: Double,
        collateralLocked: Double
    ) -> CreditCard {
        // Deterministic card number from wallet (demo — never do real PAN this way)
        let seed = abs(walletAddress.hashValue)
        var rng = SeededRNG(seed: UInt64(seed))
        let last15 = (0..<15).map { _ in String(rng.next() % 10) }.joined()
        let pan = "4" + last15   // Visa prefix

        // Expiry: 3 years from now
        let calendar = Calendar.current
        let now = Date()
        let expiry = calendar.date(byAdding: .year, value: 3, to: now)!
        let expiryComponents = calendar.dateComponents([.month, .year], from: expiry)

        let cvvDigits = (0..<3).map { _ in String(rng.next() % 10) }.joined()

        return CreditCard(
            id: UUID(),
            cardNumber: pan,
            expiryMonth: expiryComponents.month ?? 12,
            expiryYear: expiryComponents.year ?? 2027,
            cvv: cvvDigits,
            cardholderName: cardholderName.isEmpty ? "CARD HOLDER" : cardholderName.uppercased(),
            network: .visa,
            status: .active,
            creditLimit: creditLimit,
            availableCredit: creditLimit,
            currentBalance: 0,
            minimumPayment: 0,
            apr: CreditEngine.calculateAPR(
                creditLimit: creditLimit,
                collateralLocked: collateralLocked
            ),
            statementDate: nil,
            paymentDueDate: nil,
            collateralLocked: collateralLocked,
            createdAt: now
        )
    }
}

// MARK: - Seeded RNG (deterministic, for card generation demo)

private struct SeededRNG {
    var state: UInt64

    init(seed: UInt64) {
        self.state = seed == 0 ? 6364136223846793005 : seed
    }

    mutating func next() -> Int {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        return Int(state >> 33) % 10
    }
}
