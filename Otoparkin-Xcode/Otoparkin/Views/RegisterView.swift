import SwiftUI

struct RegisterView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    @State private var fullName = ""
    @State private var email = ""
    @State private var phone = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var showPassword = false
    @State private var acceptedTerms = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isLoading = false
    @State private var showKVKK = false
    @Binding var isLoggedIn: Bool
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color.white.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 0) {
                    // Spacer for header
                    Spacer().frame(height: 120)
                    
                    // Title Section
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Aramıza Katıl")
                            .font(.system(size: 28, weight: .bold))
                            .tracking(-0.5)
                        
                        Text("Hızlıca otopark bulmak için hemen hesap oluştur.")
                            .font(.system(size: 15))
                            .foregroundColor(Color(hex: "666666"))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                    
                    // Form Fields
                    VStack(spacing: 16) {
                        // Ad Soyad
                        StitchTextField(
                            title: "Ad Soyad",
                            placeholder: "Adın Soyadın",
                            icon: "person.fill",
                            text: $fullName
                        )
                        
                        // E-posta
                        StitchTextField(
                            title: "E-posta Adresi",
                            placeholder: "ornek@email.com",
                            icon: "envelope.fill",
                            text: $email,
                            keyboardType: .emailAddress
                        )
                        
                        // Telefon
                        StitchTextField(
                            title: "Telefon Numarası",
                            placeholder: "(5XX) XXX XX XX",
                            icon: "phone.fill",
                            text: $phone,
                            keyboardType: .phonePad
                        )
                        
                        // Şifre
                        StitchPasswordField(
                            title: "Şifre",
                            placeholder: "En az 6 karakter",
                            text: $password,
                            showPassword: $showPassword
                        )
                        
                        // Şifre Tekrar
                        StitchPasswordField(
                            title: "Şifre Tekrarı",
                            placeholder: "Şifreni tekrar gir",
                            text: $confirmPassword,
                            showPassword: .constant(false),
                            showToggle: false
                        )
                    }
                    .padding(.horizontal, 24)
                    
                    // Terms Checkbox
                    Button(action: { 
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                            acceptedTerms.toggle()
                        }
                    }) {
                        HStack(alignment: .center, spacing: 14) {
                            // Professional Checkbox Design
                            ZStack {
                                RoundedRectangle(cornerRadius: 6)
                                    .fill(acceptedTerms ? Color.brandOrange : Color.clear)
                                    .frame(width: 24, height: 24)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 6)
                                            .stroke(acceptedTerms ? Color.brandOrange : Color.gray.opacity(0.3), lineWidth: 1.5)
                                    )
                                
                                if acceptedTerms {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundColor(.white)
                                }
                            }
                            
                            // Rich Text with Links
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Üyelik oluşturarak")
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                
                                HStack(spacing: 0) {
                                    Button(action: { showKVKK = true }) {
                                        Text("Kullanım Koşulları ve Gizlilik Politikası")
                                            .font(.system(size: 13, weight: .bold))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    Text("'nı kabul etmiş olursunuz.")
                                        .font(.system(size: 13))
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            Spacer()
                        }
                        .padding(.vertical, 12)
                        .padding(.horizontal, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(acceptedTerms ? Color.brandOrange.opacity(0.05) : Color.clear)
                        )
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 24)
                    .padding(.top, 12)
                    
                    // Register Button
                    Button(action: register) {
                        ZStack {
                            Text("Hesap Oluştur")
                                .font(.system(size: 17, weight: .bold))
                                .foregroundColor(.white)
                                .opacity(isLoading ? 0 : 1)
                            
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.brandOrange)
                        .cornerRadius(16)
                        .shadow(color: Color.brandOrange.opacity(0.25), radius: 12, x: 0, y: 6)
                    }
                    .disabled(isLoading)
                    .padding(.horizontal, 24)
                    .padding(.top, 24)
                    
                        // Social Buttons removed per user request
                    
                    // Login Link
                    HStack(spacing: 4) {
                        Text("Zaten bir hesabın var mı?")
                            .font(.system(size: 14))
                            .foregroundColor(Color(hex: "666666"))
                        
                        Button(action: { dismiss() }) {
                            Text("Giriş Yap")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.brandOrange)
                        }
                    }
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                }
            }
            
            // Fixed Header
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                        .background(Color(hex: "f8f9fa"))
                        .clipShape(Circle())
                }
                
                Spacer()
                
                Text("Kayıt Ol")
                    .font(.system(size: 17, weight: .bold))
                
                Spacer()
                
                // Placeholder for balance
                Color.clear.frame(width: 40, height: 40)
            }
            .padding(.horizontal, 16)
            .padding(.top, 60)
            .padding(.bottom, 12)
            .background(Color.white.opacity(0.98))
        }
        .navigationBarHidden(true)
        .alert("Hata", isPresented: $showError) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .sheet(isPresented: $showKVKK) {
            KVKKView()
        }
    }
    
    func register() {
        // Validation
        if !acceptedTerms {
            errorMessage = "Lütfen kullanım koşullarını kabul edin"
            showError = true
            return
        }
        
        if password != confirmPassword {
            errorMessage = "Şifreler eşleşmiyor"
            showError = true
            return
        }
        
        if password.count < 6 {
            errorMessage = "Şifre en az 6 karakter olmalıdır"
            showError = true
            return
        }
        
        isLoading = true
        
        // Parse name
        let nameParts = fullName.components(separatedBy: " ")
        let firstName = nameParts.first ?? ""
        let lastName = nameParts.dropFirst().joined(separator: " ")
        
        Task {
            let result = await authService.register(
                firstName: firstName,
                lastName: lastName,
                birthDate: Date(),
                email: email,
                phone: phone,
                password: password
            )
            
            await MainActor.run {
                isLoading = false
                switch result {
                case .success:
                    isLoggedIn = true
                    dismiss()
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showError = true
                }
            }
        }
    }
}

// MARK: - Stitch TextField Component
struct StitchTextField: View {
    let title: String
    let placeholder: String
    let icon: String
    @Binding var text: String
    var keyboardType: UIKeyboardType = .default
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
            
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.gray)
                    .frame(width: 20)
                
                TextField(placeholder, text: $text)
                    .font(.system(size: 15, weight: .medium))
                    .keyboardType(keyboardType)
                    .autocapitalization(keyboardType == .emailAddress ? .none : .words)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color(hex: "f8f9fa"))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
        }
    }
}

// MARK: - Stitch Password Field Component
struct StitchPasswordField: View {
    let title: String
    let placeholder: String
    @Binding var text: String
    @Binding var showPassword: Bool
    var showToggle: Bool = true
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
            
            HStack(spacing: 12) {
                Image(systemName: "lock.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.gray)
                    .frame(width: 20)
                
                if showPassword {
                    TextField(placeholder, text: $text)
                        .font(.system(size: 15, weight: .medium))
                } else {
                    SecureField(placeholder, text: $text)
                        .font(.system(size: 15, weight: .medium))
                }
                
                if showToggle {
                    Button(action: { showPassword.toggle() }) {
                        Image(systemName: showPassword ? "eye.fill" : "eye.slash.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.gray)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color(hex: "f8f9fa"))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
        }
    }
}
