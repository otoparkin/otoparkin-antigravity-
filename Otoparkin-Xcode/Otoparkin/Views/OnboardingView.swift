import SwiftUI

struct OnboardingView: View {
    @Binding var isCompleted: Bool
    @State private var currentPage = 0
    @State private var isAnimating = false
    
    private let totalPages = 5
    
    var body: some View {
        ZStack {
            // Background
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Content Area
                TabView(selection: $currentPage) {
                    // Page 1 - Hoş Geldiniz
                    OnboardingPage1()
                        .tag(0)
                    
                    // Page 2
                    OnboardingPage2()
                        .tag(1)
                    
                    // Page 3
                    OnboardingPage3()
                        .tag(2)
                    
                    // Page 4
                    OnboardingPage4()
                        .tag(3)
                    
                    // Page 5
                    OnboardingPage5()
                        .tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: currentPage)
                
                // Bottom Section
                VStack(spacing: 24) {
                    // Page Indicators
                    HStack(spacing: 8) {
                        ForEach(0..<totalPages, id: \.self) { index in
                            Capsule()
                                .fill(index == currentPage ? Color.brandOrange : Color.gray.opacity(0.2))
                                .frame(width: index == currentPage ? 32 : 8, height: 8)
                                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: currentPage)
                        }
                    }
                    
                    // Buttons
                    VStack(spacing: 12) {
                        // İleri / Hemen Başla Button
                        Button(action: {
                            nextPage()
                        }) {
                            HStack(spacing: 8) {
                                if currentPage == totalPages - 1 {
                                    Image(systemName: "person.badge.plus")
                                        .font(.system(size: 18, weight: .bold))
                                }
                                
                                Text(currentPage == totalPages - 1 ? "Hemen Başla" : "İleri")
                                    .font(.system(size: 18, weight: .bold))
                                
                                if currentPage != totalPages - 1 {
                                    Image(systemName: "arrow.right")
                                        .font(.system(size: 16, weight: .bold))
                                }
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.brandOrange)
                            .cornerRadius(28)
                            .shadow(color: Color.brandOrange.opacity(0.3), radius: 12, x: 0, y: 6)
                        }
                        .scaleEffect(isAnimating ? 0.98 : 1.0)
                        
                        // Atla Button
                        if currentPage < totalPages - 1 {
                            Button(action: {
                                completeOnboarding()
                            }) {
                                Text("Atla")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.gray)
                            }
                        }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 40)
            }
        }
    }
    
    private func nextPage() {
        // Haptic feedback
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        // Button animation
        withAnimation(.easeInOut(duration: 0.1)) {
            isAnimating = true
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            withAnimation(.easeInOut(duration: 0.1)) {
                isAnimating = false
            }
        }
        
        if currentPage < totalPages - 1 {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                currentPage += 1
            }
        } else {
            completeOnboarding()
        }
    }
    
    private func completeOnboarding() {
        // Onboarding tamamlandı olarak kaydet
        UserDefaults.standard.set(true, forKey: "hasCompletedOnboarding")
        
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        withAnimation(.easeInOut(duration: 0.3)) {
            isCompleted = true
        }
    }
}

