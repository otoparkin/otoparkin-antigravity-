import SwiftUI

struct ChangePasswordView: View {
    let userId: String
    let userEmail: String
    
    @Environment(\.dismiss) var dismiss
    
    @State private var currentPassword = ""
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    
    @State private var showCurrentPassword = false
    @State private var showNewPassword = false
    @State private var showConfirmPassword = false
    
    @State private var isLoading = false
    @State private var showError = false
    @State private var showSuccess = false
    @State private var errorMessage = ""
    
    // Password validation
    private var isPasswordLengthValid: Bool {
        newPassword.count >= 8
    }
    
    private var passwordsMatch: Bool {
        !confirmPassword.isEmpty && newPassword == confirmPassword
    }
    
    private var canSubmit: Bool {
        !currentPassword.isEmpty && isPasswordLengthValid && passwordsMatch
    }
    
    var body: some View {
        ZStack {
            Color(hex: "f8f6f6").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Main Content
                ScrollView {
                    VStack(spacing: 24) {
                        // Icon
                        iconSection
                        
                        // Description
                        descriptionSection
                        
                        // Password Fields
                        passwordFieldsSection
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 24)
                    .padding(.bottom, 120)
                }
                
                // Bottom Actions
                footerView
            }
        }
        .alert("Hata", isPresented: $showError) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .alert("Başarılı", isPresented: $showSuccess) {
            Button("Tamam") {
                dismiss()
            }
        } message: {
            Text("Şifreniz başarıyla güncellendi!")
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        ZStack {
            Color.white.opacity(0.9)
                .background(.ultraThinMaterial)
            
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 48, height: 48)
                }
                
                Spacer()
                
