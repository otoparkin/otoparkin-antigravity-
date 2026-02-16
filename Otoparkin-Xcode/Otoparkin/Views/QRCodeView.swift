import SwiftUI
import CoreImage.CIFilterBuiltins
import UIKit

struct QRCodeView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    
    let context = CIContext()
    let filter = CIFilter.qrCodeGenerator()
    
    @State private var showPaymentMethods = false
    @State private var showPaymentHistory = false
    @State private var qrCodeSaved = false
    @State private var qrNumber: String = "--------"
    @State private var showLoginView = false
    @State private var loginBinding = false
    @State private var showVehicleSelector = false
    @State private var selectedVehicle: Vehicle?
    @State private var vehicles: [Vehicle] = []
    
    // Animasyon state'leri
    @State private var circleScale1: CGFloat = 1.0
    @State private var circleScale2: CGFloat = 1.0
    @State private var circleOpacity1: Double = 0.1
    @State private var circleOpacity2: Double = 0.15
    
    // Kullanıcıya özel QR kod ID'si - sabit ve değişmez
    private var userQRCodeID: String {
        if let user = authService.currentUser {
            // Kullanıcı ID ile benzersiz kod (sabit)
            return "OTOPARKIN-\(user.id)"
        } else {
            // Giriş yapmamış kullanıcılar için cihaz ID
            let deviceID = UIDevice.current.identifierForVendor?.uuidString ?? UUID().uuidString
            return "OTOPARKIN-GUEST-\(deviceID.prefix(8))"
        }
    }
    
    // QR numarasını formatla (4-4 şeklinde)
    private var formattedQRNumber: String {
        if qrNumber.count == 8 {
            let first = qrNumber.prefix(4)
            let second = qrNumber.suffix(4)
            return "\(first) \(second)"
        }
        return qrNumber
    }
    
    // Aktif araç plakası
    private var activeVehiclePlate: String {
        // Seçili araç varsa onu göster
        if let selected = selectedVehicle {
            return selected.plate
        }
        // Yoksa ilk aracı göster
        if let firstVehicle = vehicles.first {
            return firstVehicle.plate
        }
        return "Araç Yok"
    }
    
    var body: some View {
        ZStack {
            // Background
            Color.white.ignoresSafeArea()
            
            // Giriş yapılmamışsa Giriş Yap ekranı göster
            if !authService.isLoggedIn {
                notLoggedInView
            } else {
                loggedInContentView
            }
        }
        .navigationBarHidden(true)
        .onAppear {
            // Araçları yükle
            loadVehicles()
            
            // QR numarasını Firebase'den yükle
            if authService.isLoggedIn {
                loadQRNumber()
            }
            
            // QR kodunu Firebase'e kaydet (sadece giriş yapmış kullanıcılar için)
            if !qrCodeSaved && authService.isLoggedIn {
                saveQRCodeToFirebase()
            }
        }
        .sheet(isPresented: $showPaymentMethods) {
            PaymentMethodsView()
                .environmentObject(authService)
        }
        .sheet(isPresented: $showPaymentHistory) {
            PaymentHistoryPlaceholderView()
        }
        .sheet(isPresented: $showVehicleSelector) {
            VehicleSelectorSheet(
                vehicles: vehicles,
                selectedVehicle: $selectedVehicle,
                onDismiss: { showVehicleSelector = false }
            )
            .presentationDetents([.medium])
            .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showLoginView) {
            LoginView(isLoggedIn: $loginBinding)
                .environmentObject(authService)
        }
        .onChange(of: loginBinding) { newValue in
            if newValue {
                showLoginView = false
            }
        }
    }
    
    // MARK: - Giriş Yapılmamış Görünümü
    private var notLoggedInView: some View {
        VStack(spacing: 20) {
            Spacer()
            
            // İkon - Animasyonlu daireler
            ZStack {
                // Dış daire - animasyonlu
                Circle()
                    .fill(Color.brandOrange.opacity(circleOpacity1))
                    .frame(width: 130, height: 130)
                    .scaleEffect(circleScale1)
                
                // İç daire - animasyonlu
                Circle()
                    .fill(Color.brandOrange.opacity(circleOpacity2))
                    .frame(width: 100, height: 100)
                    .scaleEffect(circleScale2)
                
                Image(systemName: "qrcode")
                    .font(.system(size: 44))
                    .foregroundColor(.brandOrange)
            }
            .onAppear {
                // Dış daire animasyonu
                withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
                    circleScale1 = 1.15
                    circleOpacity1 = 0.05
                }
                // İç daire animasyonu (biraz gecikmeli)
                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true).delay(0.3)) {
                    circleScale2 = 1.1
                    circleOpacity2 = 0.25
                }
            }
            
            // Başlık
            VStack(spacing: 10) {
                Text("QR Kodunuz")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.primary)
                
                Text("QR kodunuzu görmek için giriş yapın")
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            // Özellikler - daha kompakt
            VStack(spacing: 12) {
                FeatureRowQR(icon: "qrcode.viewfinder", title: "Hızlı Giriş/Çıkış", description: "QR kod ile anında giriş")
                FeatureRowQR(icon: "creditcard.fill", title: "Otomatik Ödeme", description: "Kayıtlı kartla ödeme")
                FeatureRowQR(icon: "clock.fill", title: "Geçmiş Takibi", description: "İşlem geçmişi")
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
            
            Spacer()
            
            // Giriş Yap Butonu - daha küçük ve yukarıda
            VStack(spacing: 8) {
                Button(action: {
                    showLoginView = true
                }) {
                    HStack(spacing: 8) {
                        Image(systemName: "person.fill")
                            .font(.system(size: 15))
                        Text("Giriş Yap")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: 200)
                    .frame(height: 46)
                    .background(Color.brandOrange)
                    .cornerRadius(14)
                    .shadow(color: Color.brandOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                
                Text("Hesabınız yok mu? Kayıt olun")
                    .font(.system(size: 11))
                    .foregroundColor(.gray)
            }
            .padding(.bottom, 100) // Tab bar için alan
        }
    }
    
    // MARK: - Giriş Yapılmış İçerik Görünümü
    private var loggedInContentView: some View {
        VStack(spacing: 0) {
            // Header - Geri butonu olmadan
            HStack {
                // Boş alan (geri butonu yerine)
                Color.clear.frame(width: 48, height: 48)
                
                Spacer()
                
                // Araç Plakası
                VStack(spacing: 2) {
                    Text(activeVehiclePlate)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 6, height: 6)
                        
                        Text("Aktif Araç")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.gray)
                    }
                }
                
                Spacer()
                
                // Vehicle Selector Button
                Button(action: { showVehicleSelector = true }) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 20))
                        .foregroundColor(.brandOrange)
                        .frame(width: 48, height: 48)
                        .background(Color.brandOrange.opacity(0.1))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 8)
            .padding(.top, 8)
            
            // Content
            ScrollView {
                    VStack(spacing: 24) {
                        // Title
                        Text("QR Kodum")
                            .font(.system(size: 28, weight: .bold))
                            .foregroundColor(.primary)
                            .padding(.top, 16)
                        
                        // QR Code Container
                        ZStack {
                            // Background Card
                            RoundedRectangle(cornerRadius: 32)
                                .fill(Color.white)
                                .shadow(color: .black.opacity(0.04), radius: 24, x: 0, y: 4)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 32)
                                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                                )
                            
                            // Corner Decorations
                            VStack {
                                HStack {
                                    CornerBracket(rotation: 0)
                                    Spacer()
                                    CornerBracket(rotation: 90)
                                }
                                Spacer()
                                HStack {
                                    CornerBracket(rotation: 270)
                                    Spacer()
                                    CornerBracket(rotation: 180)
                                }
                            }
                            .padding(20)
                            
                            // QR Code
                            Image(uiImage: generateQRCode(from: userQRCodeID))
                                .interpolation(.none)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 180, height: 180)
                                .background(Color.white)
                                .cornerRadius(12)
                        }
                        .frame(width: 280, height: 280)
                        
                        // QR Numarası
                        VStack(spacing: 8) {
                            Text("QR No:")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.gray)
                            
                            HStack(spacing: 4) {
                                Image(systemName: "number")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.brandOrange)
                                
                                Text(formattedQRNumber)
                                    .font(.system(size: 24, weight: .bold, design: .monospaced))
                                    .foregroundColor(.primary)
                                    .tracking(2)
                            }
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.brandOrange.opacity(0.08))
                            .cornerRadius(16)
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(Color.brandOrange.opacity(0.2), lineWidth: 1)
                            )
                            
                            Text("Kamera okuyamıyorsa bu numarayı söyleyin")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.gray.opacity(0.8))
                        }
                        .padding(.top, 8)
                        
                        // Description
                        Text("Bu QR kodunuz size özeldir ve değişmez.\nOtoparka giriş/çıkış için görevliye okutmanız yeterlidir.")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                        
                        // Action Buttons
                        VStack(spacing: 12) {
                            // Ödeme Yöntemlerim
                            Button(action: {
                                showPaymentMethods = true
                            }) {
                                HStack(spacing: 16) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange.opacity(0.1))
                                            .frame(width: 40, height: 40)
                                        
                                        Image(systemName: "creditcard.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    Text("Ödeme Yöntemlerim")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.primary)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.gray)
                                }
                                .padding(16)
                                .background(Color.white)
                                .cornerRadius(20)
                                .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 4)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                                )
                            }
                            
                            // Geçmiş Ödemelerim
                            Button(action: {
                                showPaymentHistory = true
                            }) {
                                HStack(spacing: 16) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange.opacity(0.1))
                                            .frame(width: 40, height: 40)
                                        
                                        Image(systemName: "doc.text.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    Text("Geçmiş Ödemelerim")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.primary)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.gray)
                                }
                                .padding(16)
                                .background(Color.white)
                                .cornerRadius(20)
                                .shadow(color: .black.opacity(0.04), radius: 12, x: 0, y: 4)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20)
                                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                                )
                            }
                        }
                        .padding(.horizontal, 24)
                        .padding(.top, 8)
                        
                        Spacer(minLength: 100)
                    }
                }
        }
    }
    
    // MARK: - QR Numarasını Firebase'den Yükle
    private func loadQRNumber() {
        guard let user = authService.currentUser else {
            return
        }
        
        // Önce Firebase'den kontrol et
        guard let token = authService.token else {
            print("⚠️ Token yok")
            // Token yoksa kullanıcı ID'sinden sabit numara oluştur
            let stableNumber = generateStableQRNumber(from: user.id)
            self.qrNumber = stableNumber
            return
        }
        
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(user.id)?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        Task {
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       let fields = json["fields"] as? [String: Any] {
                        
                        // qrNumber alanını al
                        if let qrNumberField = fields["qrNumber"] as? [String: Any],
                           let number = qrNumberField["stringValue"] as? String, 
                           !number.isEmpty,
                           number.count == 8 {
                            // Firebase'de kayıtlı QR numarası var - bunu kullan
                            await MainActor.run {
                                self.qrNumber = number
                                // UserDefaults'a da kaydet (çevrimdışı erişim için)
                                UserDefaults.standard.set(number, forKey: "user_qr_number_\(user.id)")
                                print("✅ QR numarası Firebase'den yüklendi: \(number)")
                            }
                        } else {
                            // qrNumber yoksa yeni oluştur ve Firebase'e kaydet
                            let newNumber = generateStableQRNumber(from: user.id)
                            print("⚠️ Firebase'de qrNumber yok, yeni oluşturuluyor: \(newNumber)")
                            
                            await MainActor.run {
                                self.qrNumber = newNumber
                                UserDefaults.standard.set(newNumber, forKey: "user_qr_number_\(user.id)")
                            }
                            
                            await saveQRNumberToFirebase(number: newNumber)
                        }
                    }
                } else {
                    // Firebase hatası - yerel kayıtlı numarayı kontrol et
                    if let savedNumber = UserDefaults.standard.string(forKey: "user_qr_number_\(user.id)"),
                       savedNumber.count == 8 {
                        await MainActor.run {
                            self.qrNumber = savedNumber
                            print("📱 Yerel QR numarası kullanılıyor: \(savedNumber)")
                        }
                    } else {
                        // Hiç kayıt yoksa yeni oluştur
                        let newNumber = generateStableQRNumber(from: user.id)
                        await MainActor.run {
                            self.qrNumber = newNumber
                        }
                    }
                }
            } catch {
                print("❌ QR numarası yüklenemedi: \(error)")
                // Hata durumunda yerel kayıtlı numarayı kullan
                if let savedNumber = UserDefaults.standard.string(forKey: "user_qr_number_\(user.id)"),
                   savedNumber.count == 8 {
                    await MainActor.run {
                        self.qrNumber = savedNumber
                    }
                }
            }
        }
    }
    
    // MARK: - Kullanıcı ID'sinden Sabit QR Numarası Oluştur
    private func generateStableQRNumber(from userID: String) -> String {
        // Kullanıcı ID'sinin her karakterinin ASCII değerlerini topla
        // Bu her zaman aynı sonucu verir (hashValue gibi değişken değil)
        var sum: UInt64 = 0
        let multiplier: UInt64 = 31
        
        for (index, char) in userID.unicodeScalars.enumerated() {
            let value = UInt64(char.value)
            // Her karakter için pozisyonuna göre farklı ağırlık ver
            sum = sum &+ (value &* UInt64(index + 1) &* multiplier)
        }
        
        // 8 haneli sayı oluştur (10000000 - 99999999 arasında)
        let result = 10000000 + (sum % 90000000)
        return String(result)
    }
    
    private func saveQRNumberToFirebase(number: String) async {
        guard let user = authService.currentUser,
              let token = authService.token else {
            return
        }
        
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(user.id)?updateMask.fieldPaths=qrNumber&key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let body: [String: Any] = [
            "fields": [
                "qrNumber": ["stringValue": number]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                print("✅ QR numarası Firebase'e kaydedildi: \(number)")
            }
        } catch {
            print("❌ QR numarası kaydetme hatası: \(error)")
        }
    }
    
    // MARK: - Firebase'e QR Kodu Kaydet
    private func saveQRCodeToFirebase() {
        guard let user = authService.currentUser,
              let token = authService.token else {
            return
        }
        
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(user.id)?updateMask.fieldPaths=qrCode&updateMask.fieldPaths=qrCodeCreatedAt&key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let body: [String: Any] = [
            "fields": [
                "qrCode": ["stringValue": userQRCodeID],
                "qrCodeCreatedAt": ["timestampValue": ISO8601DateFormatter().string(from: Date())]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        } catch {
            print("❌ QR kod JSON hatası: \(error)")
            return
        }
        
        Task {
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                
                if let httpResponse = response as? HTTPURLResponse {
                    if httpResponse.statusCode == 200 {
                        print("✅ QR kod Firebase'e kaydedildi: \(userQRCodeID)")
                        await MainActor.run {
                            qrCodeSaved = true
                        }
                    } else {
                        if let errorStr = String(data: data, encoding: .utf8) {
                            print("⚠️ QR kod kaydetme yanıtı: \(errorStr)")
                        }
                    }
                }
            } catch {
                print("❌ QR kod kaydetme hatası: \(error)")
            }
        }
    }
    
    // MARK: - QR Code Generator
    func generateQRCode(from string: String) -> UIImage {
        filter.message = Data(string.utf8)
        
        if let outputImage = filter.outputImage {
            let transform = CGAffineTransform(scaleX: 10, y: 10)
            let scaledOutput = outputImage.transformed(by: transform)
            
            if let cgimg = context.createCGImage(scaledOutput, from: scaledOutput.extent) {
                return UIImage(cgImage: cgimg)
            }
        }
        
        return UIImage(systemName: "qrcode") ?? UIImage()
    }
    
    // MARK: - Load Vehicles
    private func loadVehicles() {
        // UserDefaults'tan araçları yükle
        if let data = UserDefaults.standard.data(forKey: "saved_vehicles"),
           let savedVehicles = try? JSONDecoder().decode([Vehicle].self, from: data) {
            vehicles = savedVehicles
            // İlk aracı varsayılan olarak seç
            if selectedVehicle == nil && !vehicles.isEmpty {
                selectedVehicle = vehicles.first
            }
        }
    }
}

