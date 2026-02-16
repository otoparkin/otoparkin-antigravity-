import SwiftUI

struct ReservationsView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    @StateObject private var viewModel = ParkingViewModel()
    @State private var reservations: [Reservation] = []
    @State private var isLoading = false
    @State private var showAddReservation = false
    @State private var showLoginRequired = false
    @State private var selectedFilter: ReservationFilter = .all
    @State private var pulseScale1: CGFloat = 1.0
    @State private var pulseScale2: CGFloat = 1.0
    @State private var pulseOpacity1: Double = 0.6
    @State private var pulseOpacity2: Double = 0.4
    
    enum ReservationFilter: String, CaseIterable {
        case all = "Tümü"
        case upcoming = "Yaklaşan"
        case active = "Aktif"
        case completed = "Tamamlandı"
    }
    
    var filteredReservations: [Reservation] {
        switch selectedFilter {
        case .all:
            return reservations.filter { $0.status != .cancelled }
        case .upcoming:
            return reservations.filter { $0.status == .upcoming }
        case .active:
            return reservations.filter { $0.status == .active }
        case .completed:
            return reservations.filter { $0.status == .completed }
        }
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color(hex: "ffffff").ignoresSafeArea()
            
            // Check if user is logged in
            if !authService.isLoggedIn {
                // Login Required View
                VStack(spacing: 24) {
                    Spacer()
                    
                    ZStack {
                        // Outer pulse ring
                        Circle()
                            .stroke(Color.brandOrange.opacity(pulseOpacity2), lineWidth: 2)
                            .frame(width: 120 * pulseScale2, height: 120 * pulseScale2)
                        
                        // Inner pulse ring
                        Circle()
                            .stroke(Color.brandOrange.opacity(pulseOpacity1), lineWidth: 1.5)
                            .frame(width: 120 * pulseScale1, height: 120 * pulseScale1)
                        
                        // Main circle
                        Circle()
                            .fill(Color.brandOrange.opacity(0.1))
                            .frame(width: 120, height: 120)
                        
                        Image(systemName: "person.crop.circle.badge.exclamationmark")
                            .font(.system(size: 50))
                            .foregroundColor(.brandOrange)
                    }
                    
                    VStack(spacing: 12) {
                        Text("Giriş Yapın")
                            .font(.system(size: 24, weight: .bold))
                        
                        Text("Rezervasyonlarınızı görmek ve yeni\nrezervasyon yapmak için giriş yapın")
                            .font(.system(size: 15))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                    }
                    
                    Button(action: { showLoginRequired = true }) {
                        HStack(spacing: 10) {
                            Image(systemName: "person.fill")
                                .font(.system(size: 16))
                            Text("Giriş Yap")
                                .font(.system(size: 16, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 16)
                        .background(Color.brandOrange)
                        .cornerRadius(28)
                        .shadow(color: Color.brandOrange.opacity(0.3), radius: 12, x: 0, y: 6)
                    }
                    .bounceButtonStyle()
                    
                    Spacer()
                }
                .padding(.horizontal, 40)
                .onAppear {
                    startPulseAnimation()
                }
            } else {
                // Logged in - show reservations
            VStack(spacing: 0) {
                // Spacer for header
                Spacer().frame(height: 70)
                
                // Filter Chips
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(ReservationFilter.allCases, id: \.self) { filter in
                            StitchFilterChip(
                                title: filter.rawValue,
                                isSelected: selectedFilter == filter,
                                action: {
                                    withAnimation(.spring(response: 0.3)) {
                                        selectedFilter = filter
                                    }
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                }
                .background(Color.white)
                
                // Content
                ZStack {
                    Color(hex: "f8f9fa").ignoresSafeArea()
                    
                    if isLoading {
                        VStack {
                            Spacer()
                            ProgressView()
                                .scaleEffect(1.2)
                            Spacer()
                        }
                    } else if filteredReservations.isEmpty {
                        // Empty State with animation
                        VStack(spacing: 20) {
                            Spacer()
                            
                            ZStack {
                                // Outer pulse ring
                                Circle()
                                    .stroke(Color.brandOrange.opacity(pulseOpacity2), lineWidth: 2)
                                    .frame(width: 100 * pulseScale2, height: 100 * pulseScale2)
                                
                                // Inner pulse ring
                                Circle()
                                    .stroke(Color.brandOrange.opacity(pulseOpacity1), lineWidth: 1.5)
                                    .frame(width: 100 * pulseScale1, height: 100 * pulseScale1)
                                
                                // Main circle
                                Circle()
                                    .fill(Color.brandOrange.opacity(0.1))
                                    .frame(width: 100, height: 100)
                                
                                Image(systemName: "calendar.badge.clock")
                                    .font(.system(size: 40))
                                    .foregroundColor(.brandOrange)
                            }
                            .onAppear {
                                startPulseAnimation()
                            }
                            
                            Text("Rezervasyon Yok")
                                .font(.system(size: 20, weight: .bold))
                            
                            Text("Henüz rezervasyon yapmadınız")
                                .font(.system(size: 14))
                                .foregroundColor(Color(hex: "666666"))
                            
                            Button(action: {
                                showAddReservation = true
                            }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 16))
                                    Text("Rezervasyon Yap")
                                        .font(.system(size: 15, weight: .bold))
                                }
                                .foregroundColor(.white)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                                .background(Color.brandOrange)
                                .cornerRadius(28)
                                .shadow(color: Color.brandOrange.opacity(0.3), radius: 12, x: 0, y: 6)
                            }
                            .bounceButtonStyle()
                            .padding(.top, 8)
                            
                            Spacer()
                        }
                    } else {
                        // Reservation List
                        ScrollView {
                            VStack(spacing: 16) {
                                ForEach(filteredReservations) { reservation in
                                    StitchReservationCard(
                                        reservation: reservation,
                                        onCancel: {
                                            cancelReservation(reservation)
                                        }
                                    )
                                }
                                
                                // Bottom spacing
                                Spacer().frame(height: 100)
                            }
                            .padding(.horizontal, 20)
                            .padding(.top, 16)
                            }
                        }
                    }
                }
            }
            
            // Fixed Header
            HStack {
                // Empty space for symmetry (no back button)
                Color.clear
                    .frame(width: 40, height: 40)
                
                Spacer()
                
                Text("Rezervasyonlarım")
                    .font(.system(size: 17, weight: .bold))
                
                Spacer()
                
                if authService.isLoggedIn {
                Button(action: { showAddReservation = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.brandOrange)
                        .frame(width: 40, height: 40)
                        .background(Color(hex: "f8f9fa"))
                        .clipShape(Circle())
                        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                    }
                } else {
                    Color.clear.frame(width: 40, height: 40)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 12)
            .background(Color.white.opacity(0.98))
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showAddReservation, onDismiss: {
            loadReservations()
        }) {
            AddReservationView(viewModel: viewModel)
                .environmentObject(authService)
        }
        .sheet(isPresented: $showLoginRequired) {
            LoginView(isLoggedIn: .constant(false))
                .environmentObject(authService)
        }
        .onAppear {
            if authService.isLoggedIn {
                loadReservations()
            }
        }
        .onChange(of: authService.isLoggedIn) { isLoggedIn in
            if isLoggedIn {
            loadReservations()
            }
        }
        .refreshable {
            if authService.isLoggedIn {
            loadReservations()
            }
        }
    }
    
    // MARK: - Pulse Animation
    private func startPulseAnimation() {
        // Reset animation state
        pulseScale1 = 1.0
        pulseScale2 = 1.0
        pulseOpacity1 = 0.6
        pulseOpacity2 = 0.4
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            // Inner ring animation
            withAnimation(
                Animation.easeInOut(duration: 1.5)
                    .repeatForever(autoreverses: true)
            ) {
                pulseScale1 = 1.25
                pulseOpacity1 = 0.0
            }
            
            // Outer ring animation (slightly delayed)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                withAnimation(
                    Animation.easeInOut(duration: 1.8)
                        .repeatForever(autoreverses: true)
                ) {
                    pulseScale2 = 1.4
                    pulseOpacity2 = 0.0
                }
            }
        }
    }
    
    func loadReservations() {
        guard let userId = authService.currentUser?.id,
              let token = authService.token else { 
            print("❌ No user or token available")
            return 
        }
        
        isLoading = true
        Task {
            let result = await fetchReservationsFromFirebase(userId: userId, token: token)
            
            await MainActor.run {
                isLoading = false
                switch result {
                case .success(let fetchedReservations):
                    reservations = fetchedReservations.sorted { $0.startDate > $1.startDate }
                    print("✅ Loaded \(fetchedReservations.count) reservations")
                case .failure(let error):
                    print("❌ Failed to load reservations: \(error)")
                    reservations = []
                }
            }
        }
    }
    
    func fetchReservationsFromFirebase(userId: String, token: String, isRetry: Bool = false) async -> Result<[Reservation], Error> {
        let url = URL(string: "https://firestore.googleapis.com/v1/projects/\(FirebaseConfig.projectId)/databases/(default)/documents/reservations?key=\(FirebaseConfig.apiKey)")!
        
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(NSError(domain: "ReservationsView", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"]))
            }
            
            if httpResponse.statusCode == 200 {
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let documents = json["documents"] as? [[String: Any]] {
                    
                    let dateFormatter = ISO8601DateFormatter()
                    var fetchedReservations: [Reservation] = []
                    
                    for doc in documents {
                        // ... existing parsing logic ...
                        if let fields = doc["fields"] as? [String: Any],
                           let userIdField = fields["userId"] as? [String: Any],
                           let docUserId = userIdField["stringValue"] as? String,
                           docUserId == userId {
                            
                            guard let parkingLotId = (fields["parkingLotId"] as? [String: Any])?["stringValue"] as? String,
                                  let parkingLotName = (fields["parkingLotName"] as? [String: Any])?["stringValue"] as? String,
                                  let parkingLotAddress = (fields["parkingLotAddress"] as? [String: Any])?["stringValue"] as? String,
                                  let startDateStr = (fields["startDate"] as? [String: Any])?["timestampValue"] as? String,
                                  let endDateStr = (fields["endDate"] as? [String: Any])?["timestampValue"] as? String,
                                  let pricePerHour = (fields["pricePerHour"] as? [String: Any])?["doubleValue"] as? Double,
                                  let statusStr = (fields["status"] as? [String: Any])?["stringValue"] as? String,
                                  let createdAtStr = (fields["createdAt"] as? [String: Any])?["timestampValue"] as? String,
                                  let startDate = dateFormatter.date(from: startDateStr),
                                  let endDate = dateFormatter.date(from: endDateStr),
                                  let createdAt = dateFormatter.date(from: createdAtStr),
                                  let status = Reservation.ReservationStatus(rawValue: statusStr) else {
                                continue
                            }
                            
                            let vehiclePlate = (fields["vehiclePlate"] as? [String: Any])?["stringValue"] as? String
                            let docId = (doc["name"] as? String ?? "").components(separatedBy: "/").last ?? UUID().uuidString
                            
                            let reservation = Reservation(
                                id: docId, userId: docUserId, parkingLotId: parkingLotId, parkingLotName: parkingLotName,
                                parkingLotAddress: parkingLotAddress, startDate: startDate, endDate: endDate,
                                pricePerHour: pricePerHour, vehiclePlate: vehiclePlate, status: status, createdAt: createdAt
                            )
                            fetchedReservations.append(reservation)
                        }
                    }
                    return .success(fetchedReservations)
                }
                return .success([])
            } else if !isRetry && (httpResponse.statusCode == 401 || httpResponse.statusCode == 403) {
                print("🔄 Token refresh required for loading reservations...")
                let refreshResult = await authService.refreshAccessToken()
                switch refreshResult {
                case .success(let newToken):
                    return await fetchReservationsFromFirebase(userId: userId, token: newToken, isRetry: true)
                case .failure:
                    return .failure(NSError(domain: "ReservationsView", code: 401, userInfo: [NSLocalizedDescriptionKey: "Oturum süresi dolmuş"]))
                }
            } else {
                let errorStr = String(data: data, encoding: .utf8) ?? "HTTP \(httpResponse.statusCode)"
                return .failure(NSError(domain: "ReservationsView", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: errorStr]))
            }
        } catch {
            return .failure(error)
        }
    }
    
    func cancelReservation(_ reservation: Reservation, isRetry: Bool = false) {
        guard let token = authService.token else {
            print("❌ No auth token for cancellation")
            return
        }
        
        Task {
            let url = URL(string: "https://firestore.googleapis.com/v1/projects/\(FirebaseConfig.projectId)/databases/(default)/documents/reservations/\(reservation.id)?key=\(FirebaseConfig.apiKey)")!
            
            var request = URLRequest(url: url)
            request.httpMethod = "PATCH"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            
            let fields: [String: Any] = [
                "status": ["stringValue": Reservation.ReservationStatus.cancelled.rawValue]
            ]
            
            let body: [String: Any] = ["fields": fields]
            request.httpBody = try? JSONSerialization.data(withJSONObject: body)
            
            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                
                if let httpResponse = response as? HTTPURLResponse {
                    print("Cancel response status: \(httpResponse.statusCode)")
                    
                    if httpResponse.statusCode == 200 {
                        print("✅ Reservation cancelled successfully")
                        await MainActor.run {
                            // Update local state
                            if let index = reservations.firstIndex(where: { $0.id == reservation.id }) {
                                reservations[index].status = .cancelled
                            }
                            loadReservations()
                        }
                    } else if !isRetry && (httpResponse.statusCode == 401 || httpResponse.statusCode == 403) {
                        print("🔄 Token refresh for cancel...")
                        let refreshResult = await authService.refreshAccessToken()
                        if case .success(let newToken) = refreshResult {
                            cancelReservation(reservation, isRetry: true)
                        }
                    } else {
                        if let errorStr = String(data: data, encoding: .utf8) {
                            print("❌ Cancel error: \(errorStr)")
                        }
                    }
                }
            } catch {
                print("❌ İptal hatası: \(error)")
            }
        }
    }
}

