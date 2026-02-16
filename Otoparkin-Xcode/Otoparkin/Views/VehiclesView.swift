import SwiftUI
import UIKit

struct VehiclesView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    @State private var vehicles: [Vehicle] = []
    @State private var showAddVehicle = false
    @State private var vehicleToEdit: Vehicle?
    @State private var showEditVehicle = false
    
    let maxVehicles = 3
    
    var body: some View {
        ZStack {
            Color(UIColor.systemGroupedBackground)
                .ignoresSafeArea()
            
            if vehicles.isEmpty {
                // Boş durum
                VStack(spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(Color.brandOrange.opacity(0.1))
                            .frame(width: 140, height: 140)
                        
                        Image(systemName: "car.2.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.brandOrange.opacity(0.6))
                    }
                    
                    Text("Henüz Araç Yok")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("Otopark rezervasyonları için aracınızı ekleyin")
                        .font(.system(size: 15))
                        .foregroundColor(.gray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                    
                    Button(action: {
                        showAddVehicle = true
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 18))
                            Text("Araç Ekle")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 32)
                        .padding(.vertical, 14)
                        .background(Color.brandOrange)
                        .cornerRadius(25)
                        .shadow(color: Color.brandOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .padding(.top, 10)
                }
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        // Üst bilgi
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Kayıtlı Araçlarım")
                                    .font(.system(size: 20, weight: .bold))
                                Text("\(vehicles.count)/\(maxVehicles) araç")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.gray)
                            }
                            
                            Spacer()
                            
                            // İlerleme göstergesi
                            ZStack {
                                Circle()
                                    .stroke(Color.gray.opacity(0.2), lineWidth: 4)
                                    .frame(width: 50, height: 50)
                                
                                Circle()
                                    .trim(from: 0, to: CGFloat(vehicles.count) / CGFloat(maxVehicles))
                                    .stroke(vehicles.count >= maxVehicles ? Color.red : Color.brandOrange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                                    .frame(width: 50, height: 50)
                                    .rotationEffect(.degrees(-90))
                                
                                Text("\(vehicles.count)")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(vehicles.count >= maxVehicles ? .red : .brandOrange)
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.bottom, 8)
                        
                        ForEach(vehicles) { vehicle in
                            VehicleCard(vehicle: vehicle, onEdit: {
                                vehicleToEdit = vehicle
                                showEditVehicle = true
                            }, onDelete: {
                                deleteVehicle(vehicle)
                            })
                        }
                        
                        // Araç Ekle Butonu
                        if vehicles.count < maxVehicles {
                            Button(action: {
                                showAddVehicle = true
                            }) {
                                HStack(spacing: 10) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange.opacity(0.1))
                                            .frame(width: 50, height: 50)
                                        
                                        Image(systemName: "plus")
                                            .font(.system(size: 22, weight: .semibold))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Yeni Araç Ekle")
                                            .font(.system(size: 16, weight: .bold))
                                            .foregroundColor(.primary)
                                        
                                        Text("\(maxVehicles - vehicles.count) araç daha ekleyebilirsiniz")
                                            .font(.system(size: 12))
                                            .foregroundColor(.gray)
                                    }
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(.gray)
                                }
                                .padding(16)
                                .background(Color.white)
                                .cornerRadius(16)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 16)
                                        .stroke(Color.brandOrange.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [5]))
                                )
                            }
                        } else {
                            // Araç ekleme uyarısı
                            HStack(spacing: 10) {
                                Image(systemName: "info.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundColor(.orange)
                                
                                Text("Maksimum araç sayısına ulaştınız. Yeni araç eklemek için mevcut bir aracı silin.")
                                    .font(.system(size: 13))
                                    .foregroundColor(.gray)
                            }
                            .padding(14)
                            .background(Color.orange.opacity(0.1))
                            .cornerRadius(12)
                        }
                    }
                    .padding()
                }
            }
        }
        .navigationTitle("Araçlarım")
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                if vehicles.count < maxVehicles {
                    Button(action: {
                        showAddVehicle = true
                    }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 22))
                            .foregroundColor(.brandOrange)
                    }
                }
            }
        }
        .sheet(isPresented: $showAddVehicle) {
            AddVehicleView()
                .environmentObject(authService)
        }
        .sheet(isPresented: $showEditVehicle) {
            if let vehicle = vehicleToEdit {
                AddVehicleView(editingVehicle: vehicle)
                    .environmentObject(authService)
            }
        }
        .onAppear {
            loadVehicles()
        }
        .onChange(of: showAddVehicle) { newValue in
            if !newValue {
                loadVehicles()
            }
        }
        .onChange(of: showEditVehicle) { newValue in
            if !newValue {
                loadVehicles()
            }
        }
    }
    
    func loadVehicles() {
        // Önce yerel verileri yükle (hızlı gösterim için)
        if let data = UserDefaults.standard.data(forKey: "saved_vehicles"),
           let localVehicles = try? JSONDecoder().decode([Vehicle].self, from: data) {
            vehicles = localVehicles
        }
        
        // Firebase'den güncel verileri çek
        Task {
            await loadVehiclesFromFirebase()
        }
    }
    
    func loadVehiclesFromFirebase() async {
        guard let userId = authService.currentUser?.id,
              let token = authService.token else {
            print("⚠️ Kullanıcı giriş yapmamış, sadece yerel araçlar gösteriliyor")
            return
        }
        
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/vehicles?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let documents = json["documents"] as? [[String: Any]] {
                    
                    var firebaseVehicles: [Vehicle] = []
                    let dateFormatter = ISO8601DateFormatter()
                    
                    for doc in documents {
                        if let fields = doc["fields"] as? [String: Any] {
                            let id = (fields["id"] as? [String: Any])?["stringValue"] as? String ?? UUID().uuidString
                            let brand = (fields["brand"] as? [String: Any])?["stringValue"] as? String ?? ""
                            let model = (fields["model"] as? [String: Any])?["stringValue"] as? String ?? ""
                            let year = (fields["year"] as? [String: Any])?["stringValue"] as? String ?? ""
                            let plate = (fields["plate"] as? [String: Any])?["stringValue"] as? String ?? ""
                            let color = (fields["color"] as? [String: Any])?["stringValue"] as? String ?? ""
                            let addedDateStr = (fields["addedDate"] as? [String: Any])?["timestampValue"] as? String ?? ""
                            let addedDate = dateFormatter.date(from: addedDateStr) ?? Date()
                            
                            var vehicle = Vehicle(brand: brand, model: model, year: year, plate: plate, color: color)
                            if let uuid = UUID(uuidString: id) {
                                vehicle.id = uuid
                            }
                            vehicle.addedDate = addedDate
                            firebaseVehicles.append(vehicle)
                        }
                    }
                    
                    await MainActor.run {
                        self.vehicles = firebaseVehicles
                        
                        // Yerel depolamayı da güncelle (senkronize tut)
                        if let encoded = try? JSONEncoder().encode(firebaseVehicles) {
                            UserDefaults.standard.set(encoded, forKey: "saved_vehicles")
                        }
                        
                        print("✅ Firebase'den \(firebaseVehicles.count) araç yüklendi")
                    }
                } else {
                    print("📭 Firebase'de araç bulunamadı")
                }
            }
        } catch {
            print("❌ Firebase'den araç yükleme hatası: \(error.localizedDescription)")
        }
    }
    
    func deleteVehicle(_ vehicle: Vehicle) {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        vehicles.removeAll { $0.id == vehicle.id }
        
        if let encoded = try? JSONEncoder().encode(vehicles) {
            UserDefaults.standard.set(encoded, forKey: "saved_vehicles")
        }
        
        // Firebase'den de sil
        Task {
            await deleteVehicleFromFirebase(vehicle: vehicle)
        }
    }
    
    func deleteVehicleFromFirebase(vehicle: Vehicle) async {
        guard let userId = authService.currentUser?.id,
              let token = authService.token else {
            print("⚠️ Kullanıcı giriş yapmamış, araç sadece yerel olarak silindi")
            return
        }
        
        // Firebase'deki araç belgelerini bul ve sil
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/vehicles/\(vehicle.id.uuidString)?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200 || httpResponse.statusCode == 404 {
                    print("✅ Araç Firebase'den silindi: \(vehicle.plate)")
                } else {
                    print("⚠️ Firebase araç silme yanıtı: \(httpResponse.statusCode)")
                }
            }
        } catch {
            print("❌ Araç silme hatası: \(error.localizedDescription)")
        }
    }
}