                Text("Şifre Yenile")
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.3)
                
                Spacer()
                
                Color.clear.frame(width: 48, height: 48)
            }
            .padding(.horizontal, 8)
        }
        .frame(height: 56)
        .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 2)
    }
    
    // MARK: - Icon Section
    private var iconSection: some View {
        ZStack {
            Circle()
                .fill(Color.brandOrange.opacity(0.1))
                .frame(width: 64, height: 64)
            
            Image(systemName: "lock.rotation")
                .font(.system(size: 28))
                .foregroundColor(.brandOrange)
        }
        .padding(.top, 8)
    }
    
    // MARK: - Description Section
    private var descriptionSection: some View {
        Text("Hesabınızın güvenliği için lütfen güçlü bir şifre oluşturun.")
            .font(.system(size: 14))
            .foregroundColor(.gray)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 24)
    }
    
    // MARK: - Password Fields Section
    private var passwordFieldsSection: some View {
        VStack(spacing: 20) {
            // Current Password
            PasswordField(
                label: "Mevcut Şifre",
                placeholder: "Mevcut şifrenizi giriniz",
                text: $currentPassword,
                isVisible: $showCurrentPassword
            )
            
            // New Password
            VStack(alignment: .leading, spacing: 8) {
                PasswordField(
                    label: "Yeni Şifre",
                    placeholder: "Yeni şifrenizi giriniz",
                    text: $newPassword,
                    isVisible: $showNewPassword
                )
                
                // Password Strength Indicator
                HStack(spacing: 8) {
                    Image(systemName: isPasswordLengthValid ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 14))
                        .foregroundColor(isPasswordLengthValid ? .green : .gray.opacity(0.4))
                    
                    Text("En az 8 karakter")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                .padding(.leading, 4)
            }
            
            // Confirm Password
            VStack(alignment: .leading, spacing: 8) {
                PasswordField(
                    label: "Yeni Şifreyi Tekrarla",
                    placeholder: "Yeni şifrenizi tekrar giriniz",
                    text: $confirmPassword,
                    isVisible: $showConfirmPassword
                )
                
                // Password Match Indicator
                if !confirmPassword.isEmpty {
                    HStack(spacing: 6) {
                        Image(systemName: passwordsMatch ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .font(.system(size: 12))
                        
                        Text(passwordsMatch ? "Şifreler eşleşiyor" : "Şifreler eşleşmiyor")
                            .font(.system(size: 11))
                    }
                    .foregroundColor(passwordsMatch ? .green : .red)
                    .padding(.leading, 4)
                }
            }
        }
    }
    
    // MARK: - Footer
    private var footerView: some View {
        VStack(spacing: 12) {
            // Update Button
            Button(action: changePassword) {
                ZStack {
                    if isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Text("Şifreyi Güncelle")
                            .font(.system(size: 16, weight: .semibold))
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                .background(canSubmit ? Color.brandOrange : Color.gray.opacity(0.4))
                .cornerRadius(12)
                .shadow(color: canSubmit ? Color.brandOrange.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
            }
            .disabled(!canSubmit || isLoading)
            
            // Cancel Button
            Button(action: { dismiss() }) {
                Text("İptal")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity)
                    .frame(height: 48)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(
            Color.white
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: -5)
        )
    }
    
    // MARK: - Change Password
    private func changePassword() {
        // Validation
        guard isPasswordLengthValid else {
            errorMessage = "Yeni şifre en az 8 karakter olmalıdır"
            showError = true
            return
        }
        
        guard passwordsMatch else {
            errorMessage = "Şifreler eşleşmiyor"
            showError = true
            return
        }
        
        isLoading = true
        
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        Task {
            // 1. Verify current password
            let loginResult = await verifyCurrentPassword()
            
            guard case .success = loginResult else {
                await MainActor.run {
                    isLoading = false
                    errorMessage = "Mevcut şifreniz yanlış"
                    showError = true
                }
                return
            }
            
            // 2. Update password
            let changeResult = await updatePasswordInFirebase()
            
            await MainActor.run {
                isLoading = false
                
                switch changeResult {
                case .success:
                    // 3. Save password change date
                    Task {
                        await savePasswordChangeDate()
                    }
                    
                    let successGenerator = UINotificationFeedbackGenerator()
                    successGenerator.notificationOccurred(.success)
                    
                    showSuccess = true
                    
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
    
    private func verifyCurrentPassword() async -> Result<Void, Error> {
        let url = URL(string: "\(FirebaseConfig.authURL)/accounts:signInWithPassword?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "email": userEmail,
            "password": currentPassword,
            "returnSecureToken": true
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return .failure(NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Doğrulama başarısız"]))
            }
            
            return .success(())
        } catch {
            return .failure(error)
        }
    }
    
    private func updatePasswordInFirebase() async -> Result<Void, Error> {
        // First get token with current credentials
        let url = URL(string: "\(FirebaseConfig.authURL)/accounts:signInWithPassword?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let body: [String: Any] = [
            "email": userEmail,
            "password": currentPassword,
            "returnSecureToken": true
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let idToken = json["idToken"] as? String else {
                return .failure(NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Token alınamadı"]))
            }
            
            // Now update password
            let updateUrl = URL(string: "\(FirebaseConfig.authURL)/accounts:update?key=\(FirebaseConfig.apiKey)")!
            
            var updateRequest = URLRequest(url: updateUrl)
            updateRequest.httpMethod = "POST"
            updateRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            let updateBody: [String: Any] = [
                "idToken": idToken,
                "password": newPassword,
                "returnSecureToken": true
            ]
            
            updateRequest.httpBody = try? JSONSerialization.data(withJSONObject: updateBody)
            
            let (_, updateResponse) = try await URLSession.shared.data(for: updateRequest)
            
            guard let httpResponse = updateResponse as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                return .failure(NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Şifre değiştirilemedi"]))
            }
            
            return .success(())
        } catch {
            return .failure(error)
        }
    }
    
    private func savePasswordChangeDate() async {
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let now = Date()
        let formatter = ISO8601DateFormatter()
        
        let fields: [String: Any] = [
            "fields": [
                "lastPasswordChange": ["timestampValue": formatter.string(from: now)]
            ]
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: fields)
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                print("✅ Şifre değişiklik tarihi kaydedildi: \(now)")
            }
        } catch {
            print("❌ Tarih kaydedilemedi: \(error)")
        }
    }
}

// MARK: - Password Field Component
struct PasswordField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    @Binding var isVisible: Bool
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.primary)
            
            HStack(spacing: 12) {
                if isVisible {
                    TextField(placeholder, text: $text)
                        .font(.system(size: 16))
                        .focused($isFocused)
                } else {
                    SecureField(placeholder, text: $text)
                        .font(.system(size: 16))
                        .focused($isFocused)
                }
                
                Button(action: { isVisible.toggle() }) {
                    Image(systemName: isVisible ? "eye.fill" : "eye.slash.fill")
                        .font(.system(size: 16))
                        .foregroundColor(.gray.opacity(0.6))
                }
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isFocused ? Color.brandOrange : Color.gray.opacity(0.2), lineWidth: isFocused ? 2 : 1)
            )
            .shadow(color: isFocused ? Color.brandOrange.opacity(0.1) : .black.opacity(0.02), radius: 8, x: 0, y: 2)
            .animation(.easeInOut(duration: 0.2), value: isFocused)
        }
    }
}
