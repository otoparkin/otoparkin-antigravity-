import Foundation

class FirebaseAuthService: ObservableObject {
    static let shared = FirebaseAuthService()
    @Published var currentUser: User?
    @Published var isLoggedIn: Bool = false

    private var authToken: String?
    private var refreshToken: String?
    
    // Public getter for auth token (needed for API requests)
    var token: String? {
        if let t = authToken { return t }
        let savedToken = UserDefaults.standard.string(forKey: tokenKey)
        if savedToken != nil {
            print("🔑 Token bellekte yoktu, UserDefaults'tan çekildi")
            self.authToken = savedToken
        }
        return savedToken
    }
    
    // Session Keys
    private let tokenKey = "firebase_token"
    private let refreshTokenKey = "firebase_refresh_token"
    private let userIdKey = "saved_user_id"
    private let userFirstNameKey = "saved_user_firstName"
    private let userLastNameKey = "saved_user_lastName"
    private let userEmailKey = "saved_user_email"
    private let userPhoneKey = "saved_user_phone"
    private let userBirthDateKey = "saved_user_birthDate"
    private let userCreatedAtKey = "saved_user_createdAt"
    private let userProfileImageKey = "saved_user_profileImageUrl"
    private let rememberMeKey = "remember_me"
    
    init() {
        // Uygulama açıldığında kaydedilmiş oturumu kontrol et
        checkSavedSession()
    }
    
    // Kaydedilmiş oturumu kontrol et
    private func checkSavedSession() {
        let defaults = UserDefaults.standard
        
        // Beni hatırla aktif mi kontrol et
        guard defaults.bool(forKey: rememberMeKey) else {
            print("🔐 Beni hatırla kapalı - oturum yüklenmedi")
            return
        }
        
        // Token ve kullanıcı bilgileri var mı kontrol et
        guard let savedToken = defaults.string(forKey: tokenKey),
              let userId = defaults.string(forKey: userIdKey),
              let firstName = defaults.string(forKey: userFirstNameKey),
              let lastName = defaults.string(forKey: userLastNameKey),
              let email = defaults.string(forKey: userEmailKey),
              let phone = defaults.string(forKey: userPhoneKey) else {
            print("🔐 Kayıtlı oturum bulunamadı")
            return
        }
        
        self.refreshToken = defaults.string(forKey: refreshTokenKey)
        
        // Tarih bilgilerini al
        let birthDate = defaults.object(forKey: userBirthDateKey) as? Date ?? Date()
        let createdAt = defaults.object(forKey: userCreatedAtKey) as? Date ?? Date()
        
        // Kullanıcıyı oluştur ve oturumu aç
        let user = User(
            id: userId,
            firstName: firstName,
            lastName: lastName,
            birthDate: birthDate,
            email: email,
            phone: phone,
            profileImageUrl: defaults.string(forKey: userProfileImageKey),
            createdAt: createdAt
        )
        
        self.authToken = savedToken
        self.currentUser = user
        self.isLoggedIn = true
        
        print("✅ Kaydedilmiş oturum yüklendi: \(user.firstName) \(user.lastName) (ID: \(userId))")
        print("🔑 Token yüklendi (Karakter sayısı: \(savedToken.count))")
    }
    
    // Oturumu kaydet
    private func saveSession(user: User, token: String, refreshToken: String? = nil) {
        let defaults = UserDefaults.standard
        
        defaults.set(token, forKey: tokenKey)
        if let rt = refreshToken {
            defaults.set(rt, forKey: refreshTokenKey)
            self.refreshToken = rt
        }
        defaults.set(user.id, forKey: userIdKey)
        defaults.set(user.firstName, forKey: userFirstNameKey)
        defaults.set(user.lastName, forKey: userLastNameKey)
        defaults.set(user.email, forKey: userEmailKey)
        defaults.set(user.phone, forKey: userPhoneKey)
        defaults.set(user.birthDate, forKey: userBirthDateKey)
        defaults.set(user.createdAt, forKey: userCreatedAtKey)
        defaults.set(user.profileImageUrl, forKey: userProfileImageKey)
        defaults.set(true, forKey: rememberMeKey)
        
        // Hemen diske yaz
        defaults.synchronize()
        
        print("💾 Oturum kaydedildi ve senkronize edildi")
    }
    
