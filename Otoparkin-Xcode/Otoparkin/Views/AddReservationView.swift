import SwiftUI
import UIKit

struct AddReservationView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: FirebaseAuthService
    @ObservedObject var viewModel: ParkingViewModel
    
    // Optional preselected parking lot (from map detail view)
    var preselectedParkingLot: ParkingLot? = nil
    
    @State private var selectedParkingLot: ParkingLot?
    @State private var selectedVehicle: Vehicle?
    @State private var userVehicles: [Vehicle] = []
    @State private var selectedDate = Date()
    @State private var startTime = Date()
    @State private var endTime = Date().addingTimeInterval(7200)
    @State private var isLoading = false
    @State private var showDatePicker = false
    @State private var showStartTimePicker = false
    @State private var showEndTimePicker = false
    @State private var isSubmitting = false
    @State private var showSuccess = false
    @State private var confirmedReservation: Reservation?
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showAddVehicle = false
    @State private var showParkingPicker = false
    
    var totalHours: Double {
        max(1, endTime.timeIntervalSince(startTime) / 3600)
    }
    
    var parkingFee: Double {
        guard let parking = selectedParkingLot else { return 0 }
        return parking.pricePerHour * totalHours
    }
    
    var serviceFee: Double { 2.50 }
    var totalFee: Double { parkingFee + serviceFee }
    
    // Kullanıcının kayıtlı araçlarını yükle
    func loadUserVehicles() {
        guard let data = UserDefaults.standard.data(forKey: "saved_vehicles"),
              let vehicles = try? JSONDecoder().decode([Vehicle].self, from: data) else {
            userVehicles = []
            return
        }
        userVehicles = vehicles
        // İlk aracı seç
        if selectedVehicle == nil && !vehicles.isEmpty {
            selectedVehicle = vehicles.first
        }
    }
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(hex: "f8f9fa"))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Text("Rezervasyon Yap")
                        .font(.system(size: 17, weight: .bold))
                    
                    Spacer()
                    
                    Button(action: {}) {
                        Image(systemName: "ellipsis")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color(hex: "f8f9fa"))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 12)
                .padding(.bottom, 16)
                
                ScrollView {
                    VStack(spacing: 24) {
                        // OTOPARK SEÇİMİ
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                            Text("Otopark Seçimi")
                                .font(.system(size: 16, weight: .bold))
                                
                                Spacer()
                                
                                if !viewModel.parkingLots.isEmpty {
                                    Text("\(viewModel.parkingLots.count) otopark")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.gray)
                                }
                            }
                                .padding(.leading, 4)
                            
                            // Otopark seçme butonu
                            Button(action: { showParkingPicker = true }) {
                            HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange.opacity(0.1))
                                            .frame(width: 44, height: 44)
                                        Image(systemName: "parkingsign.circle.fill")
                                            .font(.system(size: 22))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("LİSTE")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.gray)
                                            .tracking(0.5)
                                        Text("Otopark Seç")
                                            .font(.system(size: 15, weight: .bold))
                                            .foregroundColor(.primary)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.gray)
                                }
                                .padding(14)
                                .background(Color.white)
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                                )
                            }
                            
                            // Selected Parking Card
                            if let parking = selectedParkingLot {
                                SelectedParkingCard(parking: parking)
                                    .onTapGesture {
                                        showParkingPicker = true
                                    }
                            } else if isLoading {
                                HStack {
                                    ProgressView()
                                    Text("Otoparklar yükleniyor...")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                            } else if viewModel.parkingLots.isEmpty {
                                VStack(spacing: 12) {
                                    Image(systemName: "parkingsign.circle")
                                        .font(.system(size: 40))
                                        .foregroundColor(.gray.opacity(0.5))
                                    Text("Otopark bulunamadı")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                    Button("Yenile") {
                                        Task {
                                            isLoading = true
                                            await viewModel.loadParkingsFromFirebase()
                                            isLoading = false
                                        }
                                    }
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(.brandOrange)
                                }
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 20)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // ARAÇ SEÇİMİ
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                            Text("Araç Seçimi")
                                .font(.system(size: 16, weight: .bold))
                                
                                Spacer()
                                
                                if !userVehicles.isEmpty {
                                    Text("\(userVehicles.count) araç")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.gray)
                                }
                            }
                            .padding(.horizontal, 24)
                            
                            if userVehicles.isEmpty {
                                // Araç yok - Ekle butonu göster
                                Button(action: { showAddVehicle = true }) {
                                    HStack(spacing: 16) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.brandOrange.opacity(0.1))
                                                .frame(width: 56, height: 56)
                                            Image(systemName: "car.badge.gearshape.fill")
                                                .font(.system(size: 24))
                                                .foregroundColor(.brandOrange)
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("Araç Ekleyin")
                                                .font(.system(size: 16, weight: .bold))
                                                .foregroundColor(.primary)
                                            Text("Rezervasyon için aracınızı eklemeniz gerekiyor")
                                                .font(.system(size: 12))
                                                .foregroundColor(.gray)
                                        }
                                        
                                        Spacer()
                                        
                                        Image(systemName: "plus.circle.fill")
                                            .font(.system(size: 24))
                                            .foregroundColor(.brandOrange)
                                    }
                                    .padding(16)
                                    .background(Color.brandOrange.opacity(0.05))
                                    .cornerRadius(16)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.brandOrange.opacity(0.2), lineWidth: 1)
                                    )
                                }
                                .padding(.horizontal, 20)
                            } else {
                                // Kullanıcının araçlarını göster
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 12) {
                                        ForEach(userVehicles) { vehicle in
                                    VehicleSelectionCard(
                                                brand: vehicle.displayName,
                                                plate: vehicle.plate,
                                                isSelected: selectedVehicle?.id == vehicle.id,
                                                action: { 
                                                    withAnimation(.spring(response: 0.3)) {
                                                        selectedVehicle = vehicle 
                                                    }
                                                }
                                    )
                                        }
                                    
                                        // Yeni Araç Ekle Butonu
                                        Button(action: { showAddVehicle = true }) {
                                        VStack(spacing: 8) {
                                            ZStack {
                                                Circle()
                                                    .fill(Color.gray.opacity(0.1))
                                                    .frame(width: 40, height: 40)
                                                Image(systemName: "plus")
                                                    .font(.system(size: 18))
                                                    .foregroundColor(.gray)
                                            }
                                            Text("Yeni Ekle")
                                                .font(.system(size: 12, weight: .bold))
                                                .foregroundColor(.gray)
                                        }
                                        .frame(width: 100, height: 120)
                                        .background(Color.white)
                                        .cornerRadius(16)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 16)
                                                .stroke(style: StrokeStyle(lineWidth: 1, dash: [5]))
                                                .foregroundColor(.gray.opacity(0.3))
                                        )
                                    }
                                }
                                .padding(.horizontal, 20)
                                }
                            }
                        }
                        
                        // ZAMAN ARALIĞI
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Zaman Aralığı")
                                .font(.system(size: 16, weight: .bold))
                                .padding(.leading, 4)
                            
                            // Entry Time
                            TimeSelectionRow(
                                icon: "arrow.right.circle.fill",
                                iconColor: .green,
                                label: "Giriş Zamanı",
                                date: startTime,
                                action: { showStartTimePicker = true }
                            )
                            
                            // Exit Time
                            TimeSelectionRow(
                                icon: "arrow.left.circle.fill",
                                iconColor: .red,
                                label: "Çıkış Zamanı",
                                date: endTime,
                                action: { showEndTimePicker = true }
                            )
                            
                            // Duration Badge
                            HStack {
                                Spacer()
                                HStack(spacing: 8) {
                                    Image(systemName: "clock.fill")
                                        .font(.system(size: 14))
                                    Text("Toplam Süre: \(Int(totalHours)) Saat")
                                        .font(.system(size: 14, weight: .bold))
                                }
                                .foregroundColor(.brandOrange)
                                .padding(.horizontal, 16)
                                .padding(.vertical, 10)
                                .background(Color.brandOrange.opacity(0.1))
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.brandOrange.opacity(0.2), lineWidth: 1)
                                )
                                Spacer()
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        // ÖDEME ÖZETİ
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Ödeme Özeti")
                                .font(.system(size: 14, weight: .bold))
                            
                            VStack(spacing: 12) {
                                HStack {
                                    Text("Park Ücreti (\(Int(totalHours)) saat)")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Text("₺\(String(format: "%.2f", parkingFee))")
                                        .font(.system(size: 14, weight: .bold))
                                }
                                
                                HStack {
                                    Text("Hizmet Bedeli")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Text("₺\(String(format: "%.2f", serviceFee))")
                                        .font(.system(size: 14, weight: .bold))
                                }
                                
                                Divider()
                                
                                HStack {
                                    Text("Toplam Tutar")
                                        .font(.system(size: 16, weight: .bold))
                                    Spacer()
                                    Text("₺\(String(format: "%.2f", totalFee))")
                                        .font(.system(size: 20, weight: .heavy))
                                        .foregroundColor(.brandOrange)
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.white)
                        .cornerRadius(16)
                        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
                        .overlay(
                            RoundedRectangle(cornerRadius: 16)
                                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                        )
                        .padding(.horizontal, 20)
                        
                        // CONFIRM BUTTON
                        VStack(spacing: 12) {
                            Button(action: {
                                confirmReservation()
                            }) {
                                HStack(spacing: 12) {
                                    if isSubmitting {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Text("Rezervasyonu Onayla")
                                            .font(.system(size: 16, weight: .bold))
                                        Image(systemName: "arrow.right")
                                            .font(.system(size: 16, weight: .bold))
                                    }
                                }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 56)
                                .background(Color.brandOrange)
                                .cornerRadius(16)
                                .shadow(color: Color.brandOrange.opacity(0.4), radius: 12, x: 0, y: 6)
                            }
                            .disabled(isSubmitting || selectedParkingLot == nil || selectedVehicle == nil)
                            .opacity((selectedParkingLot == nil || selectedVehicle == nil) ? 0.6 : 1.0)
                            
                            if selectedVehicle == nil && !userVehicles.isEmpty {
                                Text("⚠️ Lütfen bir araç seçin")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.orange)
                            } else if userVehicles.isEmpty {
                                Text("⚠️ Rezervasyon için araç eklemeniz gerekiyor")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.orange)
                            }
                            
                            Text("Rezervasyonu onaylayarak Kullanım Koşulları'nı kabul etmiş olursunuz.")
                                .font(.system(size: 10))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 20)
                        .padding(.bottom, 40)
                    }
                    .padding(.top, 8)
                }
            }
        }
        .sheet(isPresented: $showStartTimePicker) {
            TimePickerSheet(selectedTime: $startTime, title: "Giriş Zamanı")
        }
        .sheet(isPresented: $showEndTimePicker) {
            TimePickerSheet(selectedTime: $endTime, title: "Çıkış Zamanı")
        }
        .fullScreenCover(isPresented: $showSuccess) {
            if let reservation = confirmedReservation {
                ReservationConfirmationView(
                    reservation: reservation,
                    onViewReservations: {
                        showSuccess = false
                        dismiss()
                    },
                    onGoHome: {
                        showSuccess = false
                        dismiss()
                    }
                )
            }
        }
        .alert("Hata", isPresented: $showError) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .onAppear {
            // Kullanıcının araçlarını yükle
            loadUserVehicles()
            
            // Eğer preselected parking lot varsa, onu seç
            if let preselected = preselectedParkingLot {
                selectedParkingLot = preselected
                // ViewModel'e de ekle (eğer yoksa)
                if !viewModel.parkingLots.contains(where: { $0.id == preselected.id }) {
                    viewModel.parkingLots.insert(preselected, at: 0)
                }
                isLoading = false
            } else {
                // Preselected yoksa Firebase'den yükle
            Task {
                isLoading = true
                await viewModel.loadParkingsFromFirebase()
                if selectedParkingLot == nil {
                    selectedParkingLot = viewModel.parkingLots.first
                }
                isLoading = false
            }
            }
        }
        .sheet(isPresented: $showAddVehicle, onDismiss: {
            // Araç eklendikten sonra listeyi güncelle
            loadUserVehicles()
        }) {
            AddVehicleView()
        }
        .sheet(isPresented: $showParkingPicker) {
            ParkingPickerView(
                parkingLots: viewModel.parkingLots,
                selectedParking: $selectedParkingLot,
                onSelect: { parking in
                    selectedParkingLot = parking
                    showParkingPicker = false
                }
            )
        }
    }
    
    func confirmReservation() {
        // Otopark kontrolü
        guard let parking = selectedParkingLot else {
            errorMessage = "Lütfen bir otopark seçin"
            showError = true
            return
        }
        
        // Araç kontrolü
        guard let vehicle = selectedVehicle else {
            errorMessage = "Lütfen bir araç seçin veya yeni araç ekleyin"
            showError = true
            return
        }
        
        // Kullanıcı kontrolü
        guard let userId = authService.currentUser?.id else {
            errorMessage = "Lütfen giriş yapın"
            showError = true
            return
        }
        
        // Token kontrolü
        if authService.token == nil {
            print("❌ Rezervasyon hatası: authService.token nil")
            print("ℹ️ currentUser: \(authService.currentUser?.id ?? "nil")")
            print("ℹ️ isLoggedIn: \(authService.isLoggedIn)")
            
            errorMessage = "Oturum süresi dolmuş. Lütfen çıkış yapıp tekrar giriş yapın."
            showError = true
            return
        }
        let token = authService.token!
        
        isSubmitting = true
        
        // Haptic feedback for button press
        let impactGenerator = UIImpactFeedbackGenerator(style: .medium)
        impactGenerator.impactOccurred()
        
        Task {
            let reservation = Reservation(
                id: UUID().uuidString,
                userId: userId,
                parkingLotId: parking.id,
                parkingLotName: parking.name,
                parkingLotAddress: parking.address,
                startDate: startTime,
                endDate: endTime,
                pricePerHour: parking.pricePerHour,
                vehiclePlate: vehicle.plate,
                status: .upcoming,
                createdAt: Date()
            )
            
            let result = await saveReservationToFirebase(reservation: reservation, token: token)
            
            await MainActor.run {
                isSubmitting = false
                switch result {
                case .success:
                    // Store the reservation for the confirmation view
                    confirmedReservation = reservation
                    
                    // Success haptic
                    let successGenerator = UINotificationFeedbackGenerator()
                    successGenerator.notificationOccurred(.success)
                    
                    showSuccess = true
                case .failure(let error):
                    errorMessage = error.localizedDescription
                    showError = true
                    // Error haptic
                    let errorGenerator = UINotificationFeedbackGenerator()
                    errorGenerator.notificationOccurred(.error)
                }
            }
        }
    }
    
    func saveReservationToFirebase(reservation: Reservation, token: String, isRetry: Bool = false) async -> Result<Void, Error> {
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/reservations?key=\(FirebaseConfig.apiKey)")!
        
        let dateFormatter = ISO8601DateFormatter()
        
        let body: [String: Any] = [
            "fields": [
                "userId": ["stringValue": reservation.userId],
                "parkingLotId": ["stringValue": reservation.parkingLotId],
                "parkingLotName": ["stringValue": reservation.parkingLotName],
                "parkingLotAddress": ["stringValue": reservation.parkingLotAddress],
                "vehiclePlate": ["stringValue": reservation.vehiclePlate ?? ""],
                "startDate": ["timestampValue": dateFormatter.string(from: reservation.startDate)],
                "endDate": ["timestampValue": dateFormatter.string(from: reservation.endDate)],
                "pricePerHour": ["doubleValue": reservation.pricePerHour],
                "status": ["stringValue": reservation.status.rawValue],
                "createdAt": ["timestampValue": dateFormatter.string(from: reservation.createdAt)]
            ]
        ]
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        print("🔐 Request attempt (Retry: \(isRetry)) - Token length: \(token.count)")
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(NSError(domain: "ReservationError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Bağlantı hatası"]))
            }
            
            print("📥 Firebase Response Status: \(httpResponse.statusCode)")
            
            if httpResponse.statusCode == 200 {
                print("✅ Reservation saved successfully")
                return .success(())
            } else {
                let errorStr = String(data: data, encoding: .utf8) ?? "Bilinmeyen hata"
                print("❌ Firebase Error Body: \(errorStr)")
                
                // Parse Firebase error
                if let errorData = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = errorData["error"] as? [String: Any] {
                    
                    let message = error["message"] as? String ?? "Bilinmeyen hata"
                    let status = error["status"] as? String ?? ""
                    
                    // Token expired veya yetki hatası ise yenilemeyi dene (sadece bir kez)
                    if !isRetry && (httpResponse.statusCode == 401 || httpResponse.statusCode == 403 || message.contains("UNAUTHENTICATED") || message.contains("PERMISSION_DENIED")) {
                        print("🔄 Token süresi dolmuş veya geçersiz olabilir, yenileniyor...")
                        let refreshResult = await authService.refreshAccessToken()
                        
                        switch refreshResult {
                        case .success(let newToken):
                            print("✅ Token yenilendi, tekrar deneniyor...")
                            return await saveReservationToFirebase(reservation: reservation, token: newToken, isRetry: true)
                        case .failure:
                            print("❌ Token yenilenemedi, oturum kapatılıyor")
                            await MainActor.run { authService.logout() }
                            return .failure(NSError(domain: "ReservationError", code: 401, userInfo: [NSLocalizedDescriptionKey: "Oturum süresi dolmuş. Lütfen tekrar giriş yapın."]))
                        }
                    }
                    
                    // Detaylı hata mesajı döndür
                    let displayMessage = "Firebase Hatası (\(httpResponse.statusCode)): \(message)"
                    return .failure(NSError(domain: "ReservationError", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: displayMessage]))
                }
                
                return .failure(NSError(domain: "ReservationError", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "Hata (\(httpResponse.statusCode)): \(errorStr)"]))
            }
        } catch {
            print("❌ Reservation save network error: \(error.localizedDescription)")
            return .failure(NSError(domain: "ReservationError", code: -1, userInfo: [NSLocalizedDescriptionKey: "Ağ hatası: \(error.localizedDescription)"]))
        }
    }
}


