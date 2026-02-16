import SwiftUI
import UIKit
import UserNotifications

@main
struct MyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var authService = FirebaseAuthService()
    @StateObject private var locationManager = LocationManager()
    @StateObject private var notificationManager = NotificationManager.shared
    @State private var showSplash: Bool = true
    @State private var showOnboarding: Bool = !UserDefaults.standard.bool(forKey: "hasCompletedOnboarding")
    @State private var showNotificationPermission = false
    @AppStorage("selected_theme") private var selectedTheme = "Otomatik"
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ZStack {
                // Ana içerik
                Group {
                    if showOnboarding {
                        OnboardingView(isCompleted: Binding(
                            get: { !showOnboarding },
                            set: { showOnboarding = !$0 }
                        ))
                        .environmentObject(locationManager)
                    } else {
                        ContentView(isLoggedIn: $authService.isLoggedIn)
                            .environmentObject(authService)
                            .environmentObject(locationManager)
                            .environmentObject(notificationManager)
                    }
                }
                .opacity(showSplash ? 0 : 1)
                
                // Animasyonlu Splash Screen
                if showSplash {
                    AnimatedSplashView(isPresented: $showSplash)
                        .transition(.opacity)
                        .zIndex(1)
                }
            }
            .animation(.easeInOut(duration: 0.5), value: showSplash)
            .animation(.easeInOut(duration: 0.3), value: showOnboarding)
            .id(selectedTheme) // Tema değiştiğinde tüm uygulamayı yeniden çiz
            .preferredColorScheme(selectedTheme == "Koyu" ? .dark : selectedTheme == "Açık" ? .light : nil)
            .onChange(of: showOnboarding) { newValue in
                // Onboarding tamamlandığında bildirim izni iste
                if !newValue {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        requestNotificationPermission()
                    }
                }
            }
            .onAppear {
                print("🚀 Uygulama başlatıldı")
                
                // Konum izni iste - Splash bitimine yakın
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                    print("📍 Konum izni isteniyor...")
                    locationManager.requestLocationPermission()
                }
                
                // Firebase'den bildirimleri yükle
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                    FirebaseNotificationService.shared.refreshFromFirebase()
                }
                
                // İlk açılış - Firebase bildirim kontrolü
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    print("🔄 İlk açılış - Firebase bildirim kontrolü başlatılıyor...")
                    Task {
                        await FirebaseNotificationService.shared.checkForNewNotifications()
                    }
                }
            }
            .onChange(of: scenePhase) { newPhase in
                switch newPhase {
                case .active:
                    // Uygulama aktif olduğunda yeni bildirimleri kontrol et
                    print("📱 Uygulama aktif - bildirimler kontrol ediliyor...")
                    Task {
                        await FirebaseNotificationService.shared.checkForNewNotifications()
                    }
                case .background:
                    print("📱 Uygulama arka plana gitti")
                case .inactive:
                    break
                @unknown default:
                    break
                }
            }
            .sheet(isPresented: $showNotificationPermission) {
                NotificationPermissionView(
                    onAllow: {
                        notificationManager.requestAuthorization { granted in
                            showNotificationPermission = false
                            if granted {
                                print("✅ Bildirim izni verildi")
                            }
                        }
                    },
                    onDeny: {
                        showNotificationPermission = false
                        print("❌ Bildirim izni reddedildi (kullanıcı tarafından)")
                    }
                )
            }
        }
    }
    
    private func requestNotificationPermission() {
        // Eğer izin durumu belirlenmemişse, custom sheet göster
        if notificationManager.authorizationStatus == .notDetermined {
            print("🔔 Bildirim izni sorulacak...")
            showNotificationPermission = true
        } else {
            print("🔔 Bildirim izin durumu: \(notificationManager.authorizationStatus.rawValue)")
        }
    }
}

// MARK: - Animated Splash View
struct AnimatedSplashView: View {
    @Binding var isPresented: Bool
    
    // Animasyon state'leri
    @State private var logoScale: CGFloat = 0.3
    @State private var logoOpacity: Double = 0
    @State private var logoRotation: Double = -30
    @State private var glowOpacity: Double = 0
    @State private var pulseScale: CGFloat = 1.0
    @State private var iconsOpacity: Double = 0
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Arka plan - Turuncu
                Color(hex: "E94F1C")
                    .ignoresSafeArea()
                
                // Radial gradient overlay
                RadialGradient(
                    colors: [Color.clear, Color(hex: "E94F1C")],
                    center: .center,
                    startRadius: 0,
                    endRadius: geometry.size.width * 0.9
                )
                .ignoresSafeArea()
                
