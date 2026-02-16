import SwiftUI
import UserNotifications
import CoreLocation
import AVFoundation

struct AppSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.openURL) var openURL
    
    // Notification Settings
    @AppStorage("push_notifications_enabled") private var pushNotificationsEnabled = true
    @AppStorage("email_newsletter_enabled") private var emailNewsletterEnabled = false
    
    // Permissions
    @State private var locationEnabled = false
    @State private var cameraEnabled = false
    
    // Appearance
    @AppStorage("selected_language") private var selectedLanguage = "Türkçe"
    @AppStorage("selected_theme") private var selectedTheme = "Otomatik"
    
    // Sheets
    @State private var showLanguagePicker = false
    @State private var showThemePicker = false
    @State private var showHelpCenter = false
    
    let languages = ["Türkçe", "English"]
    let themes = ["Otomatik", "Açık", "Koyu"]
    
    var body: some View {
        ZStack {
            Color.brandBackground.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Notification Preferences
                        notificationSection
                        
                        // Location and Permissions
                        permissionsSection
                        
                        // Appearance and Language
                        appearanceSection
                        
                        // Privacy and Other
                        privacySection
                        
                        // Version Info
                        versionInfo
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 24)
                    .padding(.bottom, 40)
                }
            }
        }
        .onAppear {
            checkPermissions()
        }
        .sheet(isPresented: $showLanguagePicker) {
            languagePickerSheet
        }
        .sheet(isPresented: $showThemePicker) {
            themePickerSheet
        }
        .sheet(isPresented: $showHelpCenter) {
            HelpCenterView()
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
                            ZStack {
            // Background
            Color.brandWhite.opacity(0.9)
                .background(.ultraThinMaterial)
            
            HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                }
                
                Spacer()
                
                Text("Uygulama Ayarları")
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.3)
                
                Spacer()
                
                Color.clear.frame(width: 40, height: 40)
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 56)
        .overlay(
            Rectangle()
                .fill(Color.gray.opacity(0.1))
                .frame(height: 1),
            alignment: .bottom
        )
    }
    
    // MARK: - Notification Section
    private var notificationSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Bildirim Tercihleri")
            
            VStack(spacing: 0) {
                // Push Notifications
                SettingsToggleRow(
                    title: "Anlık Bildirimler",
                    subtitle: "Kampanyalar, rezervasyon durumu ve hatırlatmaları anında al.",
                    isOn: $pushNotificationsEnabled,
                    onChange: { enabled in
                        if enabled {
                            requestNotificationPermission()
                        }
                    }
                )
                
                Divider().padding(.horizontal, 16)
                
                // Email Newsletter
                SettingsToggleRow(
                    title: "E-posta Bülteni",
                    subtitle: "Haftalık özetler ve size özel fırsatlar için e-posta gönderimi.",
                    isOn: $emailNewsletterEnabled
                )
            }
            .background(Color.brandWhite)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 2)
        }
    }
    
    // MARK: - Permissions Section
    private var permissionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Konum ve İzinler")
            
            VStack(spacing: 0) {
                // Location Access
                SettingsPermissionRow(
                    icon: "location.fill",
                    title: "Konum Erişimi",
                    subtitle: "Size en yakın otoparkları bulmak için.",
                    isEnabled: locationEnabled,
                    action: handleLocationPermission
                )
                
                Divider().padding(.horizontal, 16)
                
                // Camera Access
                SettingsPermissionRow(
                    icon: "camera.fill",
                    title: "Kamera Erişimi",
                    subtitle: "Hızlı QR kod ile giriş/çıkış yapmak için.",
                    isEnabled: cameraEnabled,
                    action: handleCameraPermission
                )
            }
            .background(Color.brandWhite)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 2)
        }
    }
    
    // MARK: - Appearance Section
    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Görünüm ve Dil")
            
            VStack(spacing: 0) {
                // Language
                SettingsNavigationRow(
                    icon: "globe",
                    title: "Uygulama Dili",
                    value: selectedLanguage,
                    action: { showLanguagePicker = true }
                )
                
                Divider().padding(.horizontal, 16)
                
                // Theme
                SettingsNavigationRow(
                    icon: "moon.fill",
                    title: "Tema",
                    value: selectedTheme,
                    action: { showThemePicker = true }
                )
            }
            .background(Color.brandWhite)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 2)
        }
    }
    
    // MARK: - Privacy Section
    private var privacySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionHeader("Gizlilik ve Diğer")
            
            VStack(spacing: 0) {
                // Privacy Policy
                SettingsLinkRow(
                    icon: "lock.fill",
                    title: "Gizlilik Politikası",
                    isExternal: true,
                    action: {
                        if let url = URL(string: "https://www.otoparkin.com/gizlilik-politikasi") {
                            openURL(url)
                        }
                    }
                )
                
                Divider().padding(.horizontal, 16)
                
                // Terms of Use
                SettingsLinkRow(
                    icon: "doc.text.fill",
                    title: "Kullanım Koşulları",
                    isExternal: true,
                    action: {
                        if let url = URL(string: "https://www.otoparkin.com/kullanim-kosullari") {
                            openURL(url)
                        }
                    }
                )
                
                Divider().padding(.horizontal, 16)
                
                // Help Center
                SettingsLinkRow(
                    icon: "questionmark.circle.fill",
                    title: "Yardım Merkezi",
                    isExternal: false,
                    action: { showHelpCenter = true }
                )
            }
            .background(Color.brandWhite)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 2)
        }
    }
    
    // MARK: - Version Info
    private var versionInfo: some View {
        VStack(spacing: 4) {
            Text("Versiyon 2.4.0 (Build 1042)")
                .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
        }
        .padding(.top, 8)
        .padding(.bottom, 60)
    }
    
    // MARK: - Section Header
    private func sectionHeader(_ title: String) -> some View {
        Text(title.uppercased())
            .font(.system(size: 11, weight: .bold))
            .foregroundColor(.gray)
            .tracking(1)
            .padding(.leading, 8)
    }
    
    // MARK: - Language Picker Sheet
    private var languagePickerSheet: some View {
        NavigationView {
            List {
                ForEach(languages, id: \.self) { language in
                    Button(action: {
                        selectedLanguage = language
                        showLanguagePicker = false
                    }) {
                        HStack {
                            Text(language)
                                .foregroundColor(.primary)
                            
                            Spacer()
                            
                            if language == selectedLanguage {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.brandOrange)
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }
                    }
                }
            }
            .navigationTitle("Uygulama Dili")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        showLanguagePicker = false
                    }
                }
            }
        }
        .presentationDetents([.medium])
    }
    
    // MARK: - Theme Picker Sheet
    private var themePickerSheet: some View {
        NavigationView {
            List {
                ForEach(themes, id: \.self) { theme in
                    Button(action: {
                        selectedTheme = theme
                        showThemePicker = false
                        applyTheme(theme)
                    }) {
                        HStack {
                            HStack(spacing: 12) {
                                Image(systemName: themeIcon(for: theme))
                                    .foregroundColor(.gray)
                                    .frame(width: 24)
                                
                                Text(theme)
                                    .foregroundColor(.primary)
                            }
                            
                            Spacer()
                            
                            if theme == selectedTheme {
                                Image(systemName: "checkmark")
                                    .foregroundColor(.brandOrange)
                                    .font(.system(size: 14, weight: .semibold))
                            }
                        }
                    }
                }
            }
            .navigationTitle("Tema")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        showThemePicker = false
                    }
                }
            }
        }
        .presentationDetents([.height(280)])
    }
    
    // MARK: - Helper Functions
    private func themeIcon(for theme: String) -> String {
        switch theme {
        case "Açık": return "sun.max.fill"
        case "Koyu": return "moon.fill"
        default: return "circle.lefthalf.filled"
        }
    }
    
    private func applyTheme(_ theme: String) {
        // Theme application would go here
        // For now just save the preference
    }
    
    private func checkPermissions() {
        // Check location permission
        let locationManager = CLLocationManager()
        let locationStatus = locationManager.authorizationStatus
        locationEnabled = locationStatus == .authorizedWhenInUse || locationStatus == .authorizedAlways
        
        // Check camera permission
        let cameraStatus = AVCaptureDevice.authorizationStatus(for: .video)
        cameraEnabled = cameraStatus == .authorized
    }
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                pushNotificationsEnabled = granted
            }
        }
    }
    
    private func openAppSettings() {
        if let url = URL(string: UIApplication.openSettingsURLString) {
            UIApplication.shared.open(url)
        }
    }
    
    private func handleLocationPermission() {
        let locationManager = CLLocationManager()
        let status = locationManager.authorizationStatus
        
        switch status {
        case .notDetermined:
            // Henüz izin istenmemiş - iste
            locationManager.requestWhenInUseAuthorization()
            // Biraz bekle sonra durumu güncelle
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                checkPermissions()
            }
        case .denied, .restricted:
            // İzin reddedilmiş - ayarlara yönlendir
            openAppSettings()
        case .authorizedWhenInUse, .authorizedAlways:
            // Zaten izin var - ayarlara yönlendir (kapatmak isteyebilir)
            openAppSettings()
        @unknown default:
            openAppSettings()
        }
    }
    
    private func handleCameraPermission() {
        let status = AVCaptureDevice.authorizationStatus(for: .video)
        
        switch status {
        case .notDetermined:
            // Henüz izin istenmemiş - iste
            AVCaptureDevice.requestAccess(for: .video) { granted in
                DispatchQueue.main.async {
                    self.cameraEnabled = granted
                    if !granted {
                        // Kullanıcı reddetti - ayarlara yönlendir
                        self.openAppSettings()
                    }
                }
            }
        case .denied, .restricted:
            // İzin reddedilmiş - ayarlara yönlendir
            openAppSettings()
        case .authorized:
            // Zaten izin var - ayarlara yönlendir (kapatmak isteyebilir)
            openAppSettings()
        @unknown default:
            openAppSettings()
        }
    }
}

