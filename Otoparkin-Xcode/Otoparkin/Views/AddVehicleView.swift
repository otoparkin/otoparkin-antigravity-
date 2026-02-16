import SwiftUI
import UIKit

struct AddVehicleView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: FirebaseAuthService
    
    // Düzenleme modu için
    var editingVehicle: Vehicle?
    var isEditMode: Bool { editingVehicle != nil }
    
    @State private var brand = ""
    @State private var model = ""
    @State private var year = ""
    @State private var plate = ""
    @State private var color = "Beyaz"
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showSuccess = false
    @State private var vehicleImage: UIImage?
    @State private var showImagePicker = false
    @State private var showImageSourcePicker = false
    @State private var imageSourceType: UIImagePickerController.SourceType = .photoLibrary
    @State private var isPlateValid = false
    @State private var isSaving = false
    @State private var currentVehicleCount = 0
    
    let maxVehicles = 3
    let colors = ["Beyaz", "Siyah", "Gri", "Kırmızı", "Mavi", "Gümüş", "Yeşil", "Sarı", "Lacivert", "Turuncu"]
    
    init(editingVehicle: Vehicle? = nil) {
        self.editingVehicle = editingVehicle
    }
    
    var body: some View {
            ZStack {
            Color.white
                    .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top App Bar
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 48, height: 48)
                            .background(Color.gray.opacity(0.08))
                            .clipShape(Circle())
                    }
                    
                    Spacer()
                    
                    Text(isEditMode ? "Aracı Düzenle" : "Araç Ekle")
                        .font(.system(size: 18, weight: .bold))
                    
                    Spacer()
                    
                    // Araç sayısı göstergesi
                    Text("\(currentVehicleCount)/\(maxVehicles)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(currentVehicleCount >= maxVehicles ? .red : .gray)
                        .frame(width: 48, height: 48)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                
                // Limit uyarısı (sadece ekleme modunda)
                if currentVehicleCount >= maxVehicles && !isEditMode {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 14))
                        Text("En fazla \(maxVehicles) araç ekleyebilirsiniz")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                    .background(Color.red)
                }
                
                ScrollView {
                    VStack(spacing: 24) {
                        // Vehicle Photo Section
                        VStack(spacing: 16) {
                            Button(action: { showImageSourcePicker = true }) {
                                ZStack {
                                    // Photo Circle
                                    if let image = vehicleImage {
                                        Image(uiImage: image)
                                            .resizable()
                                            .aspectRatio(contentMode: .fill)
                                            .frame(width: 144, height: 144)
                                            .clipShape(Circle())
                                            .overlay(
                                                Circle()
                                                    .fill(Color.black.opacity(0.2))
                                            )
                                    } else {
                                        Circle()
                                            .fill(Color(hex: "f5f5f5"))
                                            .frame(width: 144, height: 144)
                                            .overlay(
                                                Circle()
                                                    .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                                                    .foregroundColor(Color.gray.opacity(0.3))
                                            )
                                    }
                                    
                                    // Camera Icon
                                    Image(systemName: "camera.fill")
                                        .font(.system(size: 28))
                                        .foregroundColor(vehicleImage != nil ? .white : .gray)
                                    
                                    // Plus Badge
                                    VStack {
                                        Spacer()
                                        HStack {
                                            Spacer()
                        ZStack {
                            Circle()
                                                    .fill(Color.brandOrange)
                                                    .frame(width: 36, height: 36)
                            
                                                Image(systemName: "plus")
                                                    .font(.system(size: 16, weight: .bold))
                                                    .foregroundColor(.white)
                                            }
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.white, lineWidth: 4)
                                            )
                                            .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                                        }
                                    }
                                    .frame(width: 144, height: 144)
                                }
                            }
                            
                            VStack(spacing: 4) {
                                Text("Fotoğraf Ekle")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(.primary)
                                
                                Text("Aracınızın fotoğrafını yükleyin veya çekin")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.gray)
                            }
                        }
                        .padding(.top, 8)
                        
                        // Form Fields
                        VStack(spacing: 20) {
                            // License Plate Input (Special Styling)
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Plaka")
                                    .font(.system(size: 14, weight: .bold))
                                    .padding(.leading, 4)
                                
                                HStack(spacing: 0) {
                                    // TR Badge
                                    VStack {
                                        Spacer()
                                        Text("TR")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundColor(.white)
                                        Spacer().frame(height: 8)
                                    }
                                    .frame(width: 48)
                                    .frame(maxHeight: .infinity)
                                    .background(Color(hex: "003399"))
                                    
                                    // Plate Input
                                    TextField("34 ABC 123", text: $plate)
                                        .font(.system(size: 20, weight: .bold))
                                        .textCase(.uppercase)
                                        .autocapitalization(.allCharacters)
                                        .tracking(2)
                                        .padding(.horizontal, 16)
                                        .onChange(of: plate) { newValue in
                                            validatePlate(newValue)
                                        }
                                    
                                    // Validation Icon
                                    if isPlateValid {
                                        Image(systemName: "checkmark.circle.fill")
                                            .font(.system(size: 20))
                                            .foregroundColor(.green)
                                            .padding(.trailing, 16)
                                    }
                                }
                                .frame(height: 56)
                                .background(Color.white)
                                    .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(isPlateValid ? Color.green.opacity(0.5) : Color.gray.opacity(0.2), lineWidth: 1)
                                )
                                .shadow(color: .black.opacity(0.03), radius: 4, x: 0, y: 2)
                            }
                            
                            // Brand & Model Row
                            HStack(spacing: 16) {
                                // Brand
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Marka")
                                        .font(.system(size: 14, weight: .bold))
                                        .padding(.leading, 4)
                                    
                                    TextField("Örn. Toyota", text: $brand)
                                        .font(.system(size: 16, weight: .medium))
                                        .padding(.horizontal, 16)
                                        .frame(height: 56)
                                        .background(Color(hex: "f8f8f8"))
                                        .cornerRadius(12)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                                        )
                            }
                            
                            // Model
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Model")
                                        .font(.system(size: 14, weight: .bold))
                                        .padding(.leading, 4)
                                
                                    TextField("Örn. Corolla", text: $model)
                                        .font(.system(size: 16, weight: .medium))
                                        .padding(.horizontal, 16)
                                        .frame(height: 56)
                                        .background(Color(hex: "f8f8f8"))
                                    .cornerRadius(12)
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                                        )
                                }
                            }
                            
                            // Year
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Yıl")
                                    .font(.system(size: 14, weight: .bold))
                                    .padding(.leading, 4)
                                
                                TextField("Örn. 2023", text: $year)
                                    .font(.system(size: 16, weight: .medium))
                                    .keyboardType(.numberPad)
                                    .padding(.horizontal, 16)
                                    .frame(height: 56)
                                    .background(Color(hex: "f8f8f8"))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                                    )
                            }
                            
                            // Color Selection
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Renk")
                                    .font(.system(size: 14, weight: .bold))
                                    .padding(.leading, 4)
                                
                                Menu {
                                    ForEach(colors, id: \.self) { colorOption in
                                        Button(action: { color = colorOption }) {
                                            HStack {
                                                Circle()
                                                    .fill(colorForName(colorOption))
                                                    .frame(width: 16, height: 16)
                                                Text(colorOption)
                                                if color == colorOption {
                                                    Spacer()
                                                    Image(systemName: "checkmark")
                                                }
                                            }
                                        }
                                    }
                                } label: {
                                    HStack {
                                        Circle()
                                            .fill(colorForName(color))
                                            .frame(width: 20, height: 20)
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                            )
                                        
                                        Text(color)
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundColor(.primary)
                                        
                                        Spacer()
                                        
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundColor(.gray)
                                    }
                                    .padding(.horizontal, 16)
                                    .frame(height: 56)
                                    .background(Color(hex: "f8f8f8"))
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                                    )
                                }
                            }
                        }
                        .padding(.horizontal, 24)
                        
                        // Save Button
                        Button(action: saveVehicle) {
                            HStack(spacing: 8) {
                                if isSaving {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text(isEditMode ? "Değişiklikleri Kaydet" : "Aracı Kaydet")
                                        .font(.system(size: 17, weight: .bold))
                                    
                                    Image(systemName: isEditMode ? "checkmark" : "arrow.right")
                                        .font(.system(size: 16, weight: .bold))
                                }
                            }
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background((currentVehicleCount >= maxVehicles && !isEditMode) ? Color.gray : Color.brandOrange)
                            .cornerRadius(28)
                            .shadow(color: (currentVehicleCount >= maxVehicles && !isEditMode) ? .clear : Color.brandOrange.opacity(0.3), radius: 10, x: 0, y: 5)
                        }
                        .disabled((currentVehicleCount >= maxVehicles && !isEditMode) || isSaving)
                        .padding(.horizontal, 24)
                        .padding(.top, 24)
                        .padding(.bottom, 40)
                    }
                    }
                }
            }
        .onAppear {
            loadCurrentVehicleCount()
            
            // Düzenleme modunda mevcut verileri yükle
            if let vehicle = editingVehicle {
                brand = vehicle.brand
                model = vehicle.model
                year = vehicle.year
                plate = vehicle.plate
                color = vehicle.color
                isPlateValid = true
            }
        }
        .confirmationDialog("Fotoğraf Ekle", isPresented: $showImageSourcePicker, titleVisibility: .visible) {
            Button("Kamera") {
                imageSourceType = .camera
                showImagePicker = true
            }
            Button("Galeri") {
                imageSourceType = .photoLibrary
                showImagePicker = true
            }
            Button("İptal", role: .cancel) {}
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePicker(image: $vehicleImage, sourceType: imageSourceType)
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
                Text(isEditMode ? "Aracınız başarıyla güncellendi!" : "Aracınız başarıyla eklendi!")
            }
    }
    
    // MARK: - Helper Functions
    
    private func loadCurrentVehicleCount() {
        let vehicles = getSavedVehicles()
        currentVehicleCount = vehicles.count
    }
    
    private func validatePlate(_ plate: String) {
        // Basit Türk plakası validasyonu (en az 5 karakter)
        isPlateValid = plate.count >= 5 && plate.contains(where: { $0.isNumber }) && plate.contains(where: { $0.isLetter })
    }
    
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
    
    func saveVehicle() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        // Araç limiti kontrolü (sadece ekleme modunda)
        if !isEditMode {
        guard currentVehicleCount < maxVehicles else {
            errorMessage = "En fazla \(maxVehicles) araç ekleyebilirsiniz. Yeni araç eklemek için mevcut araçlardan birini silin."
            showError = true
            return
            }
        }
        
        // Validasyon
        guard !plate.isEmpty, plate.count >= 5 else {
            errorMessage = "Lütfen geçerli bir plaka giriniz"
            showError = true
            return
        }
        
        guard !brand.isEmpty else {
            errorMessage = "Lütfen marka giriniz"
            showError = true
            return
        }
        
        guard !model.isEmpty else {
            errorMessage = "Lütfen model giriniz"
            showError = true
            return
        }
        
        // Yıl opsiyonel, ama girilmişse kontrol et
        if !year.isEmpty {
            guard let yearInt = Int(year), yearInt >= 1950, yearInt <= 2025 else {
            errorMessage = "Lütfen geçerli bir yıl giriniz (1950-2025)"
            showError = true
            return
        }
        }
        
        isSaving = true
        
        if isEditMode, let existingVehicle = editingVehicle {
            // Düzenleme modu - mevcut aracı güncelle
            var updatedVehicle = existingVehicle
            updatedVehicle.brand = brand
            updatedVehicle.model = model
            updatedVehicle.year = year.isEmpty ? "2024" : year
            updatedVehicle.plate = plate.uppercased()
            updatedVehicle.color = color
            
            // Yerel olarak güncelle
            var savedVehicles = getSavedVehicles()
            if let index = savedVehicles.firstIndex(where: { $0.id == existingVehicle.id }) {
                savedVehicles[index] = updatedVehicle
            }
            
            if let encoded = try? JSONEncoder().encode(savedVehicles) {
                UserDefaults.standard.set(encoded, forKey: "saved_vehicles")
            }
            
            // Firebase'de güncelle
            Task {
                await updateVehicleInFirebase(vehicle: updatedVehicle)
                
                await MainActor.run {
                    isSaving = false
                    let successGenerator = UINotificationFeedbackGenerator()
                    successGenerator.notificationOccurred(.success)
                    showSuccess = true
                }
            }
        } else {
            // Ekleme modu - yeni araç
        let vehicle = Vehicle(
            brand: brand,
            model: model,
            year: year.isEmpty ? "2024" : year,
            plate: plate.uppercased(),
            color: color
        )
        
        // Önce yerel olarak kaydet
        var savedVehicles = getSavedVehicles()
        savedVehicles.append(vehicle)
        
        if let encoded = try? JSONEncoder().encode(savedVehicles) {
            UserDefaults.standard.set(encoded, forKey: "saved_vehicles")
        }
        
        // Firebase'e kaydet
        Task {
            await saveVehicleToFirebase(vehicle: vehicle)
            
            await MainActor.run {
                isSaving = false
                let successGenerator = UINotificationFeedbackGenerator()
                successGenerator.notificationOccurred(.success)
        showSuccess = true
                }
            }
        }
    }
    
    func getSavedVehicles() -> [Vehicle] {
        guard let data = UserDefaults.standard.data(forKey: "saved_vehicles"),
              let vehicles = try? JSONDecoder().decode([Vehicle].self, from: data) else {
            return []
        }
        return vehicles
    }
    
    // MARK: - Firebase Integration
    
    func saveVehicleToFirebase(vehicle: Vehicle) async {
        guard let userId = authService.currentUser?.id,
              let token = authService.token else {
            print("⚠️ Kullanıcı giriş yapmamış, araç sadece yerel olarak kaydedildi")
            return
        }
        
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/vehicles?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let dateFormatter = ISO8601DateFormatter()
        
        let body: [String: Any] = [
            "fields": [
                "id": ["stringValue": vehicle.id.uuidString],
                "brand": ["stringValue": vehicle.brand],
                "model": ["stringValue": vehicle.model],
                "year": ["stringValue": vehicle.year],
                "plate": ["stringValue": vehicle.plate],
                "color": ["stringValue": vehicle.color],
                "addedDate": ["timestampValue": dateFormatter.string(from: vehicle.addedDate)]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200 {
                    print("✅ Araç Firebase'e kaydedildi: \(vehicle.plate)")
                } else {
                    if let errorStr = String(data: data, encoding: .utf8) {
                        print("❌ Firebase araç kayıt hatası: \(errorStr)")
                    }
                }
            }
        } catch {
            print("❌ Araç kayıt hatası: \(error.localizedDescription)")
        }
    }
    
    func updateVehicleInFirebase(vehicle: Vehicle) async {
        guard let userId = authService.currentUser?.id,
              let token = authService.token else {
            print("⚠️ Kullanıcı giriş yapmamış, araç sadece yerel olarak güncellendi")
            return
        }
        
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/vehicles/\(vehicle.id.uuidString)?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let dateFormatter = ISO8601DateFormatter()
        
        let body: [String: Any] = [
            "fields": [
                "id": ["stringValue": vehicle.id.uuidString],
                "brand": ["stringValue": vehicle.brand],
                "model": ["stringValue": vehicle.model],
                "year": ["stringValue": vehicle.year],
                "plate": ["stringValue": vehicle.plate],
                "color": ["stringValue": vehicle.color],
                "addedDate": ["timestampValue": dateFormatter.string(from: vehicle.addedDate)]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 200 {
                    print("✅ Araç Firebase'de güncellendi: \(vehicle.plate)")
                } else {
                    if let errorStr = String(data: data, encoding: .utf8) {
                        print("❌ Firebase araç güncelleme hatası: \(errorStr)")
                    }
                }
            }
        } catch {
            print("❌ Araç güncelleme hatası: \(error.localizedDescription)")
        }
    }
}

// MARK: - Image Picker
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var image: UIImage?
    let sourceType: UIImagePickerController.SourceType
    @Environment(\.dismiss) var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = sourceType
        picker.delegate = context.coordinator
        picker.allowsEditing = true
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]) {
            if let editedImage = info[.editedImage] as? UIImage {
                parent.image = editedImage
            } else if let originalImage = info[.originalImage] as? UIImage {
                parent.image = originalImage
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
