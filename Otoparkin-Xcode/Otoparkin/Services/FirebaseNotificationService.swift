import Foundation
import UIKit

class FirebaseNotificationService: ObservableObject {
    static let shared = FirebaseNotificationService()
    
    @Published var notifications: [AppNotification] = []
    @Published var unreadCount: Int = 0
    @Published var isLoading = false
    
    private let notificationsKey = "otoparkin_notifications"
    private let lastReadKey = "otoparkin_last_read_date"
    private let shownNotificationsKey = "otoparkin_shown_push_notifications"
    private let lastCheckKey = "otoparkin_last_notification_check"
    
    // Gösterilmiş push notification ID'leri
    private var shownPushNotificationIds: Set<String> {
        get {
            let array = UserDefaults.standard.stringArray(forKey: shownNotificationsKey) ?? []
            return Set(array)
        }
        set {
            UserDefaults.standard.set(Array(newValue), forKey: shownNotificationsKey)
        }
    }
    
    private init() {
        loadNotifications()
        startPeriodicCheck()
    }
    
    // MARK: - Periyodik Firebase Kontrolü (30 saniyede bir - optimize edildi)
    private func startPeriodicCheck() {
        Timer.scheduledTimer(withTimeInterval: 30.0, repeats: true) { [weak self] _ in
            // Uygulama aktifken veya arka planda kısa süreliğine çalışabilir
            Task {
                await self?.checkForNewNotifications()
            }
        }
    }
    
    // MARK: - Yeni Bildirim Kontrolü
    func checkForNewNotifications() async {
        // Son kontrol zamanını kaydet
        let lastCheckDate = UserDefaults.standard.object(forKey: lastCheckKey) as? Date
        let now = Date()
        UserDefaults.standard.set(now, forKey: lastCheckKey)
        
        print("🔍 Son kontrol: \(lastCheckDate?.description ?? "İlk kontrol")")
        print("🔍 Şu an: \(now.description)")
        
        await fetchFromFirebase(sendPushForNew: true)
    }
    
    // MARK: - Bildirimleri Yükle
    func loadNotifications() {
        isLoading = true
        
        // Sadece Firebase'den çek (lokal cache kullanmıyoruz - temiz başlangıç)
        // Önce boş başlat
        self.notifications = []
        updateUnreadCount()
        
        // Firebase'den çek (push notification göndermeden)
        Task {
            await fetchFromFirebase(sendPushForNew: false)
            await MainActor.run {
                isLoading = false
            }
        }
    }
    