    // Oturumu temizle
    private func clearSession() {
        let defaults = UserDefaults.standard
        
        defaults.removeObject(forKey: tokenKey)
        defaults.removeObject(forKey: refreshTokenKey)
        defaults.removeObject(forKey: userIdKey)
        defaults.removeObject(forKey: userFirstNameKey)
        defaults.removeObject(forKey: userLastNameKey)
        defaults.removeObject(forKey: userEmailKey)
        defaults.removeObject(forKey: userPhoneKey)
        defaults.removeObject(forKey: userBirthDateKey)
        defaults.removeObject(forKey: userCreatedAtKey)
        defaults.removeObject(forKey: userProfileImageKey)
        defaults.removeObject(forKey: rememberMeKey)
        
        // Hemen diske yaz
        defaults.synchronize()
        
        print("🗑️ Oturum temizlendi ve senkronize edildi")
    }

    // Kayıt Ol
    func register(firstName: String, lastName: String, birthDate: Date, email: String, phone: String, password: String) async -> Result<User, AuthError> {
        // Validation
        guard !firstName.isEmpty, !lastName.isEmpty else {
            return .failure(.emptyFields)
        }

        guard email.contains("@"), email.contains(".") else {
            return .failure(.invalidEmail)
        }

        guard phone.count >= 10 else {
            return .failure(.invalidPhone)
        }

        guard password.count >= 6 else {
            return .failure(.weakPassword)
        }

        // Firebase Authentication - Kullanıcı Oluştur
        let authResult = await createFirebaseUser(email: email, password: password)

        switch authResult {
        case .success(let uid):
            // Kullanıcı bilgilerini Firestore'a kaydet
            let user = User(
                id: uid,
                firstName: firstName,
                lastName: lastName,
                birthDate: birthDate,
                email: email,
                phone: phone,
                createdAt: Date()
            )

            let saveResult = await saveUserToFirestore(user: user)

            switch saveResult {
            case .success:
                self.currentUser = user
                self.isLoggedIn = true
                // Kayıt sonrası otomatik oturum kaydet
                saveSession(user: user, token: self.authToken ?? "", refreshToken: self.refreshToken)
                return .success(user)
            case .failure(let error):
                return .failure(error)
            }

        case .failure(let error):
            return .failure(error)
        }
    }

    // Giriş Yap
    func login(email: String, password: String, rememberMe: Bool) async -> Result<User, AuthError> {
        let result = await signInWithFirebase(email: email, password: password)

        switch result {
        case .success(let uid):
            // Kullanıcı bilgilerini Firestore'dan çek
            let userResult = await getUserFromFirestore(uid: uid)

            switch userResult {
            case .success(let user):
                self.currentUser = user
                self.isLoggedIn = true

                if rememberMe {
                    // Oturumu kaydet
                    saveSession(user: user, token: self.authToken ?? "", refreshToken: self.refreshToken)
                }

                return .success(user)

            case .failure(let error):
                return .failure(error)
            }

        case .failure(let error):
            return .failure(error)
        }
    }

    // Çıkış Yap
    func logout() {
        self.currentUser = nil
        self.isLoggedIn = false
        self.authToken = nil
        self.refreshToken = nil
        clearSession()
    }
    
    // Profil Güncelle
    func updateUserProfile(firstName: String, lastName: String, phone: String, profileImageUrl: String? = nil) async -> Result<User, AuthError> {
        guard var user = currentUser, let token = authToken else {
            return .failure(.custom("Oturum bulunamadı"))
        }
        
        // Verileri güncelle
        user.firstName = firstName
        user.lastName = lastName
        user.phone = phone
        if let url = profileImageUrl {
            user.profileImageUrl = url
        }
        
        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(user.id)?updateMask.fieldPaths=firstName&updateMask.fieldPaths=lastName&updateMask.fieldPaths=phone&updateMask.fieldPaths=profileImageUrl&key=\(FirebaseConfig.apiKey)") else {
            return .failure(.custom("Geçersiz URL"))
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let fields: [String: Any] = [
            "fields": [
                "firstName": ["stringValue": user.firstName],
                "lastName": ["stringValue": user.lastName],
                "phone": ["stringValue": user.phone],
                "profileImageUrl": ["stringValue": user.profileImageUrl ?? ""]
            ]
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: fields)
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return .failure(.custom("Profil güncellenemedi"))
            }
            
