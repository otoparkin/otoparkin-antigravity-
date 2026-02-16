import SwiftUI
import UIKit

struct TransactionHistoryView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: FirebaseAuthService
    @State private var selectedFilter: TransactionFilter = .all
    @State private var transactions: [PaymentTransaction] = []
    @State private var selectedTransaction: PaymentTransaction?
    @State private var showTransactionDetail = false
    
    enum TransactionFilter: String, CaseIterable {
        case all = "Tümü"
        case parking = "Otoparklar"
        case subscriptions = "Abonelikler"
    }
    
    var filteredTransactions: [PaymentTransaction] {
        switch selectedFilter {
        case .all:
            return transactions
        case .parking:
            return transactions.filter { $0.type == .parking }
        case .subscriptions:
            return transactions.filter { $0.type == .subscription }
        }
    }
    
    // Group by month
    var groupedTransactions: [(String, [PaymentTransaction])] {
        let grouped = Dictionary(grouping: filteredTransactions) { $0.monthYear }
        return grouped.sorted { $0.key > $1.key }
    }
    
    var body: some View {
        ZStack {
            Color(hex: "f8f6f6").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                VStack(spacing: 0) {
                    HStack {
                        Button(action: { dismiss() }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 20))
                                .foregroundColor(.primary)
                                .frame(width: 40, height: 40)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                        }
                        
                        Spacer()
                        
                        Text("Geçmiş Ödemelerim")
                            .font(.system(size: 17, weight: .bold))
                        
                        Spacer()
                        
                        Color.clear.frame(width: 40, height: 40)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 12)
                    .padding(.bottom, 16)
                    
                    // Filter Tabs
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 12) {
                            ForEach(TransactionFilter.allCases, id: \.self) { filter in
                                Button(action: {
                                    withAnimation(.spring(response: 0.3)) {
                                        selectedFilter = filter
                                    }
                                }) {
                                    Text(filter.rawValue)
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(selectedFilter == filter ? .white : .gray)
                                        .padding(.horizontal, 20)
                                        .padding(.vertical, 10)
                                        .background(
                                            selectedFilter == filter
                                            ? Color.brandOrange
                                            : Color.white
                                        )
                                        .cornerRadius(20)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 20)
                                                .stroke(selectedFilter == filter ? Color.clear : Color.gray.opacity(0.2), lineWidth: 1)
                                        )
                                        .shadow(color: selectedFilter == filter ? Color.brandOrange.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, 16)
                }
                .background(Color(hex: "f8f6f6").opacity(0.95))
                
                // Transaction List
                if transactions.isEmpty {
                    VStack(spacing: 20) {
                        Spacer()
                        Image(systemName: "tray.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.gray.opacity(0.3))
                        Text("Şu anda bir işleminiz bulunmuyor")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                        Spacer()
                    }
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            ForEach(groupedTransactions, id: \.0) { month, transactionsInMonth in
                                // Month Header
                                HStack(spacing: 12) {
                                    Text(month.uppercased())
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.gray)
                                        .tracking(1)
                                    
                                    Rectangle()
                                        .fill(Color.gray.opacity(0.2))
                                        .frame(height: 1)
                                }
                                .padding(.horizontal, 20)
                                .padding(.top, 8)
                                
                                // Transactions
                                VStack(spacing: 12) {
                                    ForEach(transactionsInMonth) { transaction in
                                        Button(action: {
                                            selectedTransaction = transaction
                                            showTransactionDetail = true
                                        }) {
                                            PaymentTransactionCard(transaction: transaction)
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                    }
                                }
                                .padding(.horizontal, 16)
                            }
                            
                            Spacer().frame(height: 40)
                        }
                        .padding(.top, 8)
                    }
                }
            }
        }
        .sheet(isPresented: $showTransactionDetail) {
            if let transaction = selectedTransaction {
                TransactionDetailView(transaction: transaction)
            }
        }
    }
}

// MARK: - Transaction Detail View
struct TransactionDetailView: View {
    @Environment(\.dismiss) var dismiss
    let transaction: PaymentTransaction
    
    var statusColor: Color {
        transaction.status == .success ? .green : .red
    }
    
    var statusBgColor: Color {
        transaction.status == .success ? Color.green.opacity(0.1) : Color.red.opacity(0.1)
    }
    
