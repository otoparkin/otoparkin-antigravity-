import Foundation
import UserNotifications
import SwiftUI

class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    
    @Published var isAuthorized = false
    @Published var authorizationStatus: UNAuthorizationStatus = .notDetermined
    @Published var deviceToken: String?
    
    private override init() {
        super.init()
        UNUserNotificationCenter.current().delegate = self
        checkAuthorizationStatus()
    }
    
    // MARK: - İzin Kontrolü
    func checkAuthorizationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            DispatchQueue.main.async {
                self?.authorizationStatus = settings.authorizationStatus
                self?.isAuthorized = settings.authorizationStatus == .authorized
                print("🔔 Bildirim izin durumu: \(settings.authorizationStatus.rawValue)")
            }
        }
    }
    
    // MARK: - İzin İste
    func requestAuthorization(completion: @escaping (Bool) -> Void = { _ in }) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { [weak self] granted, error in
            DispatchQueue.main.async {
                self?.isAuthorized = granted
                self?.authorizationStatus = granted ? .authorized : .denied
                
                if granted {
                    print("✅ Bildirim izni verildi")
                } else {
                    print("❌ Bildirim izni reddedildi: \(error?.localizedDescription ?? "Bilinmeyen hata")")
                }
                
                completion(granted)
            }
        }
    }
    
    // MARK: - Lokal Bildirim Gönder
    func sendLocalNotification(
        title: String,
        body: String,
        subtitle: String? = nil,
        badge: NSNumber? = nil,
        sound: UNNotificationSound? = .default,
        delay: TimeInterval = 0.1, // Hemen göster (0.1 saniye)
        identifier: String = UUID().uuidString
    ) {
        // İzin kontrolü
        checkAuthorizationStatus()
        
        guard isAuthorized else {
            print("⚠️ Bildirim izni yok, bildirim gönderilemedi")
            print("   İzin durumu: \(authorizationStatus.rawValue)")
            return
        }
        
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        
        if let subtitle = subtitle {
            content.subtitle = subtitle
        }
        
        if let badge = badge {
            content.badge = badge
        }
        
        if let sound = sound {
            content.sound = sound
        }
        
        // Interruptive level - önemli bildirimler için
        if #available(iOS 15.0, *) {
            content.interruptionLevel = .timeSensitive
        }
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: delay, repeats: false)
        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ Bildirim gönderilemedi: \(error.localizedDescription)")
            } else {
                print("✅ Bildirim gönderildi: \(title)")
            }
        }
    }
    
    // MARK: - Bekleyen Bildirimleri Temizle
    func clearPendingNotifications() {
        UNUserNotificationCenter.current().removeAllPendingNotificationRequests()
        print("🗑️ Bekleyen bildirimler temizlendi")
    }
    
    // MARK: - Badge Sıfırla
    func clearBadge() {
        UNUserNotificationCenter.current().setBadgeCount(0) { error in
            if let error = error {
                print("❌ Badge sıfırlanamadı: \(error.localizedDescription)")
            }
        }
    }
    
    // MARK: - Ayarları Aç
    func openSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
    
    // MARK: - UNUserNotificationCenterDelegate
    
    // Uygulama ÖN PLANDAYKEN bildirim geldiğinde çağrılır
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        print("📲 Bildirim alındı (uygulama ön planda): \(notification.request.content.title)")
        
        // Bildirimi banner, ses ve badge ile göster
        completionHandler([.banner, .sound, .badge])
    }
    
    // Kullanıcı bildirime tıkladığında çağrılır
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        print("📲 Bildirime tıklandı: \(response.notification.request.content.title)")
        print("   User Info: \(userInfo)")
        
        // Burada bildirime tıklandığında yapılacak işlemler eklenebilir
        // Örneğin: Belirli bir ekrana yönlendirme
        
        completionHandler()
    }
}


