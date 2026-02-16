import SwiftUI

struct ForgotPasswordView: View {
    @Environment(\.dismiss) var dismiss
    @State private var emailOrPhone = ""
    @State private var isLoading = false
    @State private var showSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""
    
    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color(hex: "fafafa").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Spacer for header
                Spacer().frame(height: 80)
                
                // Icon
                ZStack {
                    // Blur effect
                    Circle()
                        .fill(Color.brandOrange.opacity(0.2))
                        .frame(width: 120, height: 120)
                        .blur(radius: 20)
                    
                    // Main circle
                    Circle()
                        .fill(Color.brandOrange.opacity(0.1))
                        .frame(width: 100, height: 100)
                        .overlay(
                            Image(systemName: "lock.rotation")
                                .font(.system(size: 45))
                                .foregroundColor(.brandOrange)
                        )
                }
                .padding(.bottom, 32)
                
                // Title Section
                VStack(spacing: 12) {
                    Text("Şifreni mi Unuttun?")
                        .font(.system(size: 28, weight: .bold))
                        .tracking(-0.5)
                    
                    Text("Endişelenme! Hesabınla ilişkili e-posta adresini veya telefon numaranı gir, sana şifreni sıfırlaman için bir bağlantı gönderelim.")
                        .font(.system(size: 15))
                        .foregroundColor(Color(hex: "666666"))
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
                
                // Form
                VStack(alignment: .leading, spacing: 8) {
                    Text("E-posta veya Telefon")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(Color(hex: "666666"))
                        .padding(.leading, 4)
                    
                    HStack(spacing: 12) {
                        Image(systemName: "envelope.fill")
                            .font(.system(size: 16))
                            .foregroundColor(.gray)
                            .frame(width: 20)
                        
                        TextField("ornek@email.com veya 05XX...", text: $emailOrPhone)
                            .font(.system(size: 15, weight: .medium))
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                    )
                }
                .padding(.horizontal, 24)
                
                // Send Button
                Button(action: sendResetLink) {
                    ZStack {
                        HStack(spacing: 8) {
                            Text("Bağlantı Gönder")
                                .font(.system(size: 17, weight: .bold))
                            
                            Image(systemName: "paperplane.fill")
                                .font(.system(size: 14))
                        }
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
                    .shadow(color: Color.brandOrange.opacity(0.3), radius: 12, x: 0, y: 6)
                }
                .disabled(isLoading || emailOrPhone.isEmpty)
                .padding(.horizontal, 24)
                .padding(.top, 24)
                
                Spacer()
                
                // Login Link
                HStack(spacing: 4) {
                    Text("Şifreni hatırladın mı?")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "666666"))
                    
                    Button(action: { dismiss() }) {
                        Text("Giriş Yap")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.brandOrange)
                    }
                }
                .padding(.bottom, 40)
            }
            
            // Fixed Header
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                        .background(Color.white)
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                        .overlay(
                            Circle()
                                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                        )
                }
                
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 50)
        }
        .navigationBarHidden(true)
        .alert("Başarılı!", isPresented: $showSuccess) {
            Button("Tamam", role: .cancel) { dismiss() }
        } message: {
            Text("Şifre sıfırlama bağlantısı gönderildi. Lütfen e-posta kutunuzu kontrol edin.")
        }
        .alert("Hata", isPresented: $showError) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    func sendResetLink() {
        guard !emailOrPhone.isEmpty else {
            errorMessage = "Lütfen e-posta veya telefon numarası girin"
            showError = true
            return
        }
        
        isLoading = true
        
        // Simulate API call
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
            isLoading = false
            showSuccess = true
        }
    }
}

#Preview {
    ForgotPasswordView()
}