    var body: some View {
        ZStack {
            Color(hex: "f8f6f6").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                    }
                    
                    Spacer()
                    
                    Text("Ödeme Detayı")
                        .font(.system(size: 16, weight: .semibold))
                    
                    Spacer()
                    
                    Button(action: {
                        // Share action
                    }) {
                        Image(systemName: "square.and.arrow.up")
                            .font(.system(size: 16))
                            .foregroundColor(.gray)
                            .frame(width: 40, height: 40)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 8)
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Top Section - Icon and Amount
                        VStack(spacing: 16) {
                            // Parking Icon
                            ZStack {
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(Color.white)
                                    .frame(width: 96, height: 96)
                                    .shadow(color: .black.opacity(0.08), radius: 20, x: 0, y: 8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 24)
                                            .stroke(Color.brandOrange.opacity(0.1), lineWidth: 1)
                                    )
                                
                                Image(systemName: "parkingsign")
                                    .font(.system(size: 40))
                                    .foregroundColor(.brandOrange)
                            }
                            
                            // Name and Location
                            VStack(spacing: 6) {
                                Text(transaction.name)
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.primary)
                                
                                HStack(spacing: 4) {
                                    Image(systemName: "location.fill")
                                        .font(.system(size: 12))
                                    Text(transaction.location)
                                        .font(.system(size: 13))
                                }
                                .foregroundColor(.gray)
                            }
                            
                            // Amount and Status
                            VStack(spacing: 8) {
                                Text(transaction.status == .cancelled ? "\(String(format: "%.2f", transaction.amount))₺" : "-\(String(format: "%.2f", transaction.amount))₺")
                                    .font(.system(size: 36, weight: .heavy))
                                    .foregroundColor(transaction.status == .cancelled ? .gray : .primary)
                                    .strikethrough(transaction.status == .cancelled)
                                
                                HStack(spacing: 6) {
                                    Image(systemName: transaction.status == .success ? "checkmark.circle.fill" : "xmark.circle.fill")
                                        .font(.system(size: 12))
                                    Text(transaction.status == .success ? "Ödeme Başarılı" : "İptal Edildi")
                                        .font(.system(size: 12, weight: .semibold))
                                }
                                .foregroundColor(statusColor)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(statusBgColor)
                                .cornerRadius(20)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(statusColor.opacity(0.3), lineWidth: 1)
                                )
                            }
                        }
                        .padding(.top, 16)
                        
                        // Details Card
                        VStack(spacing: 0) {
                            // Time Section
                            HStack {
                                // Entry Time
                                VStack(alignment: .leading, spacing: 4) {
                                    Text("GİRİŞ")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.gray)
                                        .tracking(1)
                                    
                                    Text(transaction.entryTime)
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundColor(.primary)
                                }
                                
                                Spacer()
                                
                                // Duration
                                VStack(spacing: 4) {
                                    if let durationText = transaction.durationText {
                                        Text(durationText)
                                            .font(.system(size: 11, weight: .medium))
                                            .foregroundColor(.brandOrange)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 4)
                                            .background(Color.brandOrange.opacity(0.1))
                                            .cornerRadius(10)
                                    }
                                    
                                    // Progress Bar
                                    ZStack(alignment: .leading) {
                                        Capsule()
                                            .fill(Color.gray.opacity(0.15))
                                            .frame(width: 80, height: 6)
                                        
                                        Capsule()
                                            .fill(Color.brandOrange)
                                            .frame(width: 60, height: 6)
                                    }
                                }
                                
                                Spacer()
                                
                                // Exit Time
                                VStack(alignment: .trailing, spacing: 4) {
                                    Text("ÇIKIŞ")
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundColor(.gray)
                                        .tracking(1)
                                    
                                    Text(transaction.exitTime)
                                        .font(.system(size: 20, weight: .bold))
                                        .foregroundColor(.primary)
                                }
                            }
                            .padding(20)
                            
                            Divider()
                                .padding(.horizontal, 20)
                            
                            // Detail Rows
                            VStack(spacing: 16) {
                                // Date
                                TransactionDetailRow(
                                    icon: "calendar",
                                    title: "İşlem Tarihi",
                                    value: transaction.formattedDate
                                )
                                
                                // Payment Method
                                TransactionDetailRow(
                                    icon: "creditcard.fill",
                                    title: "Ödeme Yöntemi",
                                    value: transaction.paymentMethod,
                                    showCardIcon: true
                                )
                                
                                // Plate
                                TransactionDetailRowWithBadge(
                                    icon: "car.fill",
                                    title: "Araç Plakası",
                                    badge: transaction.plate
                                )
                            }
                            .padding(20)
                        }
                        .background(Color.white)
                        .cornerRadius(24)
                        .overlay(
                            RoundedRectangle(cornerRadius: 24)
                                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                        )
                        .shadow(color: .black.opacity(0.03), radius: 10, x: 0, y: 4)
                        .padding(.horizontal, 20)
                        
                        // Action Buttons
                        VStack(spacing: 12) {
                            Button(action: {
                                // View invoice
                            }) {
                                HStack(spacing: 10) {
                                    Image(systemName: "doc.text.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(.gray)
                                    
                                    Text("Fatura Görüntüle")
                                        .font(.system(size: 15, weight: .semibold))
                                        .foregroundColor(.primary)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 16)
                                .background(Color.white)
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.03), radius: 6, x: 0, y: 3)
                            }
                            
                            Button(action: {
                                // Contact support
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "headphones")
                                        .font(.system(size: 14))
                                    
                                    Text("Destekle İletişime Geç")
                                        .font(.system(size: 14, weight: .medium))
                                }
                                .foregroundColor(.gray)
                                .padding(.vertical, 12)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        Spacer().frame(height: 40)
                    }
                }
            }
        }
    }
}

