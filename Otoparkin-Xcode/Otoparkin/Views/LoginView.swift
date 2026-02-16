import SwiftUI

struct LoginView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    @State private var emailOrPhone = ""
    @State private var password = ""
    @State private var showPassword = false
    @State private var showRegister = false
    @State private var showForgotPassword = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isLoading = false
    @Binding var isLoggedIn: Bool
    @Environment(\.dismiss) var dismiss

    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Orange Header with Logo
                VStack(spacing: 0) {
                    // Header bar with back button
                    HStack {
                        Button(action: { dismiss() }) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 20, weight: .medium))
                                .foregroundColor(.white)
                                .frame(width: 40, height: 40)
                                .background(Color.white.opacity(0.15))
                                .clipShape(Circle())
                        }
                        
                        Spacer()
                        
                        Text("Giriş Yap")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        // Placeholder for balance
                        Color.clear.frame(width: 40, height: 40)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 60)
                    .padding(.bottom, 20)
                    
                    // Logo
                    Image("LoginLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(height: 50)
                        .padding(.bottom, 24)
                }
                .background(Color.brandOrange)
                .clipShape(RoundedCorner(radius: 32, corners: [.bottomLeft, .bottomRight]))
                .shadow(color: Color.brandOrange.opacity(0.3), radius: 20, x: 0, y: 10)
                
                // Scrollable Content
                ScrollView {
                    VStack(spacing: 0) {
                        // Title Section
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Hoş Geldin!")
                                .font(.system(size: 28, weight: .bold))
                                .tracking(-0.5)
                                .foregroundColor(Color(hex: "181311"))
                            
                            Text("Otopark bulmaya kaldığın yerden devam etmek için giriş yap.")
                                .font(.system(size: 15))
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 24)
                        .padding(.top, 28)
                        .padding(.bottom, 24)
                        
                        // Form Fields
                        VStack(spacing: 20) {
                            // E-posta veya Telefon
                            VStack(alignment: .leading, spacing: 6) {
                                Text("E-posta veya Telefon")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Color(hex: "181311"))
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 18))
                                        .foregroundColor(.gray)
                                    
                                    TextField("E-posta veya telefon numarası", text: $emailOrPhone)
                                        .font(.system(size: 16, weight: .medium))
                                        .autocapitalization(.none)
                                        .keyboardType(.emailAddress)
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 56)
                                .background(Color(hex: "f8f8f8"))
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                                )
                            }
                            
                            // Şifre
                            VStack(alignment: .leading, spacing: 6) {
                                Text("Şifre")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(Color(hex: "181311"))
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 18))
                                        .foregroundColor(.gray)
                                    
                                    if showPassword {
                                        TextField("Şifreniz", text: $password)
                                            .font(.system(size: 16, weight: .medium))
                                    } else {
                                        SecureField("Şifreniz", text: $password)
                                            .font(.system(size: 16, weight: .medium))
                                    }
                                    
                                    Button(action: { showPassword.toggle() }) {
                                        Image(systemName: showPassword ? "eye.fill" : "eye.slash.fill")
                                            .font(.system(size: 18))
                                            .foregroundColor(.gray)
                                    }
                                }
                                .padding(.horizontal, 16)
                                .frame(height: 56)
                                .background(Color(hex: "f8f8f8"))
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                                )
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Forgot Password
                        HStack {
                            Spacer()
                            Button(action: {
                                showForgotPassword = true
                            }) {
                                Text("Şifremi unuttum?")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.brandOrange)
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 12)
                        
                        // Login Button
                        Button(action: login) {
                            ZStack {
                                Text("Giriş Yap")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.white)
                                    .opacity(isLoading ? 0 : 1)
                                
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.brandOrange)
                            .cornerRadius(16)
                            .shadow(color: Color.brandOrange.opacity(0.25), radius: 12, x: 0, y: 6)
                        }
                        .disabled(isLoading)
                        .padding(.horizontal, 24)
                        .padding(.top, 20)
                        
                        // Social Buttons removed per user request
                        
                        // Register Link
                        HStack(spacing: 4) {
                            Text("Hesabın yok mu?")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                            
                            Button(action: { showRegister = true }) {
                                Text("Kayıt Ol")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.brandOrange)
                            }
                        }
                        .padding(.top, 32)
                        .padding(.bottom, 40)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showRegister) {
            RegisterView(isLoggedIn: $isLoggedIn)
                .environmentObject(authService)
        }
        .sheet(isPresented: $showForgotPassword) {
            ForgotPasswordView()
        }
        .alert("Hata", isPresented: $showError) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    func login() {
        isLoading = true
        Task {
            let result = await authService.login(email: emailOrPhone, password: password, rememberMe: true)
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