                // Harita yolları (SVG paths gibi)
                SplashMapPaths()
                    .opacity(iconsOpacity)
                
                // Yüzen harita ikonları
                SplashFloatingIcons(screenSize: geometry.size)
                    .opacity(iconsOpacity)
                
                // Merkez Logo
                ZStack {
                    // Glow efekti
                    Circle()
                        .fill(Color.white.opacity(0.15))
                        .frame(width: 180, height: 180)
                        .blur(radius: 40)
                        .opacity(glowOpacity)
                        .scaleEffect(pulseScale)
                    
                    // Pulse halkaları
                    ForEach(0..<3, id: \.self) { i in
                        Circle()
                            .stroke(Color.white.opacity(0.15 - Double(i) * 0.04), lineWidth: 1.5)
                            .frame(width: 160 + CGFloat(i) * 50, height: 160 + CGFloat(i) * 50)
                            .scaleEffect(pulseScale)
                            .opacity(glowOpacity * (1 - Double(i) * 0.25))
                    }
                    
                    // Logo (beyaz logo, arka plan yok)
                    Image("LoginLogo")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 120, height: 120)
                        .scaleEffect(logoScale)
                        .opacity(logoOpacity)
                        .rotationEffect(.degrees(logoRotation))
                }
            }
        }
        .onAppear {
            startAnimations()
        }
    }
    
    private func startAnimations() {
        // İkonlar fade-in
        withAnimation(.easeIn(duration: 0.4)) {
            iconsOpacity = 1.0
        }
        
        // Logo giriş animasyonu
        withAnimation(.spring(response: 0.8, dampingFraction: 0.6).delay(0.2)) {
            logoScale = 1.0
            logoOpacity = 1.0
            logoRotation = 0
        }
        
        // Glow efekti
        withAnimation(.easeInOut(duration: 0.6).delay(0.5)) {
            glowOpacity = 1.0
        }
        
        // Pulse animasyonu
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: true)) {
                pulseScale = 1.08
            }
        }
        
        // 2 saniye sonra splash'ı kapat
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            withAnimation(.easeInOut(duration: 0.5)) {
                isPresented = false
            }
        }
    }
}

// MARK: - Splash Map Paths (SVG benzeri yollar)
struct SplashMapPaths: View {
    var body: some View {
        Canvas { context, size in
            // Kalın yol 1
            var path1 = Path()
            path1.move(to: CGPoint(x: -50, y: size.height * 0.25))
            path1.addQuadCurve(
                to: CGPoint(x: size.width + 50, y: size.height * 0.15),
                control: CGPoint(x: size.width * 0.5, y: size.height * 0.5)
            )
            context.stroke(path1, with: .color(.white.opacity(0.03)), lineWidth: 40)
            
            // Kesikli yol 2
            var path2 = Path()
            path2.move(to: CGPoint(x: -30, y: size.height * 0.12))
            path2.addQuadCurve(
                to: CGPoint(x: size.width * 0.8, y: size.height * 0.6),
                control: CGPoint(x: size.width * 0.3, y: size.height * 0.7)
            )
            context.stroke(path2, with: .color(.white.opacity(0.4)), style: StrokeStyle(lineWidth: 2, dash: [12, 8]))
            
            // Kesikli yol 3
            var path3 = Path()
            path3.move(to: CGPoint(x: size.width * 0.5, y: -30))
            path3.addQuadCurve(
                to: CGPoint(x: size.width * 0.2, y: size.height + 30),
                control: CGPoint(x: size.width * 0.1, y: size.height * 0.5)
            )
            context.stroke(path3, with: .color(.white.opacity(0.3)), style: StrokeStyle(lineWidth: 2, dash: [16, 12]))
            
            // Yol 4
            var path4 = Path()
            path4.move(to: CGPoint(x: -50, y: size.height * 0.85))
            path4.addQuadCurve(
                to: CGPoint(x: size.width + 50, y: size.height * 0.7),
                control: CGPoint(x: size.width * 0.5, y: size.height * 0.9)
            )
            context.stroke(path4, with: .color(.white.opacity(0.2)), lineWidth: 3)
            
            // Kesikli yol 5
            var path5 = Path()
            path5.move(to: CGPoint(x: size.width + 20, y: 0))
            path5.addQuadCurve(
                to: CGPoint(x: size.width + 20, y: size.height),
                control: CGPoint(x: size.width * 0.9, y: size.height * 0.5)
            )
            path5.addQuadCurve(
                to: CGPoint(x: size.width * 0.8, y: size.height),
                control: CGPoint(x: size.width * 0.7, y: size.height * 0.5)
            )
            context.stroke(path5, with: .color(.white.opacity(0.25)), style: StrokeStyle(lineWidth: 1.5, dash: [8, 8]))
            
            // Çapraz çizgi
            var path6 = Path()
            path6.move(to: CGPoint(x: size.width * 0.15, y: size.height * 0.1))
            path6.addLine(to: CGPoint(x: size.width * 0.85, y: size.height * 0.95))
            context.stroke(path6, with: .color(.white.opacity(0.1)), lineWidth: 20)
            
            // Eğri yol
            var path7 = Path()
            path7.move(to: CGPoint(x: 0, y: size.height * 0.55))
            path7.addQuadCurve(
                to: CGPoint(x: size.width, y: size.height * 0.55),
                control: CGPoint(x: size.width * 0.5, y: size.height * 0.35)
            )
            context.stroke(path7, with: .color(.white.opacity(0.15)), lineWidth: 1)
            
            // Noktalar
            let dots: [(x: CGFloat, y: CGFloat, r: CGFloat, o: Double)] = [
                (0.35, 0.35, 4, 0.5),
                (0.38, 0.32, 3, 0.3),
                (0.15, 0.7, 5, 0.4),
                (0.75, 0.18, 6, 0.4),
                (0.6, 0.85, 3, 0.2)
            ]
            
            for dot in dots {
                let rect = CGRect(
                    x: size.width * dot.x - dot.r,
                    y: size.height * dot.y - dot.r,
                    width: dot.r * 2,
                    height: dot.r * 2
                )
                context.fill(Path(ellipseIn: rect), with: .color(.white.opacity(dot.o)))
            }
        }
    }
}

