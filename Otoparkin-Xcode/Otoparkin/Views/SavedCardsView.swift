import SwiftUI

struct SavedCardsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: FirebaseAuthService
    
    var body: some View {
        PaymentMethodsView()
            .navigationBarHidden(true)
    }
}

// MARK: - Payment Methods List View
struct PaymentMethodsView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: FirebaseAuthService
    
    @State private var paymentMethods: [PaymentMethod] = []
    @State private var isLoading = true
    @State private var showAddCard = false
    @State private var editingMethod: PaymentMethod? = nil
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.systemGroupedBackground).ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if isLoading {
                        Spacer()
                        ProgressView()
                            .scaleEffect(1.2)
                        Spacer()
                    } else if paymentMethods.isEmpty {
                        emptyStateView
                    } else {
                        cardsListView
                    }
                }
            }
            .navigationTitle("Ödeme Yöntemlerim")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                    .foregroundColor(.brandOrange)
                }
            }
            .onAppear {
                loadPaymentMethods()
            }
            .sheet(isPresented: $showAddCard) {
                AddPaymentMethodView(editingMethod: editingMethod, onSave: { method in
                    if editingMethod != nil {
                        updatePaymentMethod(method)
                    } else {
                        savePaymentMethod(method)
                    }
                    editingMethod = nil
                })
                .environmentObject(authService)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Spacer()
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 100, height: 100)
                Image(systemName: "creditcard.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.brandOrange)
            }
            Text("Kayıtlı Kart Yok")
                .font(.system(size: 20, weight: .bold))
            Text("Ödeme yapmak için bir kart ekleyin")
                .font(.system(size: 14))
                .foregroundColor(.secondary)
            Button(action: { showAddCard = true }) {
                HStack(spacing: 8) {
                    Image(systemName: "plus.circle.fill")
                    Text("Kart Ekle")
                        .font(.system(size: 16, weight: .bold))
                }
                .foregroundColor(.white)
                .padding(.horizontal, 32)
                .padding(.vertical, 14)
                .background(Color.brandOrange)
                .cornerRadius(28)
            }
            Spacer()
        }
    }
    
    private var cardsListView: some View {
        ScrollView {
            VStack(spacing: 16) {
                ForEach(paymentMethods) { method in
                    PaymentMethodCard(method: method, onDelete: {
                        deletePaymentMethod(method)
                    }, onSetDefault: {
                        setDefaultPaymentMethod(method)
                    }, onEdit: {
                        editingMethod = method
                        showAddCard = true
                    })
                }
                addNewCardButton
            }
            .padding()
        }
    }
    
    private var addNewCardButton: some View {
        Button(action: { showAddCard = true }) {
            HStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.brandOrange.opacity(0.1))
                        .frame(width: 44, height: 44)
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.brandOrange)
                }
                Text("Yeni Kart Ekle")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
            }
            .padding(16)
            .background(Color(UIColor.secondarySystemGroupedBackground))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.brandOrange.opacity(0.3), style: StrokeStyle(lineWidth: 1.5, dash: [5]))
            )
        }
    }
    
    // MARK: - Firebase Operations
    private func loadPaymentMethods() {
        guard let userId = authService.currentUser?.id,
              let token = authService.token else {
            isLoading = false
            return
        }
        
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/paymentMethods?key=\(FirebaseConfig.apiKey)")!
        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        Task {
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                
                if let httpResponse = response as? HTTPURLResponse {
                    if httpResponse.statusCode == 200 {
                        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                           let documents = json["documents"] as? [[String: Any]] {
                            var methods: [PaymentMethod] = []
                            for doc in documents {
                                if let fields = doc["fields"] as? [String: Any],
                                   let name = doc["name"] as? String {
                                    let docId = name.components(separatedBy: "/").last ?? UUID().uuidString
                                    let method = PaymentMethod(
                                        id: docId,
                                        cardNumber: (fields["cardNumber"] as? [String: Any])?["stringValue"] as? String ?? "",
                                        cardHolder: (fields["cardHolder"] as? [String: Any])?["stringValue"] as? String ?? "",
                                        expiryDate: (fields["expiryDate"] as? [String: Any])?["stringValue"] as? String ?? "",
                                        cardType: (fields["cardType"] as? [String: Any])?["stringValue"] as? String ?? "visa",
                                        isDefault: (fields["isDefault"] as? [String: Any])?["booleanValue"] as? Bool ?? false
                                    )
                                    methods.append(method)
                                }
                            }
                            await MainActor.run {
                                self.paymentMethods = methods.sorted(by: { $0.isDefault && !$1.isDefault })
                                self.isLoading = false
                            }
                        } else {
                            // Liste boş olabilir
                            await MainActor.run { 
                                self.paymentMethods = []
                                self.isLoading = false 
                            }
                        }
                    } else {
                        print("❌ Kartlar yüklenemedi: HTTP \(httpResponse.statusCode)")
                        await MainActor.run { self.isLoading = false }
                    }
                }
            } catch {
                print("❌ Kartlar yüklenirken ağ hatası: \(error.localizedDescription)")
                await MainActor.run { isLoading = false }
            }
        }
    }
    
    private func savePaymentMethod(_ method: PaymentMethod) {
        guard let userId = authService.currentUser?.id, let token = authService.token else { 
            print("❌ Error: No user ID or token found for saving card")
            return 
        }
        
        print("💳 Saving new card for user: \(userId)")
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/paymentMethods?key=\(FirebaseConfig.apiKey)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        let body: [String: Any] = [
            "fields": [
                "cardNumber": ["stringValue": method.cardNumber],
                "cardHolder": ["stringValue": method.cardHolder],
                "expiryDate": ["stringValue": method.expiryDate],
                "cardType": ["stringValue": method.cardType],
                "isDefault": ["booleanValue": paymentMethods.isEmpty]
            ]
        ]
        
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        
        Task {
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse {
                    print("📡 Card save response status: \(httpResponse.statusCode)")
                    if (200...299).contains(httpResponse.statusCode) {
                        print("✅ Kart başarıyla Firestore'a kaydedildi")
                        await MainActor.run { loadPaymentMethods() }
                    } else {
                        if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                            print("❌ Firestore Hatası: \(errorJson)")
                        }
                    }
                }
            } catch { 
                print("❌ Kart kaydedilirken ağ hatası: \(error.localizedDescription)") 
            }
        }
    }

    private func updatePaymentMethod(_ method: PaymentMethod) {
        guard let userId = authService.currentUser?.id, let token = authService.token else { return }
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/paymentMethods/\(method.id)?key=\(FirebaseConfig.apiKey)")!
        var request = URLRequest(url: url)
        request.httpMethod = "PATCH"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        let body: [String: Any] = [
            "fields": [
                "cardNumber": ["stringValue": method.cardNumber],
                "cardHolder": ["stringValue": method.cardHolder],
                "expiryDate": ["stringValue": method.expiryDate],
                "cardType": ["stringValue": method.cardType],
                "isDefault": ["booleanValue": method.isDefault]
            ]
        ]
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)
        Task {
            do {
                let (_, response) = try await URLSession.shared.data(for: request)
                if let httpResponse = response as? HTTPURLResponse, (httpResponse.statusCode == 200 || httpResponse.statusCode == 204) {
                    await MainActor.run { loadPaymentMethods() }
                }
            } catch { print("❌ Error updating: \(error)") }
        }
    }
    
    private func deletePaymentMethod(_ method: PaymentMethod) {
        guard let userId = authService.currentUser?.id, let token = authService.token else { return }
        let url = URL(string: "\(FirebaseConfig.firestoreURL)/users/\(userId)/paymentMethods/\(method.id)?key=\(FirebaseConfig.apiKey)")!
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        Task {
            do {
                let (_, _) = try await URLSession.shared.data(for: request)
                await MainActor.run { paymentMethods.removeAll { $0.id == method.id } }
            } catch { print("❌ Error deleting: \(error)") }
        }
    }
    
    private func setDefaultPaymentMethod(_ method: PaymentMethod) {
        if let index = paymentMethods.firstIndex(where: { $0.id == method.id }) {
            var updated = paymentMethods
            for i in 0..<updated.count {
                updated[i].isDefault = (i == index)
            }
            paymentMethods = updated
        }
    }
}

