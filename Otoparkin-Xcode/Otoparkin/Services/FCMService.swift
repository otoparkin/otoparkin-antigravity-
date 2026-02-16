import Foundation
import UserNotifications
import UIKit

/// Firebase Cloud Messaging Token Yönetimi
/// APNs device token'ı Firestore'a kaydeder ve bildirim gönderimi için kullanır
class FCMService: ObservableObject {
    static let shared = FCMService()
    
    @Published var fcmToken: String?
    @Published var isRegistered = false
    
    private let userDefaults = UserDefaults.standard
    private let tokenKey = "fcm_device_token"
    private let lastTokenUploadKey = "fcm_last_token_upload"
    
    private init() {
        // Kayıtlı token'ı yükle
        fcmToken = userDefaults.string(forKey: tokenKey)
        isRegistered = fcmToken != nil
    }
    
    // MARK: - Token Kaydetme
    
    /// APNs device token'ı kaydet ve Firestore'a yükle
    func saveToken(_ token: String, userId: String?) {
        self.fcmToken = token
        userDefaults.set(token, forKey: tokenKey)
        
        print("📱 FCM Token kaydedildi: \(token.prefix(20))...")
        
        // Firestore'a yükle (kullanıcı ID varsa)
        if let userId = userId {
            uploadTokenToFirestore(token: token, userId: userId)
        } else {
            // Anonim olarak kaydet (sonra kullanıcı girişinde güncellenecek)
            uploadTokenAsAnonymous(token: token)
        }
    }
    
    /// Kullanıcı giriş yaptığında token'ı kullanıcıya bağla
    func associateTokenWithUser(userId: String) {
        guard let token = fcmToken else { return }
        uploadTokenToFirestore(token: token, userId: userId)
    }
    
    /// Kullanıcı çıkış yaptığında token'ı kaldır
    func disassociateToken() {
        guard let token = fcmToken else { return }
        removeTokenFromFirestore(token: token)
    }
    
    // MARK: - Firestore Operations
    
    private func uploadTokenToFirestore(token: String, userId: String) {
        // Cloud Function Endpoint
        let urlString = "https://us-central1-\(FirebaseConfig.projectId).cloudfunctions.net/api/register-token"
        guard let url = URL(string: urlString) else {
            print("❌ Geçersiz API URL: \(urlString)")
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Auth Header ekle (Eğer token varsa)
        if let authToken = UserDefaults.standard.string(forKey: "firebase_token") {
            request.setValue("Bearer \(authToken)", forHTTPHeaderField: "Authorization")
        }
        
        let body: [String: Any] = [
            "apnsToken": token,
            "userId": userId,
            "platform": "ios",
            "bundleId": Bundle.main.bundleIdentifier ?? "com.otoparkin.app",
            "deviceModel": UIDevice.current.model,
            "osVersion": UIDevice.current.systemVersion,
            "isRegistered": isRegistered
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("❌ Token Firestore'a yüklenemedi: \(error.localizedDescription)")
                return
            }
            
            if let httpResponse = response as? HTTPURLResponse, (httpResponse.statusCode == 200 || httpResponse.statusCode == 201) {
                print("✅ Token Firestore'a yüklendi (userId: \(userId))")
                DispatchQueue.main.async {
                    self.isRegistered = true
                    self.userDefaults.set(Date(), forKey: self.lastTokenUploadKey)
                }
            } else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? 0
                print("⚠️ Token yükleme yanıtı: \(code)")
            }
        }.resume()
    }
    
    private func uploadTokenAsAnonymous(token: String) {
        let urlString = "https://us-central1-\(FirebaseConfig.projectId).cloudfunctions.net/api/register-token"
        guard let url = URL(string: urlString) else { return }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "apnsToken": token,
            "userId": NSNull(),
            "platform": "ios",
            "bundleId": Bundle.main.bundleIdentifier ?? "com.otoparkin.app",
            "isRegistered": isRegistered
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                print("❌ Anonim token yüklenemedi: \(error.localizedDescription)")
                return
            }
            
            print("✅ Anonim token Firestore'a yüklendi")
        }.resume()
    }
    
    private func removeTokenFromFirestore(token: String) {
        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/device_tokens/\(token)?key=\(FirebaseConfig.apiKey)") else {
            print("❌ Geçersiz URL: device_tokens/\(token)")
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        
        URLSession.shared.dataTask(with: request) { _, _, error in
            if let error = error {
                print("❌ Token silinemedi: \(error.localizedDescription)")
            } else {
                print("✅ Token Firestore'dan silindi")
            }
        }.resume()
    }
    
    // MARK: - Token Refresh
    
    /// Token'ın güncel olup olmadığını kontrol et ve gerekirse güncelle
    func refreshTokenIfNeeded(userId: String?) {
        guard let token = fcmToken else { return }
        
        // Son yüklemeden 24 saat geçtiyse güncelle
        if let lastUpload = userDefaults.object(forKey: lastTokenUploadKey) as? Date {
            let hoursSinceLastUpload = Date().timeIntervalSince(lastUpload) / 3600
            if hoursSinceLastUpload < 24 {
                return // Güncel, güncellemeye gerek yok
            }
        }
        
        if let userId = userId {
            uploadTokenToFirestore(token: token, userId: userId)
        }
    }
}
