import Foundation

struct AppNotification: Identifiable, Codable {
    var id: String
    let title: String
    let message: String
    let date: Date
    let type: NotificationType
    var isRead: Bool
    var imageURL: String?
    var actionURL: String?
    var priority: NotificationPriority
    var targetUsers: [String]? // nil = tüm kullanıcılar
    var sentBy: String? // Admin ID
    
    init(
        id: String = UUID().uuidString,
        title: String,
        message: String,
        date: Date = Date(),
        type: NotificationType = .system,
        isRead: Bool = false,
        imageURL: String? = nil,
        actionURL: String? = nil,
        priority: NotificationPriority = .normal,
        targetUsers: [String]? = nil,
        sentBy: String? = nil
    ) {
        self.id = id
        self.title = title
        self.message = message
        self.date = date
        self.type = type
        self.isRead = isRead
        self.imageURL = imageURL
        self.actionURL = actionURL
        self.priority = priority
        self.targetUsers = targetUsers
        self.sentBy = sentBy
    }
    
    enum NotificationType: String, Codable, CaseIterable {
        case reservation = "reservation"
        case campaign = "campaign"
        case payment = "payment"
        case system = "system"
        case announcement = "announcement"
        case alert = "alert"
        
        var icon: String {
            switch self {
            case .reservation: return "calendar.badge.clock"
            case .campaign: return "tag.fill"
            case .payment: return "creditcard.fill"
            case .system: return "bell.fill"
            case .announcement: return "megaphone.fill"
            case .alert: return "exclamationmark.triangle.fill"
            }
        }
        
        var color: String {
            switch self {
            case .reservation: return "blue"
            case .campaign: return "orange"
            case .payment: return "green"
            case .system: return "purple"
            case .announcement: return "indigo"
            case .alert: return "red"
            }
        }
        
        var displayName: String {
            switch self {
            case .reservation: return "Rezervasyon"
            case .campaign: return "Kampanya"
            case .payment: return "Ödeme"
            case .system: return "Sistem"
            case .announcement: return "Duyuru"
            case .alert: return "Uyarı"
    }
}
    }
    
    enum NotificationPriority: String, Codable, CaseIterable {
        case low = "low"
        case normal = "normal"
        case high = "high"
        case urgent = "urgent"
        
        var displayName: String {
            switch self {
            case .low: return "Düşük"
            case .normal: return "Normal"
            case .high: return "Yüksek"
            case .urgent: return "Acil"
            }
        }
        
        var soundEnabled: Bool {
            switch self {
            case .low: return false
            case .normal: return true
            case .high: return true
            case .urgent: return true
            }
        }
    }
    
    // Firebase'e kaydetmek için dictionary
    var dictionary: [String: Any] {
        var dict: [String: Any] = [
            "id": id,
            "title": title,
            "message": message,
            "date": date.timeIntervalSince1970,
            "type": type.rawValue,
            "isRead": isRead,
            "priority": priority.rawValue
        ]
        
        if let imageURL = imageURL {
            dict["imageURL"] = imageURL
        }
        if let actionURL = actionURL {
            dict["actionURL"] = actionURL
        }
        if let targetUsers = targetUsers {
            dict["targetUsers"] = targetUsers
        }
        if let sentBy = sentBy {
            dict["sentBy"] = sentBy
        }
        
        return dict
    }
    
    // Firebase'den okumak için
    init?(dictionary: [String: Any], id: String) {
        guard let title = dictionary["title"] as? String,
              let message = dictionary["message"] as? String,
              let timestamp = dictionary["date"] as? TimeInterval,
              let typeRaw = dictionary["type"] as? String,
              let type = NotificationType(rawValue: typeRaw) else {
            return nil
        }
        
        self.id = id
        self.title = title
        self.message = message
        self.date = Date(timeIntervalSince1970: timestamp)
        self.type = type
        self.isRead = dictionary["isRead"] as? Bool ?? false
        self.imageURL = dictionary["imageURL"] as? String
        self.actionURL = dictionary["actionURL"] as? String
        self.priority = NotificationPriority(rawValue: dictionary["priority"] as? String ?? "normal") ?? .normal
        self.targetUsers = dictionary["targetUsers"] as? [String]
        self.sentBy = dictionary["sentBy"] as? String
    }
}

// MARK: - Admin Bildirim Şablonları
struct NotificationTemplate: Identifiable {
    let id = UUID()
    let name: String
    let title: String
    let message: String
    let type: AppNotification.NotificationType
    let priority: AppNotification.NotificationPriority
    
    static let templates: [NotificationTemplate] = [
        NotificationTemplate(
            name: "Hoş Geldiniz",
            title: "Otoparkin'e Hoş Geldiniz! 🎉",
            message: "Uygulamamızı indirdiğiniz için teşekkür ederiz. Size en yakın otoparkları keşfedin!",
            type: .system,
            priority: .normal
        ),
        NotificationTemplate(
            name: "Kampanya Duyurusu",
            title: "Özel Kampanya! 🔥",
            message: "Bu hafta sonu tüm otoparklarda %20 indirim!",
            type: .campaign,
            priority: .high
        ),
        NotificationTemplate(
            name: "Sistem Bakımı",
            title: "Planlı Bakım Bildirimi",
            message: "Yarın 02:00-04:00 saatleri arasında kısa süreli bakım yapılacaktır.",
            type: .system,
            priority: .normal
        ),
        NotificationTemplate(
            name: "Acil Duyuru",
            title: "⚠️ Önemli Duyuru",
            message: "Lütfen dikkat! Önemli bir güncelleme var.",
            type: .alert,
            priority: .urgent
        )
    ]
}