// MARK: - Payment Method Card view
struct PaymentMethodCard: View {
    let method: PaymentMethod
    let onDelete: () -> Void
    let onSetDefault: () -> Void
    let onEdit: () -> Void
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(method.isDefault ? Color.brandOrange.opacity(0.1) : Color.gray.opacity(0.1))
                    .frame(width: 56, height: 40)
                Image(systemName: method.cardIcon)
                    .font(.system(size: 24))
                    .foregroundColor(method.isDefault ? .brandOrange : .gray)
            }
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(method.maskedNumber)
                        .font(.system(size: 15, weight: .semibold))
                    if method.isDefault {
                        Text("Varsayılan")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.brandOrange)
                            .cornerRadius(8)
                    }
                }
                Text(method.cardHolder)
                    .font(.system(size: 12))
                    .foregroundColor(.secondary)
            }
            Spacer()
            Menu {
                if !method.isDefault {
                    Button(action: onSetDefault) { Label("Varsayılan Yap", systemImage: "checkmark.circle") }
                }
                Button(action: onEdit) { Label("Düzenle", systemImage: "pencil") }
                Button(role: .destructive, action: onDelete) { Label("Kartı Sil", systemImage: "trash") }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 18))
                    .foregroundColor(.secondary)
                    .frame(width: 32, height: 32)
            }
        }
        .padding(16)
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(16)
    }
}