// MARK: - Stitch Filter Chip
struct StitchFilterChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? .white : Color(hex: "666666"))
                .padding(.horizontal, 18)
                .padding(.vertical, 10)
                .background(isSelected ? Color.brandOrange : Color(hex: "f8f9fa"))
                .cornerRadius(24)
                .overlay(
                    RoundedRectangle(cornerRadius: 24)
                        .stroke(isSelected ? Color.clear : Color.gray.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: isSelected ? Color.brandOrange.opacity(0.3) : .clear, radius: 8, x: 0, y: 4)
        }
    }
}

// MARK: - Stitch Reservation Card
struct StitchReservationCard: View {
    let reservation: Reservation
    let onCancel: () -> Void
    @State private var showCancelAlert = false
    
    var statusColor: Color {
        switch reservation.status.color {
        case "blue": return .blue
        case "green": return .green
        case "gray": return .gray
        case "red": return .red
        default: return .gray
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Parking Info Section
            HStack(spacing: 14) {
                // Image placeholder
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.gray.opacity(0.1))
                    .frame(width: 80, height: 80)
                    .overlay(
                        Image(systemName: "parkingsign.circle.fill")
                            .font(.system(size: 28))
                            .foregroundColor(.brandOrange.opacity(0.6))
                    )
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(reservation.parkingLotName)
                            .font(.system(size: 16, weight: .bold))
                            .lineLimit(1)
                        
                        Spacer()
                        
                        // Status badge
                        Text(reservation.status.rawValue)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(statusColor)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(statusColor.opacity(0.1))
                            .cornerRadius(12)
                    }
                    
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 10))
                        Text(reservation.parkingLotAddress)
                            .font(.system(size: 12))
                    }
                    .foregroundColor(Color(hex: "666666"))
                    .lineLimit(1)
                    
                    // Date & Price
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                                .font(.system(size: 10))
                            Text(reservation.formattedStartDate)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(Color(hex: "666666"))
                        
                        Text("•")
                            .foregroundColor(.gray)
                        
                        Text("₺\(Int(reservation.totalPrice))")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.brandOrange)
                    }
                }
            }
            .padding(16)
            
            // Divider
            Rectangle()
                .fill(Color.gray.opacity(0.1))
                .frame(height: 1)
                .padding(.horizontal, 16)
            
            // Time Row
            HStack(spacing: 0) {
                // Start Time
                VStack(spacing: 4) {
                    Text("Giriş")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "666666"))
                    Text(reservation.formattedStartTime)
                        .font(.system(size: 14, weight: .bold))
                }
                .frame(maxWidth: .infinity)
                
                // Arrow
                Image(systemName: "arrow.right")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                
                // End Time
                VStack(spacing: 4) {
                    Text("Çıkış")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "666666"))
                    Text(reservation.formattedEndTime)
                        .font(.system(size: 14, weight: .bold))
                }
                .frame(maxWidth: .infinity)
                
                // Duration
                VStack(spacing: 4) {
                    Text("Süre")
                        .font(.system(size: 11))
                        .foregroundColor(Color(hex: "666666"))
                    Text("\(reservation.totalHours) saat")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.brandOrange)
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 16)
            
            // Cancel Button (only for upcoming)
            if reservation.status == .upcoming {
                Button(action: { showCancelAlert = true }) {
                    HStack(spacing: 6) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 14))
                        Text("Rezervasyonu İptal Et")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.red)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.red.opacity(0.08))
                    .cornerRadius(12)
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
            }
        }
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 12, x: 0, y: 4)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.gray.opacity(0.08), lineWidth: 1)
        )
        .alert("Rezervasyonu İptal Et", isPresented: $showCancelAlert) {
            Button("Vazgeç", role: .cancel) { }
            Button("İptal Et", role: .destructive) {
                onCancel()
            }
        } message: {
            Text("Bu rezervasyonu iptal etmek istediğinize emin misiniz?")
        }
    }
}

// Extension for time formatting
extension Reservation {
    var formattedStartTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: startDate)
    }
    
    var formattedEndTime: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: endDate)
    }
}