            // Başarılıysa yerel kullanıcıyı ve oturumu güncelle
            let updatedUser = user // Swift 6 uyumluluğu için sabit kopya
            await MainActor.run {
                self.currentUser = updatedUser
                saveSession(user: updatedUser, token: token)
            }
            
            return .success(user)
        } catch {
            return .failure(.custom("Bağlantı hatası: \(error.localizedDescription)"))
        }
    }

    // MARK: - Firebase REST API Calls

    private func createFirebaseUser(email: String, password: String) async -> Result<String, AuthError> {
        guard let url = URL(string: "\(FirebaseConfig.authURL)/accounts:signUp?key=\(FirebaseConfig.apiKey)") else {
            return .failure(.custom("Geçersiz URL"))
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15.0

        let body: [String: Any] = [
            "email": email,
            "password": password,
            "returnSecureToken": true
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.custom("Network error"))
            }

            if httpResponse.statusCode == 200 {
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let uid = json["localId"] as? String,
                   let token = json["idToken"] as? String {
                    self.authToken = token
                    self.refreshToken = json["refreshToken"] as? String
                    return .success(uid)
                }
            } else {
                // Hata mesajını parse et
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = json["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    if message.contains("EMAIL_EXISTS") {
                        return .failure(.emailAlreadyExists)
                    }
                }
            }

            return .failure(.custom("Kayıt başarısız"))
        } catch {
            return .failure(.custom("Network error: \(error.localizedDescription)"))
        }
    }

    private func signInWithFirebase(email: String, password: String) async -> Result<String, AuthError> {
        guard let url = URL(string: "\(FirebaseConfig.authURL)/accounts:signInWithPassword?key=\(FirebaseConfig.apiKey)") else {
            return .failure(.custom("Geçersiz URL"))
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15.0

        let body: [String: Any] = [
            "email": email,
            "password": password,
            "returnSecureToken": true
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.custom("Network error"))
            }

            if httpResponse.statusCode == 200 {
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let uid = json["localId"] as? String,
                   let token = json["idToken"] as? String {
                    self.authToken = token
                    self.refreshToken = json["refreshToken"] as? String
                    return .success(uid)
                }
            }

            return .failure(.invalidCredentials)
        } catch {
            return .failure(.custom("Network error: \(error.localizedDescription)"))
        }
    }

    private func saveUserToFirestore(user: User) async -> Result<Void, AuthError> {
        guard let token = authToken else {
            return .failure(.custom("No auth token"))
        }

        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(user.id)?key=\(FirebaseConfig.apiKey)") else {
            return .failure(.custom("Geçersiz URL"))
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        // Kullanıcıya özel QR kodu oluştur
        let qrCode = "OTOPARKIN-\(user.id)"
        let qrNumber = generateQRNumber(userId: user.id)
        
        let fields: [String: Any] = [
            "fields": [
                "firstName": ["stringValue": user.firstName],
                "lastName": ["stringValue": user.lastName],
                "email": ["stringValue": user.email],
                "phone": ["stringValue": user.phone],
                "birthDate": ["timestampValue": ISO8601DateFormatter().string(from: user.birthDate)],
                "createdAt": ["timestampValue": ISO8601DateFormatter().string(from: user.createdAt)],
                "qrCode": ["stringValue": qrCode],
                "qrNumber": ["stringValue": qrNumber],
                "qrCodeCreatedAt": ["timestampValue": ISO8601DateFormatter().string(from: Date())]
            ]
        ]

        request.httpBody = try? JSONSerialization.data(withJSONObject: fields)

        do {
            let (_, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return .failure(.custom("Kullanıcı kaydedilemedi"))
            }
            
            print("✅ Kullanıcı kaydedildi - QR No: \(qrNumber)")

            return .success(())
        } catch {
            return .failure(.custom("Network error: \(error.localizedDescription)"))
        }
    }
    
    // Kullanıcı ID'sinden 8 haneli benzersiz QR numarası oluştur
    private func generateQRNumber(userId: String) -> String {
        // userId'nin hash değerinden 8 haneli sayı üret
        let hash = abs(userId.hashValue)
        let number = hash % 100000000 // 8 haneli
        return String(format: "%08d", number)
    }

    private func getUserFromFirestore(uid: String) async -> Result<User, AuthError> {
        guard let token = authToken else {
            return .failure(.custom("No auth token"))
        }

        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(uid)?key=\(FirebaseConfig.apiKey)") else {
            return .failure(.custom("Geçersiz URL"))
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return .failure(.custom("Kullanıcı bilgileri alınamadı"))
            }

            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let fields = json["fields"] as? [String: Any] {

                let firstName = (fields["firstName"] as? [String: Any])?["stringValue"] as? String ?? ""
                let lastName = (fields["lastName"] as? [String: Any])?["stringValue"] as? String ?? ""
                let email = (fields["email"] as? [String: Any])?["stringValue"] as? String ?? ""
                let phone = (fields["phone"] as? [String: Any])?["stringValue"] as? String ?? ""
                let profileImageUrl = (fields["profileImageUrl"] as? [String: Any])?["stringValue"] as? String

                let dateFormatter = ISO8601DateFormatter()
                let birthDateStr = (fields["birthDate"] as? [String: Any])?["timestampValue"] as? String ?? ""
                let createdAtStr = (fields["createdAt"] as? [String: Any])?["timestampValue"] as? String ?? ""

                let birthDate = dateFormatter.date(from: birthDateStr) ?? Date()
                let createdAt = dateFormatter.date(from: createdAtStr) ?? Date()

                let user = User(
                    id: uid,
                    firstName: firstName,
                    lastName: lastName,
                    birthDate: birthDate,
                    email: email,
                    phone: phone,
                    profileImageUrl: (profileImageUrl?.isEmpty ?? true) ? nil : profileImageUrl,
                    createdAt: createdAt
                )

                return .success(user)
            }

            return .failure(.custom("Veri parse edilemedi veya eksik"))
        } catch {
            return .failure(.custom("Network error: \(error.localizedDescription)"))
        }
    // Token Yenileme (Refresh Token kullanarak yeni ID Token al)
    func refreshAccessToken() async -> Result<String, AuthError> {
        guard let refreshToken = self.refreshToken else {
            return .failure(.custom("Refresh token bulunamadı"))
        }

        guard let url = URL(string: "https://securetoken.googleapis.com/v1/token?key=\(FirebaseConfig.apiKey)") else {
            return .failure(.custom("Geçersiz URL"))
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        
        let bodyString = "grant_type=refresh_token&refresh_token=\(refreshToken)"
        request.httpBody = bodyString.data(using: .utf8)

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(.custom("Ağ hatası"))
            }

            if httpResponse.statusCode == 200 {
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let newToken = json["id_token"] as? String {
                    
                    await MainActor.run {
                        self.authToken = newToken
                        // Token'ı UserDefaults'a da güncelle
                        UserDefaults.standard.set(newToken, forKey: tokenKey)
                        if let newRT = json["refresh_token"] as? String {
                            self.refreshToken = newRT
                            UserDefaults.standard.set(newRT, forKey: refreshTokenKey)
                        }
                    }
                    
                    print("✅ Token başarıyla yenilendi")
                    return .success(newToken)
                }
            } else {
                if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = errorJson["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    print("❌ Token yenileme hatası: \(message)")
                    if message == "TOKEN_EXPIRED" || message == "USER_DISABLED" || message == "USER_NOT_FOUND" {
                        await MainActor.run { logout() }
                    }
                }
            }
            
            return .failure(.custom("Token yenilenemedi (HTTP \(httpResponse.statusCode))"))
        } catch {
            return .failure(.custom("Bağlantı hatası: \(error.localizedDescription)"))
        }
    }
}