// MARK: - Add Payment Method View
struct AddPaymentMethodView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: FirebaseAuthService
    let editingMethod: PaymentMethod?
    let onSave: (PaymentMethod) -> Void
    @State private var cardNumber = ""
    @State private var cardHolder = ""
    @State private var expiryDate = ""
    @State private var cvv = ""
    @State private var isSaving = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var showDatePicker = false
    @State private var selectedMonth = Calendar.current.component(.month, from: Date())
    @State private var selectedYear = Calendar.current.component(.year, from: Date())
    
    init(editingMethod: PaymentMethod? = nil, onSave: @escaping (PaymentMethod) -> Void) {
        self.editingMethod = editingMethod
        self.onSave = onSave
        if let method = editingMethod {
            _cardNumber = State(initialValue: method.cardNumber)
            _cardHolder = State(initialValue: method.cardHolder)
            _expiryDate = State(initialValue: method.expiryDate)
            let parts = method.expiryDate.components(separatedBy: "/")
            if parts.count == 2, let m = Int(parts[0]), let y = Int(parts[1]) {
                _selectedMonth = State(initialValue: m)
                _selectedYear = State(initialValue: 2000 + y)
            }
        }
    }
    
    var isFormValid: Bool {
        cardNumber.replacingOccurrences(of: " ", with: "").count >= 16 && !cardHolder.isEmpty && expiryDate.count >= 5 && (editingMethod != nil || cvv.count >= 3)
    }
    
    var cardType: String {
        let clean = cardNumber.replacingOccurrences(of: " ", with: "")
        if clean.hasPrefix("4") { return "visa" }
        else if clean.hasPrefix("5") { return "mastercard" }
        return "other"
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                Color(UIColor.secondarySystemBackground).ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 24) {
                        cardPreview
                        formFields
                        saveButton
                    }
                    .padding(.vertical)
                }
            }
            .navigationTitle(editingMethod != nil ? "Kartı Düzenle" : "Yeni Kart Ekle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("İptal") { dismiss() }.foregroundColor(.brandOrange)
                }
            }
        }
    }

    private var cardPreview: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 20)
                .fill(LinearGradient(colors: [Color.brandOrange, Color(hex: "FF8C00")], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(height: 200)
                .shadow(color: Color.brandOrange.opacity(0.3), radius: 20, x: 0, y: 10)
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    Image(systemName: "wave.3.right").font(.system(size: 20)).foregroundColor(.white.opacity(0.8)).rotationEffect(.degrees(-90))
                    Spacer()
                    if cardType == "visa" { Text("VISA").font(.system(size: 24, weight: .black, design: .rounded)).italic().foregroundColor(.white) }
                    else if cardType == "mastercard" {
                        HStack(spacing: -12) { Circle().fill(Color.red.opacity(0.8)).frame(width: 30); Circle().fill(Color.orange.opacity(0.8)).frame(width: 30) }
                    } else { Image(systemName: "creditcard.fill").font(.system(size: 32)).foregroundColor(.white) }
                }
                Text(formatCardPreview(cardNumber.isEmpty ? "0000000000000000" : cardNumber)).font(.system(size: 22, weight: .semibold, design: .monospaced)).foregroundColor(.white)
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("KART SAHİBİ").font(.system(size: 10, weight: .medium)).foregroundColor(.white.opacity(0.7))
                        Text(cardHolder.isEmpty ? "AD SOYAD" : cardHolder.uppercased()).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text("SON KULLANMA").font(.system(size: 10, weight: .medium)).foregroundColor(.white.opacity(0.7))
                        Text(expiryDate.isEmpty ? "AA/YY" : expiryDate).font(.system(size: 14, weight: .bold)).foregroundColor(.white)
                    }
                }
            }
            .padding(24)
        }
        .padding(.horizontal)
    }

    private var formFields: some View {
        VStack(spacing: 16) {
            field(label: "Kart Numarası", icon: "creditcard") {
                TextField("0000 0000 0000 0000", text: $cardNumber).keyboardType(.numberPad).onChange(of: cardNumber) { newValue in
                    let cleaned = newValue.filter { $0.isNumber }; let limited = String(cleaned.prefix(16)); cardNumber = formatCardNumber(limited)
                }
            }
            field(label: "Kart Sahibi", icon: "person") {
                TextField("Ad Soyad", text: $cardHolder).textContentType(.name).autocapitalization(.allCharacters)
            }
            HStack(spacing: 16) {
                field(label: "Son Kullanma", icon: "calendar") {
                    Button(action: { showDatePicker = true }) {
                        HStack { Text(expiryDate.isEmpty ? "AA/YY" : expiryDate).foregroundColor(expiryDate.isEmpty ? .secondary.opacity(0.5) : .primary); Spacer(); Image(systemName: "calendar").foregroundColor(.brandOrange) }
                    }
                }
                field(label: "CVV", icon: "lock") {
                    SecureField("***", text: $cvv).keyboardType(.numberPad).onChange(of: cvv) { newValue in cvv = String(newValue.filter { $0.isNumber }.prefix(4)) }
                }
            }
        }.padding(.horizontal)
    }

    private func field<V: View>(label: String, icon: String, @ViewBuilder content: @escaping () -> V) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.system(size: 14, weight: .semibold)).foregroundColor(.secondary)
            HStack { Image(systemName: icon).foregroundColor(.secondary); content() }
            .padding().background(Color(UIColor.secondarySystemGroupedBackground)).cornerRadius(12)
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.2), lineWidth: 1))
        }
    }

    private var saveButton: some View {
        Button(action: saveCard) {
            ZStack {
                Text(editingMethod != nil ? "Değişiklikleri Kaydet" : "Kartı Kaydet").font(.system(size: 17, weight: .bold)).foregroundColor(.white).opacity(isSaving ? 0 : 1)
                if isSaving { ProgressView().progressViewStyle(CircularProgressViewStyle(tint: .white)) }
            }.frame(maxWidth: .infinity).frame(height: 56).background(isFormValid ? Color.brandOrange : Color.gray).cornerRadius(16)
        }
        .disabled(!isFormValid || isSaving).padding(.horizontal).padding(.top, 8)
        .sheet(isPresented: $showDatePicker) {
            VStack {
                Text("Son Kullanma Tarihi Seç").font(.headline).padding()
                HStack {
                    Picker("Ay", selection: $selectedMonth) { ForEach(1...12, id: \.self) { Text(String(format: "%02d", $0)).tag($0) } }.pickerStyle(.wheel)
                    Picker("Yıl", selection: $selectedYear) {
                        let currentYear = Calendar.current.component(.year, from: Date())
                        ForEach(currentYear...(currentYear + 20), id: \.self) { Text("\(String($0))").tag($0) }
                    }.pickerStyle(.wheel)
                }
                Button("Seç") { expiryDate = String(format: "%02d/%02d", selectedMonth, selectedYear % 100); showDatePicker = false }
                .font(.system(size: 16, weight: .bold)).foregroundColor(.white).frame(maxWidth: .infinity).frame(height: 50).background(Color.brandOrange).cornerRadius(12).padding()
            }.presentationDetents([.height(300)])
        }
    }
    
    private func formatCardNumber(_ number: String) -> String {
        let cleaned = number.filter { $0.isNumber }; var result = ""
        for (index, char) in cleaned.enumerated() { if index > 0 && index % 4 == 0 { result += " " }; result.append(char) }
        return result
    }
    
    private func formatCardPreview(_ number: String) -> String {
        let cleaned = number.filter { $0.isNumber }; var result = ""
        for (index, char) in cleaned.enumerated() { if index > 0 && index % 4 == 0 { result += "  " }; result.append(char) }
        return result
    }
    
    private func saveCard() {
        isSaving = true
        let cleanedNumber = cardNumber.replacingOccurrences(of: " ", with: "")
        let method = PaymentMethod(
            id: editingMethod?.id ?? UUID().uuidString,
            cardNumber: cleanedNumber,
            cardHolder: cardHolder,
            expiryDate: expiryDate,
            cardType: cardType,
            isDefault: editingMethod?.isDefault ?? false
        )
        onSave(method)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { isSaving = false; dismiss() }
    }
}