// MARK: - Reservation Components (Moved back from modular state)

struct SelectedParkingCard: View {
    let parking: ParkingLot
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().fill(Color.brandOrange.opacity(0.1)).frame(width: 44, height: 44)
                Image(systemName: "parkingsign.circle.fill").font(.system(size: 20)).foregroundColor(.brandOrange)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(parking.name).font(.system(size: 15, weight: .bold))
                Text(parking.address).font(.system(size: 12)).foregroundColor(.gray).lineLimit(1)
            }
            Spacer()
        }
        .padding(14).background(Color.white).cornerRadius(16).shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.1), lineWidth: 1))
    }
}

struct VehicleSelectionCard: View {
    let brand: String
    let plate: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                ZStack {
                    Circle().fill(isSelected ? Color.white.opacity(0.2) : Color.brandOrange.opacity(0.1)).frame(width: 36, height: 36)
                    Image(systemName: "car.fill").font(.system(size: 16)).foregroundColor(isSelected ? .white : .brandOrange)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(brand).font(.system(size: 12, weight: .bold)).foregroundColor(isSelected ? .white : .primary)
                    Text(plate).font(.system(size: 10, weight: .medium)).foregroundColor(isSelected ? .white.opacity(0.8) : .gray)
                }
            }
            .frame(width: 100, height: 120, alignment: .leading).padding(12)
            .background(isSelected ? Color.brandOrange : Color.white).cornerRadius(16)
            .shadow(color: isSelected ? Color.brandOrange.opacity(0.3) : .black.opacity(0.05), radius: 8, x: 0, y: 4)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(isSelected ? Color.brandOrange : Color.gray.opacity(0.1), lineWidth: 1))
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct TimeSelectionRow: View {
    let icon: String
    let iconColor: Color
    let label: String
    let date: Date
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                Image(systemName: icon).font(.system(size: 20)).foregroundColor(iconColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label).font(.system(size: 12, weight: .bold)).foregroundColor(.gray)
                    Text(date, style: .time).font(.system(size: 16, weight: .bold)).foregroundColor(.primary)
                }
                Spacer()
                Image(systemName: "chevron.right").font(.system(size: 14)).foregroundColor(.gray)
            }
            .padding(16).background(Color.white).cornerRadius(16).shadow(color: .black.opacity(0.03), radius: 8)
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.gray.opacity(0.1), lineWidth: 1))
        }
    }
}

struct TimePickerSheet: View {
    @Binding var selectedTime: Date
    let title: String
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        VStack(spacing: 20) {
            Text(title).font(.headline).padding(.top)
            DatePicker("", selection: $selectedTime, displayedComponents: .hourAndMinute).datePickerStyle(.wheel).labelsHidden()
            Button("Tamam") { dismiss() }.font(.headline).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 50).background(Color.brandOrange).cornerRadius(12).padding()
        }.presentationDetents([.height(300)])
    }
}

struct ParkingPickerView: View {
    let parkingLots: [ParkingLot]
    @Binding var selectedParking: ParkingLot?
    let onSelect: (ParkingLot) -> Void
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            List(parkingLots) { parking in
                Button(action: { onSelect(parking); dismiss() }) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text(parking.name).font(.headline)
                            Text(parking.address).font(.caption).foregroundColor(.gray)
                        }
                        Spacer()
                        if selectedParking?.id == parking.id { Image(systemName: "checkmark").foregroundColor(.brandOrange) }
                    }
                }
            }
            .navigationTitle("Otopark Seç")
            .navigationBarItems(trailing: Button("Kapat") { dismiss() })
        }
    }
}