    // MARK: - Firebase'den Bildirimleri Çek
    func fetchFromFirebase(sendPushForNew: Bool = false) async {
        let urlString = "https://firestore.googleapis.com/v1/projects/otoparkin/databases/(default)/documents/notifications"
        
        guard let url = URL(string: urlString) else { return }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            
            // Arka planda işle (CPU yükünü ana thread'den al)
            try await Task.detached(priority: .background) {
                let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
                
                guard let documents = json?["documents"] as? [[String: Any]] else { return }
                
                var firebaseNotifications: [AppNotification] = []
                var newNotificationsToShow: [AppNotification] = []
                
                let isoFormatter = ISO8601DateFormatter()
                let oneDayAgo = Date().addingTimeInterval(-86400)
                
                for doc in documents {
                    let docName = doc["name"] as? String ?? ""
                    let docId = docName.components(separatedBy: "/").last ?? UUID().uuidString
                    
                    if let fields = doc["fields"] as? [String: Any],
                       let title = (fields["title"] as? [String: Any])?["stringValue"] as? String,
                       let message = (fields["message"] as? [String: Any])?["stringValue"] as? String {
                        
                        let typeStr = (fields["type"] as? [String: Any])?["stringValue"] as? String ?? "system"
                        let priorityStr = (fields["priority"] as? [String: Any])?["stringValue"] as? String ?? "normal"
                        let dateStr = (fields["date"] as? [String: Any])?["timestampValue"] as? String
                        
                        let type = AppNotification.NotificationType(rawValue: typeStr) ?? .system
                        let priority = AppNotification.NotificationPriority(rawValue: priorityStr) ?? .normal
                        
                        let date = dateStr.flatMap { isoFormatter.date(from: $0) } ?? Date()
                        
                        var notification = AppNotification(
                            title: title,
                            message: message,
                            date: date,
                            type: type,
                            priority: priority,
                            sentBy: "admin"
                        )
                        notification.id = docId
                        
                        firebaseNotifications.append(notification)
                        
                        // Push kontrolü
                        if sendPushForNew && !self.shownPushNotificationIds.contains(docId) {
                            if date > oneDayAgo {
                                newNotificationsToShow.append(notification)
                            }
                        }
                    }
                }
                
                // UI güncellemeleri için MainActor'e dön
                let finalNotifications = firebaseNotifications
                let finalNewPush = newNotificationsToShow
                
                await MainActor.run {
                    var modified = false
                    for fbNotif in finalNotifications {
                        if !self.notifications.contains(where: { $0.id == fbNotif.id }) {
                            self.notifications.append(fbNotif)
                            modified = true
                        }
                    }
                    
                    if modified {
                        self.notifications.sort { $0.date > $1.date }
                        self.updateUnreadCount()
                        self.saveToStorage()
                    }
                    
                    for notification in finalNewPush {
                        self.sendPushNotification(for: notification)
                    }
                }
            }.value
        } catch {
            print("❌ Firebase bildirim çekme hatası: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Push Notification Gönder
    private func sendPushNotification(for notification: AppNotification) {
        print("🔔 Push bildirim hazırlanıyor: \(notification.title)")
        print("   ID: \(notification.id)")
        print("   Tarih: \(notification.date)")
        
        // Bu bildirimi gösterildi olarak işaretle
        var shown = shownPushNotificationIds
        shown.insert(notification.id)
        shownPushNotificationIds = shown
        print("   Gösterildi olarak işaretlendi (Toplam: \(shown.count))")
        
        // Bildirim tipine göre emoji ekle
        let typeEmoji: String
        switch notification.type {
        case .campaign:
            typeEmoji = "🎁 "
        case .reservation:
            typeEmoji = "📅 "
        case .payment:
            typeEmoji = "💳 "
        case .system:
            typeEmoji = "⚙️ "
        case .announcement:
            typeEmoji = "📢 "
        case .alert:
            typeEmoji = "⚠️ "
        }
        
        let finalTitle = typeEmoji + notification.title
        print("   Final başlık: \(finalTitle)")
        
        // Bildirim izni kontrolü
        let manager = NotificationManager.shared
        print("   Bildirim izni: \(manager.isAuthorized)")
        print("   İzin durumu: \(manager.authorizationStatus.rawValue)")
        
        // Local push notification gönder - HEMEN
        NotificationManager.shared.sendLocalNotification(
            title: finalTitle,
            body: notification.message,
            sound: .default,
            delay: 0.1, // Hemen göster
            identifier: "firebase_\(notification.id)"
        )
        
        print("✅ Push bildirim gönderildi: \(finalTitle)")
    }
    
    // MARK: - Bildirim Kaydet (Admin'den)
    func saveNotification(_ notification: AppNotification) {
        var newNotification = notification
        newNotification.id = UUID().uuidString
        
        notifications.insert(newNotification, at: 0)
        saveToStorage()
        updateUnreadCount()
        
        // Lokal bildirim gönder
        NotificationManager.shared.sendLocalNotification(
            title: notification.title,
            body: notification.message,
            sound: notification.priority.soundEnabled ? .default : nil,
            identifier: newNotification.id
        )
        
        print("✅ Bildirim kaydedildi ve gönderildi: \(notification.title)")
    }
    
    // MARK: - Toplu Bildirim Gönder
    func sendBulkNotification(
        title: String,
        message: String,
        type: AppNotification.NotificationType,
        priority: AppNotification.NotificationPriority,
        imageURL: String? = nil
    ) {
        let notification = AppNotification(
            title: title,
            message: message,
            type: type,
            imageURL: imageURL, priority: priority,
            sentBy: "admin"
        )
        
        saveNotification(notification)
    }
    
    // MARK: - Okundu İşaretle
    func markAsRead(_ notificationId: String) {
        if let index = notifications.firstIndex(where: { $0.id == notificationId }) {
            notifications[index].isRead = true
            saveToStorage()
            updateUnreadCount()
        }
    }
    
    // MARK: - Tümünü Okundu İşaretle
    func markAllAsRead() {
        for index in notifications.indices {
            notifications[index].isRead = true
        }
        saveToStorage()
        updateUnreadCount()
    }
    
    // MARK: - Bildirim Sil
    func deleteNotification(_ notificationId: String) {
        notifications.removeAll { $0.id == notificationId }
        saveToStorage()
        updateUnreadCount()
    }
    
    // MARK: - Tüm Bildirimleri Sil
    func clearAllNotifications() {
        notifications.removeAll()
        saveToStorage()
        updateUnreadCount()
    }
    
    // MARK: - Okunmamış Sayısı Güncelle
    private func updateUnreadCount() {
        unreadCount = notifications.filter { !$0.isRead }.count
    }
    
    // MARK: - Storage'a Kaydet (Arka planda)
    private func saveToStorage() {
        let notificationsCopy = self.notifications
        Task.detached(priority: .utility) {
            if let encoded = try? JSONEncoder().encode(notificationsCopy) {
                UserDefaults.standard.set(encoded, forKey: self.notificationsKey)
            }
        }
    }
    
    // MARK: - Örnek Bildirimler Ekle (Devre dışı - sadece Firebase'den çekiliyor)
    func addSampleNotifications() {
        // Örnek bildirimler artık eklenmeyecek
        // Tüm bildirimler Firebase'den (otoparkin.web.app) çekiliyor
        print("📭 Örnek bildirimler devre dışı - sadece Firebase bildirimleri gösteriliyor")
    }
    
    // MARK: - Mevcut Bildirimleri Temizle ve Firebase'den Yeniden Yükle
    func refreshFromFirebase() {
        // Tüm lokal bildirimleri temizle
        notifications.removeAll()
        UserDefaults.standard.removeObject(forKey: notificationsKey)
        updateUnreadCount()
        
        // Firebase'den yeniden yükle
        Task {
            await fetchFromFirebase(sendPushForNew: false)
        }
    }
}