// MARK: - Splash Floating Icons
struct SplashFloatingIcons: View {
    let screenSize: CGSize
    
    // İkon verileri: (ikon, x%, y%, boyut, opacity, rotation)
    // Ekranın tamamını kaplamak için y değerleri 0.0 - 1.0 aralığında
    let icons: [(String, CGFloat, CGFloat, CGFloat, Double, Double)] = [
        // Üst kısım (y: 0.0 - 0.15)
        ("map.fill", -0.02, -0.02, 120, 0.03, -20),
        ("arrow.turn.up.right", 0.15, 0.06, 45, 0.12, 15),
        ("location.magnifyingglass", 0.45, 0.02, 30, 0.12, -12),
        ("light.max", 0.85, 0.04, 70, 0.05, 12),
        ("arrow.triangle.swap", 0.7, 0.12, 40, 0.12, -6),
        
        // Üst-orta (y: 0.15 - 0.35)
        ("arrow.up", 0.02, 0.18, 32, 0.1, 90),
        ("location.north.fill", 0.88, 0.25, 28, 0.12, 45),
        ("road.lanes", 0.08, 0.32, 40, 0.08, 30),
        ("arrow.triangle.branch", 0.35, 0.15, 32, 0.06, 12),
        
        // Orta (y: 0.35 - 0.65) - Logo alanı çevresi
        ("bus.fill", 0.95, 0.42, 60, 0.04, -15),
        ("point.topleft.down.curvedto.point.bottomright.up.fill", 0.18, 0.48, 22, 0.12, 90),
        ("location.circle", 0.6, 0.22, 20, 0.12, 0),
        
        // Alt-orta (y: 0.65 - 0.85)
        ("safari.fill", 0.98, 0.62, 80, 0.03, -15),
        ("p.square.fill", 0.05, 0.68, 55, 0.06, -12),
        ("car.fill", 0.25, 0.62, 40, 0.12, 12),
        ("mappin.and.ellipse", 0.82, 0.68, 45, 0.12, 20),
        
        // Alt kısım (y: 0.85 - 1.0+)
        ("fuelpump.fill", 0.1, 0.88, 32, 0.12, -30),
        ("location.fill", 0.5, 0.82, 22, 0.08, 180),
        ("car.side.fill", 0.95, 0.92, 90, 0.04, -10),
        ("arrow.triangle.turn.up.right.diamond.fill", 0.72, 0.88, 32, 0.12, -12),
        ("building.2.fill", 0.38, 0.95, 24, 0.08, 0),
        ("directions.fill", -0.02, 0.98, 100, 0.03, 15),
        ("parkingsign", 0.6, 0.98, 50, 0.06, 0)
    ]
    
    var body: some View {
        ZStack {
            ForEach(0..<icons.count, id: \.self) { i in
                let icon = icons[i]
                FloatingSplashIcon(
                    systemName: icon.0,
                    index: i
                )
                .font(.system(size: icon.3))
                .foregroundColor(.white.opacity(icon.4))
                .rotationEffect(.degrees(icon.5))
                .position(
                    x: screenSize.width * icon.1,
                    y: screenSize.height * icon.2
                )
            }
        }
    }
}

