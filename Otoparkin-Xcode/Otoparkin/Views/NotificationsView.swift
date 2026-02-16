import SwiftUI
import UIKit

struct NotificationsView: View {
    @Environment(\.dismiss) var dismiss
    @ObservedObject var notificationService = FirebaseNotificationService.shared
    @ObservedObject var notificationManager = NotificationManager.shared
    @State private var selectedFilter: NotificationFilter = .all
    
    enum NotificationFilter: String, CaseIterable {
        case all = "Tümü"
        case unread = "Okunmamış"
        case reservations = "Rezervasyonlar"
        case offers = "Fırsatlar"
    }
    
    var filteredNotifications: [AppNotification] {
        var result: [AppNotification] = []
        for notification in notificationService.notifications {
            switch selectedFilter {
            case .all:
                result.append(notification)
            case .unread:
                if notification.isRead == false {
                    result.append(notification)
                }
            case .reservations:
                if notification.type == .reservation || notification.type == .payment {
                    result.append(notification)
                }
            case .offers:
                if notification.type == .campaign || notification.type == .announcement {
                    result.append(notification)
                }
            }
        }
        return result
    }
    
    var todayNotifications: [AppNotification] {
        filteredNotifications.filter { Calendar.current.isDateInToday($0.date) }
    }
    
    var yesterdayNotifications: [AppNotification] {
        filteredNotifications.filter { Calendar.current.isDateInYesterday($0.date) }
    }
    
    var olderNotifications: [AppNotification] {
        filteredNotifications.filter { 
            !Calendar.current.isDateInToday($0.date) && !Calendar.current.isDateInYesterday($0.date) 
        }
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color(hex: "f8f6f6").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Handle bar
                HStack {
                    Spacer()
                    RoundedRectangle(cornerRadius: 3)
                        .fill(Color.gray.opacity(0.3))
                        .frame(width: 48, height: 6)
                    Spacer()
                }
                .padding(.top, 12)
                .padding(.bottom, 8)
                
                // Header
                HStack {
                    Text("Bildirimler")
                        .font(.system(size: 24, weight: .bold))
                        .tracking(-0.5)
                    
                    Spacer()
                    
                    // Clear button
                    if !notificationService.notifications.isEmpty {
                        Button(action: {
                            notificationService.clearAllNotifications()
                        }) {
                            Text("Temizle")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(Color(hex: "886c63"))
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(Color.gray.opacity(0.1))
                                .cornerRadius(20)
                        }
                    }
                    
                    // Close button
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.gray)
                            .frame(width: 32, height: 32)
                            .background(Color.gray.opacity(0.1))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
                
                // Filter Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(NotificationFilter.allCases, id: \.self) { filter in
                            NotificationFilterChip(
                                title: filter.rawValue,
                                isSelected: selectedFilter == filter,
                                action: { selectedFilter = filter }
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                }
                .padding(.bottom, 16)
                
                // Divider
                Rectangle()
                    .fill(Color.gray.opacity(0.1))
                    .frame(height: 1)
                
                // Content
                if !notificationManager.isAuthorized {
                    StitchNotificationDisabledView()
                } else if filteredNotifications.isEmpty {
                    StitchEmptyNotificationsView()
                } else {
                    List {
                        // Today Section
                        if !todayNotifications.isEmpty {
                            Section {
                                ForEach(todayNotifications) { notification in
                                    NotificationRow(notification: notification) {
                                        notificationService.markAsRead(notification.id)
                                    }
                                    .listRowInsets(EdgeInsets(top: 6, leading: 24, bottom: 6, trailing: 24))
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                }
                                .onDelete { indexSet in
                                    deleteNotifications(from: todayNotifications, at: indexSet)
                                }
                            } header: {
                                Text("BUGÜN")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color(hex: "886c63"))
                                    .tracking(1.5)
                            }
                        }
                        
                        // Yesterday Section
                        if !yesterdayNotifications.isEmpty {
                            Section {
                                ForEach(yesterdayNotifications) { notification in
                                    NotificationRow(notification: notification) {
                                        notificationService.markAsRead(notification.id)
                                    }
                                    .listRowInsets(EdgeInsets(top: 6, leading: 24, bottom: 6, trailing: 24))
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                }
                                .onDelete { indexSet in
                                    deleteNotifications(from: yesterdayNotifications, at: indexSet)
                                }
                            } header: {
                                Text("DÜN")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color(hex: "886c63"))
                                    .tracking(1.5)
                            }
                        }
                        
                        // Older Section
                        if !olderNotifications.isEmpty {
                            Section {
                                ForEach(olderNotifications) { notification in
                                    NotificationRow(notification: notification) {
                                        notificationService.markAsRead(notification.id)
                                    }
                                    .listRowInsets(EdgeInsets(top: 6, leading: 24, bottom: 6, trailing: 24))
                                    .listRowBackground(Color.clear)
                                    .listRowSeparator(.hidden)
                                }
                                .onDelete { indexSet in
                                    deleteNotifications(from: olderNotifications, at: indexSet)
                                }
                            } header: {
                                Text("DAHA ESKİ")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundColor(Color(hex: "886c63"))
                                    .tracking(1.5)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            notificationManager.clearBadge()
        }
    }
    
    private func deleteNotifications(from list: [AppNotification], at indexSet: IndexSet) {
        for index in indexSet {
            let notification = list[index]
            // Haptic feedback
            let generator = UIImpactFeedbackGenerator(style: .medium)
            generator.impactOccurred()
            // Delete
            notificationService.deleteNotification(notification.id)
        }
    }
}

// MARK: - Notification Filter Chip
struct NotificationFilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(isSelected ? .white : .primary)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isSelected ? Color.brandOrange : Color.white)
                .cornerRadius(24)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(isSelected ? Color.clear : Color.gray.opacity(0.2), lineWidth: 1)
                )
                .shadow(color: isSelected ? Color.brandOrange.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
        }
    }
}