struct VehicleCard: View {
    let vehicle: Vehicle
    let onEdit: () -> Void
    let onDelete: () -> Void
    @State private var showDeleteAlert = false
    
    private func colorForName(_ name: String) -> Color {
        switch name {
        case "Beyaz": return .white
        case "Siyah": return .black
        case "Gri": return .gray
        case "Kırmızı": return .red
        case "Mavi": return .blue
        case "Gümüş": return Color(hex: "C0C0C0")
        case "Yeşil": return .green
        case "Sarı": return .yellow
        case "Lacivert": return Color(hex: "000080")
        case "Turuncu": return .orange
        default: return .gray
        }
    }
    
    var body: some View {
        ZStack(alignment: .topTrailing) {
            // Ana kart - tıklanabilir
            Button(action: onEdit) {
            HStack(spacing: 16) {
                // Araç ikonu ve renk
                ZStack {
                    Circle()
                        .fill(Color.brandOrange.opacity(0.1))
                        .frame(width: 64, height: 64)
                    
                    Image(systemName: "car.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.brandOrange)
                    
                    // Renk göstergesi
                    Circle()
                        .fill(colorForName(vehicle.color))
                        .frame(width: 16, height: 16)
                        .overlay(
                            Circle()
                                .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                        )
                        .offset(x: 22, y: 22)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                        HStack {
                    Text(vehicle.displayName)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.primary)
                            
                            // Düzenle ikonu
                            Image(systemName: "pencil.circle.fill")
                                .font(.system(size: 14))
                                .foregroundColor(.brandOrange.opacity(0.6))
                        }
                    
                    // Plaka
                    HStack(spacing: 0) {
                        Rectangle()
                            .fill(Color(hex: "003399"))
                            .frame(width: 24, height: 24)
                            .overlay(
                                Text("TR")
                                    .font(.system(size: 7, weight: .bold))
                                    .foregroundColor(.white)
                            )
                            .roundedCorner(4, corners: [.topLeft, .bottomLeft])
                        
                        Text(vehicle.plate)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.primary)
                            .tracking(1)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 4)
                            .background(Color.gray.opacity(0.1))
                            .roundedCorner(4, corners: [.topRight, .bottomRight])
                    }
                    
                    HStack(spacing: 16) {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                                .font(.system(size: 11))
                                .foregroundColor(.gray)
                            Text(vehicle.year)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.gray)
                        }
                        
                        HStack(spacing: 4) {
                            Image(systemName: "paintpalette.fill")
                                .font(.system(size: 11))
                                .foregroundColor(.gray)
                            Text(vehicle.color)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.gray)
                        }
                    }
                }
                
                Spacer()
                    
                    // Düzenle oku
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(.gray.opacity(0.4))
            }
            .padding(16)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 4)
            }
            .buttonStyle(PlainButtonStyle())
            
            // Sil butonu
            Button(action: {
                showDeleteAlert = true
            }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.gray.opacity(0.5))
                    .background(Circle().fill(Color.white))
            }
            .padding(8)
        }
        .alert("Aracı Sil", isPresented: $showDeleteAlert) {
            Button("İptal", role: .cancel) { }
            Button("Sil", role: .destructive) {
                onDelete()
            }
        } message: {
            Text("\(vehicle.displayName) (\(vehicle.plate)) aracını silmek istediğinize emin misiniz?")
        }
    }
}
