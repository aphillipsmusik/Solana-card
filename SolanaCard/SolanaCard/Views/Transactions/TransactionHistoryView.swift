import SwiftUI

// MARK: - TransactionHistoryView

struct TransactionHistoryView: View {
    let transactions: [Transaction]
    @State private var selectedFilter: FilterOption = .all
    @State private var searchText: String = ""

    enum FilterOption: String, CaseIterable {
        case all      = "All"
        case pending  = "Pending"
        case purchases = "Purchases"
        case payments  = "Payments"
        case crypto    = "Crypto"
    }

    private var filtered: [Transaction] {
        var result = transactions

        // Search
        if !searchText.isEmpty {
            result = result.filter {
                $0.merchant.localizedCaseInsensitiveContains(searchText) ||
                $0.category.rawValue.localizedCaseInsensitiveContains(searchText)
            }
        }

        // Filter
        switch selectedFilter {
        case .all:      break
        case .pending:  result = result.filter { $0.status == .pending }
        case .purchases: result = result.filter { $0.type == .purchase }
        case .payments:  result = result.filter { $0.type == .payment }
        case .crypto:    result = result.filter { $0.type == .collateralLock || $0.type == .collateralUnlock }
        }

        return result.sorted(by: { $0.date > $1.date })
    }

    private var groupedTransactions: [(String, [Transaction])] {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none

        let calendar = Calendar.current
        var groups: [String: [Transaction]] = [:]

        for tx in filtered {
            let key: String
            if calendar.isDateInToday(tx.date) {
                key = "Today"
            } else if calendar.isDateInYesterday(tx.date) {
                key = "Yesterday"
            } else {
                key = formatter.string(from: tx.date)
            }
            groups[key, default: []].append(tx)
        }

        return groups
            .map { ($0.key, $0.value.sorted(by: { $0.date > $1.date })) }
            .sorted(by: { $0.1.first?.date ?? .distantPast > $1.1.first?.date ?? .distantPast })
    }

    // Monthly totals
    private var monthlySpend: Double {
        let calendar = Calendar.current
        let now = Date()
        return transactions
            .filter { tx in
                tx.isDebit && tx.status == .completed &&
                calendar.isDate(tx.date, equalTo: now, toGranularity: .month)
            }
            .reduce(0) { $0 + $1.amount }
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(spacing: 16) {
                // Header
                VStack(alignment: .leading, spacing: 6) {
                    Text("Activity")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.white)
                    Text("This month: \(monthlySpend.formattedAsCurrency()) spent")
                        .font(.system(size: 14))
                        .foregroundColor(.secondaryText)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 20)
                .padding(.top, 16)

                // Search
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.secondaryText)
                    TextField("Search transactions", text: $searchText)
                        .foregroundColor(.white)
                        .font(.system(size: 14))
                }
                .padding(12)
                .background(Color.white.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .padding(.horizontal, 20)

                // Filter chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(FilterOption.allCases, id: \.self) { filter in
                            Button(action: { withAnimation { selectedFilter = filter } }) {
                                Text(filter.rawValue)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundColor(selectedFilter == filter ? .black : .white)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(
                                        selectedFilter == filter
                                            ? Color.white
                                            : Color.white.opacity(0.1)
                                    )
                                    .clipShape(Capsule())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }

                // Transaction list
                if filtered.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 32))
                            .foregroundColor(.secondaryText)
                        Text("No transactions found")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.secondaryText)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 60)
                } else {
                    ForEach(groupedTransactions, id: \.0) { (sectionTitle, txs) in
                        VStack(alignment: .leading, spacing: 8) {
                            Text(sectionTitle)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundColor(.secondaryText)
                                .padding(.horizontal, 20)

                            ForEach(txs) { tx in
                                TransactionRow(transaction: tx)
                                    .padding(.horizontal, 20)
                            }
                        }
                    }
                }

                Spacer(minLength: 90)
            }
        }
    }
}

// MARK: - TransactionRow

struct TransactionRow: View {
    let transaction: Transaction
    @State private var showDetail = false

    var body: some View {
        Button(action: { showDetail.toggle() }) {
            HStack(spacing: 12) {
                // Category icon
                ZStack {
                    RoundedRectangle(cornerRadius: 10)
                        .fill(iconColor.opacity(0.15))
                        .frame(width: 42, height: 42)
                    Image(systemName: transaction.category.systemImage)
                        .font(.system(size: 16))
                        .foregroundColor(iconColor)
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(transaction.merchant)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    HStack(spacing: 4) {
                        if transaction.status == .pending {
                            Text("Pending")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.warningOrange)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.warningOrange.opacity(0.15))
                                .clipShape(Capsule())
                        }
                        Text(transaction.relativeDate)
                            .font(.system(size: 11))
                            .foregroundColor(.secondaryText)
                    }
                }

                Spacer()

                VStack(alignment: .trailing, spacing: 2) {
                    Text(transaction.formattedAmount)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(transaction.isDebit ? .white : .accentGreen)
                    Text(transaction.category.rawValue)
                        .font(.system(size: 10))
                        .foregroundColor(.secondaryText)
                        .lineLimit(1)
                }
            }
            .padding(12)
            .glassCard()
        }
        .buttonStyle(.plain)
        .sheet(isPresented: $showDetail) {
            TransactionDetailView(transaction: transaction)
        }
    }

    private var iconColor: Color {
        if !transaction.isDebit { return .accentGreen }
        switch transaction.category {
        case .food:          return Color(red: 0.95, green: 0.50, blue: 0.20)
        case .travel:        return Color(red: 0.20, green: 0.60, blue: 0.95)
        case .shopping:      return Color(red: 0.85, green: 0.30, blue: 0.80)
        case .entertainment: return Color(red: 0.95, green: 0.75, blue: 0.10)
        case .crypto:        return Color.accentPurple
        default:             return Color.secondaryText
        }
    }
}

// MARK: - TransactionDetailView

struct TransactionDetailView: View {
    let transaction: Transaction
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            LinearGradient.darkGradient.ignoresSafeArea()
            VStack(spacing: 24) {
                Capsule()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 40, height: 4)
                    .padding(.top, 12)

                // Amount
                VStack(spacing: 6) {
                    Text(transaction.formattedAmount)
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundColor(transaction.isDebit ? .white : .accentGreen)
                    Text(transaction.merchant)
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.secondaryText)
                }

                // Status badge
                Text(transaction.status.rawValue.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(statusColor)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(statusColor.opacity(0.15))
                    .clipShape(Capsule())

                // Details
                VStack(spacing: 0) {
                    detailRow("Type", transaction.type.rawValue)
                    Divider().background(Color.white.opacity(0.06))
                    detailRow("Category", transaction.category.rawValue)
                    Divider().background(Color.white.opacity(0.06))
                    detailRow("Date", transaction.formattedDate)
                    Divider().background(Color.white.opacity(0.06))
                    detailRow("Reference", transaction.reference)
                    if let fee = transaction.networkFee {
                        Divider().background(Color.white.opacity(0.06))
                        detailRow("Network Fee", String(format: "◎ %.6f SOL", fee))
                    }
                }
                .glassCard()
                .padding(.horizontal, 24)

                Spacer()
            }
        }
    }

    private func detailRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 13))
                .foregroundColor(.secondaryText)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
    }

    private var statusColor: Color {
        switch transaction.status {
        case .completed: return .healthyGreen
        case .pending:   return .warningOrange
        case .failed:    return .criticalRed
        case .reversed:  return .secondaryText
        }
    }
}
