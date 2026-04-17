import Foundation

// MARK: - Transaction

struct Transaction: Identifiable, Codable {
    let id: UUID
    var type: TransactionType
    var amount: Double              // USD amount
    var merchant: String
    var category: Category
    var status: Status
    var date: Date
    var reference: String
    var networkFee: Double?         // on-chain fee if applicable
    var note: String?

    enum TransactionType: String, Codable {
        case purchase = "Purchase"
        case refund = "Refund"
        case payment = "Payment"
        case collateralLock = "Collateral Locked"
        case collateralUnlock = "Collateral Released"
        case cashAdvance = "Cash Advance"
        case fee = "Fee"
        case interest = "Interest"
    }

    enum Category: String, Codable, CaseIterable {
        case food = "Food & Dining"
        case travel = "Travel"
        case shopping = "Shopping"
        case entertainment = "Entertainment"
        case health = "Health"
        case utilities = "Utilities"
        case crypto = "Crypto"
        case transfer = "Transfer"
        case other = "Other"

        var systemImage: String {
            switch self {
            case .food:          return "fork.knife"
            case .travel:        return "airplane"
            case .shopping:      return "bag.fill"
            case .entertainment: return "tv.fill"
            case .health:        return "heart.fill"
            case .utilities:     return "bolt.fill"
            case .crypto:        return "bitcoinsign.circle.fill"
            case .transfer:      return "arrow.left.arrow.right"
            case .other:         return "ellipsis.circle.fill"
            }
        }
    }

    enum Status: String, Codable {
        case pending = "Pending"
        case completed = "Completed"
        case failed = "Failed"
        case reversed = "Reversed"
    }

    var isDebit: Bool {
        switch type {
        case .purchase, .cashAdvance, .fee, .interest, .collateralLock:
            return true
        case .refund, .payment, .collateralUnlock:
            return false
        }
    }

    var formattedAmount: String {
        let prefix = isDebit ? "-" : "+"
        return "\(prefix)\(amount.formattedAsCurrency())"
    }

    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    var relativeDate: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: date, relativeTo: Date())
    }
}

// MARK: - Mock Transactions

extension Transaction {
    static var mockTransactions: [Transaction] {
        let now = Date()
        let cal = Calendar.current
        return [
            Transaction(id: UUID(), type: .purchase, amount: 45.20, merchant: "Whole Foods Market",
                       category: .food, status: .completed,
                       date: cal.date(byAdding: .hour, value: -2, to: now)!,
                       reference: "TXN001"),
            Transaction(id: UUID(), type: .purchase, amount: 120.00, merchant: "Amazon",
                       category: .shopping, status: .completed,
                       date: cal.date(byAdding: .day, value: -1, to: now)!,
                       reference: "TXN002"),
            Transaction(id: UUID(), type: .purchase, amount: 8.50, merchant: "Starbucks",
                       category: .food, status: .completed,
                       date: cal.date(byAdding: .day, value: -2, to: now)!,
                       reference: "TXN003"),
            Transaction(id: UUID(), type: .payment, amount: 200.00, merchant: "Payment Received",
                       category: .transfer, status: .completed,
                       date: cal.date(byAdding: .day, value: -3, to: now)!,
                       reference: "PAY001"),
            Transaction(id: UUID(), type: .purchase, amount: 350.00, merchant: "Delta Airlines",
                       category: .travel, status: .completed,
                       date: cal.date(byAdding: .day, value: -5, to: now)!,
                       reference: "TXN004"),
            Transaction(id: UUID(), type: .collateralLock, amount: 1000.00, merchant: "SOL Collateral",
                       category: .crypto, status: .completed,
                       date: cal.date(byAdding: .day, value: -7, to: now)!,
                       reference: "COL001", networkFee: 0.000005),
            Transaction(id: UUID(), type: .purchase, amount: 29.99, merchant: "Netflix",
                       category: .entertainment, status: .pending,
                       date: cal.date(byAdding: .minute, value: -30, to: now)!,
                       reference: "TXN005"),
        ]
    }
}