// MARK: - Floating Splash Icon (Yüzen İkon)
struct FloatingSplashIcon: View {
    let systemName: String
    let index: Int
    
    @State private var offsetX: CGFloat = 0
    @State private var offsetY: CGFloat = 0
    
    var body: some View {
        Image(systemName: systemName)
            .offset(x: offsetX, y: offsetY)
            .onAppear {
                let duration = Double.random(in: 3.0...5.0)
                let delay = Double(index) * 0.1
                
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    withAnimation(.easeInOut(duration: duration).repeatForever(autoreverses: true)) {
                        offsetX = CGFloat.random(in: -8...8)
                        offsetY = CGFloat.random(in: -8...8)
                    }
                }
            }
    }
}

// MARK: - Notification Permission View (Compact)
struct NotificationPermissionView: View {
    let onAllow: () -> Void
    let onDeny: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            // Üst çizgi (drag indicator)
            Capsule()
                .fill(Color.gray.opacity(0.3))
                .frame(width: 40, height: 4)
                .padding(.top, 12)
            
            // İkon
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 70, height: 70)
                
                Image(systemName: "bell.badge.fill")
                    .font(.system(size: 32))
                    .foregroundColor(.brandOrange)
            }
            
            // Başlık
            VStack(spacing: 8) {
                Text("Bildirimleri Açın")
                    .font(.system(size: 20, weight: .bold))
                
                Text("Kampanyalar ve güncellemelerden haberdar olun")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
            
            // Özellikler - Compact
            HStack(spacing: 16) {
                CompactFeatureItem(icon: "calendar.badge.clock", title: "Hatırlatma")
                CompactFeatureItem(icon: "tag.fill", title: "Kampanya")
                CompactFeatureItem(icon: "bell.fill", title: "Bildirim")
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 8)
            
            // Butonlar
            VStack(spacing: 10) {
                Button(action: onAllow) {
                    Text("İzin Ver")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(Color.brandOrange)
                        .cornerRadius(12)
                }
                
                Button(action: onDeny) {
                    Text("Şimdi Değil")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 20)
        }
        .background(Color(UIColor.systemBackground))
        .cornerRadius(24)
        .presentationDetents([.height(340)])
        .presentationDragIndicator(.hidden)
    }
}

// MARK: - Compact Feature Item
struct CompactFeatureItem: View {
    let icon: String
    let title: String
    
    var body: some View {
        VStack(spacing: 6) {
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.brandOrange)
            }
            
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.gray)
        }
    }
}

// MARK: - Feature Row
struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 44, height: 44)
                
                Image(systemName: icon)
                    .font(.system(size: 18))
                    .foregroundColor(.brandOrange)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
                
                Text(description)
                    .font(.system(size: 13))
                    .foregroundColor(.gray)
            }
            
            Spacer()
        }
    }
}

// MARK: - App Delegate (Push Notification için)
class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        print("📱 App başlatıldı")
        
        // Remote notification için kayıt
        UNUserNotificationCenter.current().delegate = NotificationManager.shared
        application.registerForRemoteNotifications()
        
        return true
    }
    
    // APNs token alındığında
    func application(
        _ application: UIApplication,
        didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
    ) {
        let tokenParts = deviceToken.map { data in String(format: "%02.2hhx", data) }
        let token = tokenParts.joined()
        
        print("✅ APNs Device Token: \(token)")
        NotificationManager.shared.deviceToken = token
        
        // Token'ı UserDefaults'a kaydet
        UserDefaults.standard.set(token, forKey: "apns_device_token")
        
        // FCMService'e kaydet (Firestore'a yüklenecek)
        // Kullanıcı ID'si varsa onunla, yoksa anonim olarak
        let userId = UserDefaults.standard.string(forKey: "saved_user_id")
        FCMService.shared.saveToken(token, userId: userId)
    }
    
    // APNs token alınamadığında
    func application(
        _ application: UIApplication,
        didFailToRegisterForRemoteNotificationsWithError error: Error
    ) {
        print("❌ APNs kayıt hatası: \(error.localizedDescription)")
    }
    
    // Background fetch için
    func application(
        _ application: UIApplication,
        performFetchWithCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void
    ) {
        print("🔄 Background fetch tetiklendi")
        
        Task {
            await FirebaseNotificationService.shared.checkForNewNotifications()
            completionHandler(.newData)
        }
    }
}