// MARK: - Settings Toggle Row
struct SettingsToggleRow: View {
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var onChange: ((Bool) -> Void)? = nil
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .lineLimit(2)
            }
            
            Spacer()
            
            Toggle("", isOn: $isOn)
                .toggleStyle(OrangeToggleStyle())
                .onChange(of: isOn) { newValue in
                    onChange?(newValue)
                }
        }
        .padding(16)
    }
}

// MARK: - Settings Toggle Row with Icon
struct SettingsToggleRowWithIcon: View {
    let icon: String
    let title: String
    let subtitle: String
    @Binding var isOn: Bool
    var onChange: ((Bool) -> Void)? = nil
    
    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 32, height: 32)
                
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(.brandOrange)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                
                Text(subtitle)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            Toggle("", isOn: $isOn)
                .toggleStyle(OrangeToggleStyle())
                .onChange(of: isOn) { newValue in
                    onChange?(newValue)
                }
        }
        .padding(16)
    }
}

// MARK: - Settings Navigation Row
struct SettingsNavigationRow: View {
    let icon: String
    let title: String
    let value: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.gray)
                    .frame(width: 24)
                
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                
                Spacer()
                
                Text(value)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.gray)
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.gray.opacity(0.5))
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Settings Link Row
struct SettingsLinkRow: View {
    let icon: String
    let title: String
    let isExternal: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.gray)
                    .frame(width: 24)
                
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
                
                Spacer()
                
                Image(systemName: isExternal ? "arrow.up.right.square" : "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.gray.opacity(0.5))
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Settings Permission Row (Tıklanabilir, toggle değil)
struct SettingsPermissionRow: View {
    let icon: String
    let title: String
    let subtitle: String
    let isEnabled: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(alignment: .center, spacing: 12) {
                // Icon
                ZStack {
                    Circle()
                        .fill(Color.brandOrange.opacity(0.1))
                        .frame(width: 32, height: 32)
                    
                    Image(systemName: icon)
                        .font(.system(size: 14))
                        .foregroundColor(.brandOrange)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                    
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                // Status Badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(isEnabled ? Color.green : Color.gray.opacity(0.4))
                        .frame(width: 8, height: 8)
                    
                    Text(isEnabled ? "Açık" : "Kapalı")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(isEnabled ? .green : .gray)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(isEnabled ? Color.green.opacity(0.1) : Color.gray.opacity(0.1))
                .cornerRadius(12)
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.gray.opacity(0.4))
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Orange Toggle Style
struct OrangeToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack {
            configuration.label
            
            ZStack {
                Capsule()
                    .fill(configuration.isOn ? Color.brandOrange : Color.gray.opacity(0.3))
                    .frame(width: 48, height: 28)
                
                Circle()
                    .fill(Color.white)
                    .frame(width: 24, height: 24)
                    .shadow(color: .black.opacity(0.1), radius: 2, x: 0, y: 1)
                    .offset(x: configuration.isOn ? 10 : -10)
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: configuration.isOn)
            .onTapGesture {
                configuration.isOn.toggle()
            }
        }
    }
}