// MARK: - QR and Payment Components (Moved back from modular state)

struct PaymentHistoryPlaceholderView: View {
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationView {
            VStack {
                Image(systemName: "doc.text.magnifyingglass").font(.system(size: 60)).foregroundColor(.gray.opacity(0.3)).padding()
                Text("İşlem Geçmişi Bulunmuyor").font(.headline).foregroundColor(.gray)
            }
            .navigationTitle("Geçmiş Ödemeler")
            .navigationBarItems(trailing: Button("Kapat") { dismiss() })
        }
    }
}

struct VehicleSelectorSheet: View {
    let vehicles: [Vehicle]
    @Binding var selectedVehicle: Vehicle?
    let onDismiss: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            Text("Araç Seç").font(.headline).padding()
            List(vehicles) { vehicle in
                Button(action: { selectedVehicle = vehicle; onDismiss() }) {
                    HStack {
                        Image(systemName: "car.fill").foregroundColor(.brandOrange)
                        Text(vehicle.displayName).font(.subheadline)
                        Spacer()
                        Text(vehicle.plate).font(.caption).foregroundColor(.gray)
                    }
                }
            }
        }
    }
}

struct FeatureRowQR: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon).font(.system(size: 20)).foregroundColor(.brandOrange).frame(width: 40)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .bold))
                Text(description).font(.system(size: 12)).foregroundColor(.gray)
            }
            Spacer()
        }.padding().background(Color.brandOrange.opacity(0.05)).cornerRadius(12)
    }
}

struct CornerBracket: View {
    let rotation: Double
    var body: some View {
        Image(systemName: "plus").font(.system(size: 24, weight: .light)).foregroundColor(.brandOrange.opacity(0.3)).rotationEffect(.degrees(45 + rotation))
    }
}