// MARK: - Page 1: Hoş Geldiniz
struct OnboardingPage1: View {
    var body: some View {
        VStack(spacing: 0) {
            // Top Section with Logo
            ZStack {
                // Background Shape
                RoundedRectangle(cornerRadius: 40)
                    .fill(Color.brandOrange.opacity(0.05))
                    .frame(maxWidth: .infinity)
                    .frame(height: UIScreen.main.bounds.height * 0.5)
                    .offset(y: -50)
                
                // Glow Effect
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 256, height: 256)
                    .blur(radius: 60)
                
                // Logo Container
                ZStack {
                    RoundedRectangle(cornerRadius: 48)
                        .fill(Color.white)
                        .frame(width: 220, height: 220)
                        .shadow(color: Color.brandOrange.opacity(0.2), radius: 30, x: 0, y: 10)
                    
                    // Logo
                    Image("OnboardingLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 160, height: 160)
                }
            }
            .frame(maxHeight: .infinity)
            
            // Text Section
            VStack(spacing: 12) {
                Text("Hoş Geldiniz!")
                    .font(.system(size: 36, weight: .heavy))
                    .foregroundColor(.primary)
                
                Text("Konumuna en yakın boş park yerlerini saniyeler içinde gör ve zaman kazan.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Page 2: Yakındaki Otoparkları Bul
struct OnboardingPage2: View {
    var body: some View {
        VStack(spacing: 0) {
            // Top Section with Map Preview
            ZStack {
                // Background Shape
                RoundedRectangle(cornerRadius: 40)
                    .fill(Color.brandOrange.opacity(0.05))
                    .frame(maxWidth: .infinity)
                    .frame(height: UIScreen.main.bounds.height * 0.55)
                    .offset(y: -30)
                
                // Map Preview Container
                ZStack(alignment: .bottom) {
                    // Map Image
                    AsyncImage(url: URL(string: "https://lh3.googleusercontent.com/aida-public/AB6AXuCRee-zHAh2w7M-fajBFPk0wwNmDC9xaolJMdEGUC97zvzVcC3kOqGH8Uv2zlFfFongHBbCPa3taVaVVptfE6IXhEAe4_Ob-l5RzGQJa9ORwFAlNKjMVRJ1LR2ygCSQDaRFNA_DUP8HCVj75WYrKd6VyfPKoRPRCKwpyhM046zE5lXrkdO5SNjdkjY-PyLbR1N5I-enDDWmbs2Ldc8NYQJ1cHz-185iotKnMFIgxlm5xuHW8G_4EhaKId5VSx76hVP6iImjwQlui7A")) { phase in
                        switch phase {
                        case .empty:
                            RoundedRectangle(cornerRadius: 40)
                                .fill(Color.gray.opacity(0.1))
                                .overlay(
                                    Image(systemName: "map.fill")
                                        .font(.system(size: 60))
                                        .foregroundColor(.brandOrange.opacity(0.3))
                                )
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        case .failure:
                            RoundedRectangle(cornerRadius: 40)
                                .fill(Color.gray.opacity(0.1))
                                .overlay(
                                    Image(systemName: "map.fill")
                                        .font(.system(size: 60))
                                        .foregroundColor(.brandOrange.opacity(0.3))
                                )
                        @unknown default:
                            EmptyView()
                        }
                    }
                    .frame(width: UIScreen.main.bounds.width - 48, height: UIScreen.main.bounds.height * 0.45)
                    .clipShape(RoundedRectangle(cornerRadius: 40))
                    .shadow(color: Color.brandOrange.opacity(0.15), radius: 30, x: 0, y: 15)
                    .overlay(
                        RoundedRectangle(cornerRadius: 40)
                            .stroke(Color.white, lineWidth: 4)
                    )
                    
                    // Parking Card Overlay
                    HStack(spacing: 12) {
                        // Icon
                        ZStack {
                            Circle()
                                .fill(Color.brandOrange.opacity(0.1))
                                .frame(width: 40, height: 40)
                            
                            Image(systemName: "car.fill")
                                .font(.system(size: 16))
                                .foregroundColor(.brandOrange)
                        }
                        
                        // Info
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Merkez Otopark")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.primary)
                            
                            Text("120m uzakta • ₺25/saat")
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                        
                        Spacer()
                        
                        // Navigation Button
                        ZStack {
                            Circle()
                                .fill(Color.brandOrange)
                                .frame(width: 32, height: 32)
                            
                            Image(systemName: "location.fill")
                                .font(.system(size: 14))
                                .foregroundColor(.white)
                        }
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 20)
                            .fill(Color.white.opacity(0.95))
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    )
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
                .padding(.top, 20)
            }
            .frame(maxHeight: .infinity)
            
            // Text Section
            VStack(spacing: 12) {
                Text("Yakındaki Otoparkları Bul")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                
                Text("Konumuna en yakın boş park yerlerini saniyeler içinde gör ve zaman kazan.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Page 3: Rahatça Ödeme Yap
struct OnboardingPage3: View {
    var body: some View {
        VStack(spacing: 0) {
            // Top Section with Phone Mockup
            ZStack {
                // Background Shape
                RoundedRectangle(cornerRadius: 40)
                    .fill(Color.brandOrange.opacity(0.05))
                    .frame(maxWidth: .infinity)
                    .frame(height: UIScreen.main.bounds.height * 0.55)
                    .offset(y: -30)
                
                // Decorative Circles
                Circle()
                    .fill(Color.brandOrange.opacity(0.05))
                    .frame(width: 128, height: 128)
                    .blur(radius: 30)
                    .offset(x: 80, y: -100)
                
                Circle()
                    .fill(Color.orange.opacity(0.1))
                    .frame(width: 160, height: 160)
                    .blur(radius: 40)
                    .offset(x: -60, y: 80)
                
                // Phone Mockup
                ZStack {
                    // Phone Frame
                    RoundedRectangle(cornerRadius: 40)
                        .fill(Color.white)
                        .frame(width: 200, height: 340)
                        .shadow(color: .black.opacity(0.15), radius: 30, x: 0, y: 15)
                        .overlay(
                            RoundedRectangle(cornerRadius: 40)
                                .stroke(Color.gray.opacity(0.1), lineWidth: 6)
                        )
                    
                    // Notch
                    RoundedRectangle(cornerRadius: 10)
                        .fill(Color.gray.opacity(0.1))
                        .frame(width: 80, height: 24)
                        .offset(y: -150)
                    
                    // Phone Content
                    VStack(spacing: 16) {
                        // Header
                        HStack {
                            ZStack {
                                Circle()
                                    .fill(Color.brandOrange.opacity(0.1))
                                    .frame(width: 32, height: 32)
                                
                                Image(systemName: "car.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.brandOrange)
                            }
                            
                            Spacer()
                            
                            VStack(alignment: .trailing, spacing: 0) {
                                Text("TUTAR")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundColor(.gray)
                                Text("₺35.00")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.primary)
                            }
                        }
                        .padding(.horizontal, 16)
                        
                        // QR Code
                        ZStack {
                            RoundedRectangle(cornerRadius: 16)
                                .fill(Color.white)
                                .frame(width: 120, height: 120)
                                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                            
                            Image(systemName: "qrcode")
                                .font(.system(size: 80))
                                .foregroundColor(.primary)
                        }
                        
                        // Scan Button
                        HStack(spacing: 6) {
                            Image(systemName: "viewfinder")
                                .font(.system(size: 14))
                            Text("Okut ve Öde")
                                .font(.system(size: 12, weight: .bold))
                        }
                        .foregroundColor(.brandOrange)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.brandOrange.opacity(0.1))
                        .cornerRadius(20)
                    }
                    .padding(.top, 30)
                    
                    // Güvenli Badge
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 14))
                        Text("Güvenli")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(Color.green)
                    .cornerRadius(16)
                    .rotationEffect(.degrees(12))
                    .offset(x: 90, y: -80)
                    .shadow(color: .green.opacity(0.3), radius: 8, x: 0, y: 4)
                    
                    // İşlem Süresi Badge
                    HStack(spacing: 8) {
                        ZStack {
                            Circle()
                                .fill(Color.brandOrange)
                                .frame(width: 28, height: 28)
                            
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.white)
                        }
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text("İşlem Süresi")
                                .font(.system(size: 8))
                                .foregroundColor(.gray)
                            Text("3 Saniye")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.primary)
                        }
                    }
                    .padding(10)
                    .background(Color.white)
                    .cornerRadius(16)
                    .rotationEffect(.degrees(-6))
                    .offset(x: -80, y: 100)
                    .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                }
                .scaleEffect(0.95)
            }
            .frame(maxHeight: .infinity)
            
            // Text Section
            VStack(spacing: 12) {
                Text("Rahatça Ödeme Yap")
                    .font(.system(size: 28, weight: .heavy))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                
                Text("Nakit veya kart arama derdine son. QR kodunu okutarak ödemeni saniyeler içinde güvenle tamamla.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Page 4: Kolayca Yerini Ayırt
struct OnboardingPage4: View {
    var body: some View {
        VStack(spacing: 0) {
            // Top Section with Map Pin Illustration
            ZStack {
                // Background Blob
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 256, height: 256)
                    .blur(radius: 60)
                
                // Map Pin Image
                AsyncImage(url: URL(string: "https://lh3.googleusercontent.com/aida-public/AB6AXuCeqTU5bMIbhX9vp_-ms5YRccR49pvMdyAmqw6wP4xXqKqnjb6VdnEy_vIBnWAbr5Oje7n-XckpFJZL1NrNSWit1riWG1qBfzejlJmN2xKLNW5vIeQJtR-fmo2YA0kHLgpZJJiWUopCff6mN6LMGHSUQJUyagCqJ74pjqqpY01ZhL1JWYqkplV-OtqvaY7sWxAeadMEQR4GcyR4kUWD0eu33PaILsp-A5O2SAECt-e0rhz2kyjnM01q6ouOU_uosLtuiCR8gu1I1VM")) { phase in
                    switch phase {
                    case .empty:
                        ZStack {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(Color.gray.opacity(0.1))
                                .frame(width: 280, height: 280)
                            
                            Image(systemName: "mappin.circle.fill")
                                .font(.system(size: 100))
                                .foregroundColor(.brandOrange.opacity(0.3))
                        }
                    case .success(let image):
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fit)
                            .frame(width: 280, height: 280)
                            .shadow(color: .black.opacity(0.15), radius: 20, x: 0, y: 10)
                    case .failure:
                        ZStack {
                            RoundedRectangle(cornerRadius: 24)
                                .fill(Color.brandOrange.opacity(0.1))
                                .frame(width: 280, height: 280)
                            
                            VStack(spacing: 16) {
                                Image(systemName: "mappin.circle.fill")
                                    .font(.system(size: 80))
                                    .foregroundColor(.brandOrange)
                                
                                Image(systemName: "map.fill")
                                    .font(.system(size: 40))
                                    .foregroundColor(.brandOrange.opacity(0.5))
                            }
                        }
                    @unknown default:
                        EmptyView()
                    }
                }
            }
            .frame(maxHeight: .infinity)
            
            // Text Section
            VStack(spacing: 16) {
                Text("Kolayca Yerini Ayırt")
                    .font(.system(size: 32, weight: .heavy))
                    .foregroundColor(.primary)
                    .multilineTextAlignment(.center)
                
                Text("Park yeri arama derdine son. Haritadan seç, yerini ayırt, zaman kazan.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            .padding(.bottom, 40)
        }
    }
}

// MARK: - Page 5: Arkadaşını Getir, İndirim Kap
struct OnboardingPage5: View {
    var body: some View {
        VStack(spacing: 0) {
            // Top Section with Gift Illustration
            ZStack {
                // Background Blob
                Circle()
                    .fill(Color.brandOrange.opacity(0.05))
                    .frame(width: 300, height: 300)
                    .blur(radius: 60)
                
                // Gift Image
                ZStack(alignment: .bottomTrailing) {
                    AsyncImage(url: URL(string: "https://lh3.googleusercontent.com/aida-public/AB6AXuAEVTOXUa05YLgkXT3CLE29tc2hB1Fr30uu5DvY3Civkmln-nZnJLXp11LeW7UT4jE5D4s1ZqrITMxL_LcMzpKtFmlj5P3Lz4aFOQnQlgv1aeDQQCdxCAFPGRGSHNZo-uD_vAkGd0qyltiypRW791LqbM0-W1RjaM50SYiBZ5Cn9zytN95-UV_LV9-qlLX5aVOE4SZQHcFTt5yF1ZK9UIzjf9LewiHwEpCuGzhFkNHsDWnxfm0PkHIN7m2sLOTqoproY_xmiZL6JJg")) { phase in
                        switch phase {
                        case .empty:
                            ZStack {
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(Color.gray.opacity(0.1))
                                    .frame(width: 280, height: 280)
                                
                                Image(systemName: "gift.fill")
                                    .font(.system(size: 100))
                                    .foregroundColor(.brandOrange.opacity(0.3))
                            }
                        case .success(let image):
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fit)
                                .frame(width: 280, height: 280)
                        case .failure:
                            ZStack {
                                RoundedRectangle(cornerRadius: 24)
                                    .fill(Color.brandOrange.opacity(0.1))
                                    .frame(width: 280, height: 280)
                                
                                VStack(spacing: 16) {
                                    Image(systemName: "gift.fill")
                                        .font(.system(size: 80))
                                        .foregroundColor(.brandOrange)
                                    
                                    Image(systemName: "person.2.fill")
                                        .font(.system(size: 40))
                                        .foregroundColor(.brandOrange.opacity(0.5))
                                }
                            }
                        @unknown default:
                            EmptyView()
                        }
                    }
                    
                    // Discount Badge
                    HStack(spacing: 4) {
                        Image(systemName: "tag.fill")
                            .font(.system(size: 16))
                        Text("-%20")
                            .font(.system(size: 18, weight: .bold))
                    }
                    .foregroundColor(.brandOrange)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .cornerRadius(16)
                    .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    .rotationEffect(.degrees(-6))
                    .offset(x: -20, y: -20)
                }
            }
            .frame(maxHeight: .infinity)
            
            // Text Section
            VStack(spacing: 16) {
                VStack(spacing: 4) {
                    Text("Arkadaşını Getir,")
                        .font(.system(size: 32, weight: .heavy))
                        .foregroundColor(.primary)
                    
                    Text("%20 İndirimi Kap")
                        .font(.system(size: 32, weight: .heavy))
                        .foregroundColor(.brandOrange)
                }
                .multilineTextAlignment(.center)
                
                Text("Otopark derdine son verirken tasarruf et. Arkadaşlarını davet et, bir sonraki park ücretinde anında %20 indirim kazan.")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
            }
            .padding(.bottom, 40)
        }
    }
}