// MARK: - Notification Row
struct NotificationRow: View {
    let notification: AppNotification
    let onTap: () -> Void
    
    var iconColor: Color {
        switch notification.type.color {
        case "blue": return .blue
        case "orange": return .brandOrange
        case "green": return .green
        case "purple": return .purple
        case "indigo": return .indigo
        case "red": return .red
        default: return .gray
        }
    }
    
    var bgColor: Color {
        switch notification.type.color {
        case "blue": return Color.blue.opacity(0.1)
        case "orange": return Color(hex: "fff4f0")
        case "green": return Color.green.opacity(0.1)
        case "purple": return Color.purple.opacity(0.1)
        case "red": return Color.red.opacity(0.1)
        default: return Color.gray.opacity(0.1)
        }
    }
    
    var body: some View {
        Button(action: onTap) {
            HStack(alignment: .top, spacing: 14) {
                // Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 16)
                        .fill(bgColor)
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: notification.type.icon)
                        .font(.system(size: 20))
                        .foregroundColor(iconColor)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(notification.title)
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.primary)
                        
                        Spacer()
                        
                        if !notification.isRead {
                            Circle()
                                .fill(Color.brandOrange)
                                .frame(width: 8, height: 8)
                        }
                    }
                    
                    Text(notification.message)
                        .font(.system(size: 13))
                        .foregroundColor(Color(hex: "886c63"))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                    
                    Text(timeAgo(from: notification.date))
                        .font(.system(size: 11, weight: notification.isRead ? .medium : .bold))
                        .foregroundColor(notification.isRead ? Color(hex: "886c63") : .brandOrange)
                        .padding(.top, 2)
                }
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(notification.isRead ? Color.white.opacity(0.6) : Color.white)
            )
            .overlay(
                // Left border for unread
                HStack {
                    if !notification.isRead {
                        Rectangle()
                            .fill(Color.brandOrange)
                            .frame(width: 4)
                            .cornerRadius(2)
                    }
                    Spacer()
                }
                .clipShape(RoundedRectangle(cornerRadius: 20))
            )
            .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    func timeAgo(from date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        
        if interval < 60 {
            return "Az önce"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes) dk önce"
        } else if interval < 86400 {
            let hours = Int(interval / 3600)
            return "\(hours) saat önce"
        } else if Calendar.current.isDateInYesterday(date) {
            let formatter = DateFormatter()
            formatter.dateFormat = "HH:mm"
            return "Dün, \(formatter.string(from: date))"
        } else {
            let days = Int(interval / 86400)
            return "\(days) gün önce"
        }
    }
}

// MARK: - Stitch Notification Disabled View
struct StitchNotificationDisabledView: View {
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.gray.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "bell.slash.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.gray)
            }
            
            Text("Bildirimler Kapalı")
                .font(.system(size: 20, weight: .bold))
            
            Text("Bildirimleri görmek için lütfen\nayarlardan bildirimleri açın.")
                .font(.system(size: 14))
                .foregroundColor(Color(hex: "886c63"))
                .multilineTextAlignment(.center)
            
            Button(action: {
                NotificationManager.shared.openSettings()
            }) {
                HStack(spacing: 8) {
                    Image(systemName: "gear")
                        .font(.system(size: 14))
                    Text("Ayarları Aç")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                .background(Color.brandOrange)
                .cornerRadius(28)
                .shadow(color: Color.brandOrange.opacity(0.3), radius: 12, x: 0, y: 6)
            }
            .padding(.top, 8)
            
            Spacer()
        }
    }
}

// MARK: - Stitch Empty Notifications View
struct StitchEmptyNotificationsView: View {
    var body: some View {
        VStack(spacing: 20) {
            Spacer()
            
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 100, height: 100)
                
                Image(systemName: "bell.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.brandOrange)
            }
            
            Text("Henüz Bildirim Yok")
                .font(.system(size: 20, weight: .bold))
            
            Text("Yeni bildirimler burada görünecek")
                .font(.system(size: 14))
                .foregroundColor(Color(hex: "886c63"))
            
            Spacer()
        }
    }
}