// MARK: - Transaction Detail Row Component
struct TransactionDetailRow: View {
    let icon: String
    let title: String
    let value: String
    var showCardIcon: Bool = false
    
    var body: some View {
        HStack {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(0.08))
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                Text(title)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                Text(value)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
                
                if showCardIcon {
                    Image(systemName: "creditcard.fill")
                        .font(.system(size: 12))
                        .foregroundColor(.brandOrange.opacity(0.6))
                }
            }
        }
    }
}

// MARK: - Transaction Detail Row with Badge
struct TransactionDetailRowWithBadge: View {
    let icon: String
    let title: String
    let badge: String
    
    var body: some View {
        HStack {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(0.08))
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                }
                
                Text(title)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            HStack(spacing: 0) {
                Rectangle()
                    .fill(Color(hex: "003399"))
                    .frame(width: 20, height: 22)
                    .overlay(
                        Text("TR")
                            .font(.system(size: 6, weight: .bold))
                            .foregroundColor(.white)
                    )
                    .roundedCorner(4, corners: [.topLeft, .bottomLeft])
                
                Text(badge)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(.primary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.gray.opacity(0.1))
                    .roundedCorner(4, corners: [.topRight, .bottomRight])
            }
            .overlay(
                RoundedRectangle(cornerRadius: 4)
                    .stroke(Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

// MARK: - Payment Transaction Card
struct PaymentTransactionCard: View {
    let transaction: PaymentTransaction
    
    var statusColor: Color {
        transaction.status == .success ? .green : .red
    }
    
    var statusBgColor: Color {
        transaction.status == .success ? Color.green.opacity(0.1) : Color.red.opacity(0.1)
    }
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(transaction.status == .cancelled ? Color.gray.opacity(0.1) : Color.brandOrange.opacity(0.1))
                    .frame(width: 48, height: 48)
                
                Image(systemName: transaction.status == .cancelled ? "xmark.circle" : transaction.icon)
                    .font(.system(size: 20))
                    .foregroundColor(transaction.status == .cancelled ? .gray : .brandOrange)
            }
            
            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(transaction.name)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(transaction.status == .cancelled ? .gray : .primary)
                
                HStack(spacing: 8) {
                    if let duration = transaction.durationText {
                        Text(duration)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.gray)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(4)
                    }
                    
                    Text("•")
                        .foregroundColor(.gray)
                        .font(.system(size: 10))
                    
                    Text(transaction.formattedDateTime)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                
                if let details = transaction.details {
                    Text(details)
                        .font(.system(size: 12))
                        .foregroundColor(.gray.opacity(0.8))
                        .lineLimit(1)
                }
            }
            
            Spacer()
            
            // Price and Status
            VStack(alignment: .trailing, spacing: 6) {
                Text(transaction.status == .cancelled ? "\(String(format: "%.2f", transaction.amount))₺" : "-\(String(format: "%.2f", transaction.amount))₺")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(transaction.status == .cancelled ? .gray : .primary)
                    .strikethrough(transaction.status == .cancelled)
                
                HStack(spacing: 4) {
                    Image(systemName: transaction.status == .success ? "checkmark.circle.fill" : "xmark.circle.fill")
                        .font(.system(size: 10))
                    Text(transaction.status.rawValue)
                        .font(.system(size: 10, weight: .semibold))
                }
                .foregroundColor(statusColor)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(statusBgColor)
                .cornerRadius(6)
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .opacity(transaction.status == .cancelled ? 0.7 : 1)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
        .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Payment Transaction Model
struct PaymentTransaction: Identifiable {
    let id = UUID()
    let name: String
    let location: String
    let date: Date
    let amount: Double
    let duration: Int? // in minutes
    let details: String?
    let type: TransactionType
    let status: TransactionStatus
    let icon: String
    let entryTime: String
    let exitTime: String
    let paymentMethod: String
    let plate: String
    
    enum TransactionType {
        case parking
        case subscription
    }
    
    enum TransactionStatus: String {
        case success = "Başarılı"
        case cancelled = "İptal"
    }
    
    var monthYear: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM yyyy"
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }
    
    var formattedDateTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM, HH:mm"
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }
    
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMMM yyyy"
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: date)
    }
    
    var durationText: String? {
        guard let duration = duration else { return nil }
        if duration >= 60 {
            let hours = duration / 60
            let minutes = duration % 60
            if minutes > 0 {
                return "\(hours) sa \(minutes) dk"
            }
            return "\(hours) Saat"
        }
        return "\(duration) Dk"
    }
    
    static var sampleData: [PaymentTransaction] {
        return []
    }
}
