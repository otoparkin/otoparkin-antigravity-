import SwiftUI
import MapKit

struct ContentView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    @StateObject private var viewModel = ParkingViewModel()
    @State private var selectedTab = 0
    @Binding var isLoggedIn: Bool
    @State private var showLogin = false
    @State private var showRegister = false
    @State private var showChat = false
    @State private var showNotifications = false
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var hideTabBar = false

    var body: some View {
        ZStack {
            // Ana içerik
            Group {
                if selectedTab == 0 {
                    ZStack {
                        MapView(viewModel: viewModel, hideTabBar: $hideTabBar)
                            .ignoresSafeArea()
                            .onTapGesture {
                                UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                isSearching = false
                            }
                        
                        // Top Overlay - Stitch Design
                        VStack(spacing: 0) {
                            // Orange Header
                            VStack(spacing: 0) {
                                HStack {
                                    // OtoZeka Button (simple icon)
                                    Button(action: { showChat = true }) {
                                        Image(systemName: "sparkles")
                                            .font(.system(size: 18))
                                            .foregroundColor(.white)
                                            .frame(width: 40, height: 40)
                                            .background(Color.white.opacity(0.1))
                                            .clipShape(Circle())
                                            .overlay(
                                                Circle()
                                                    .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                            )
                                    }
                                    
                                    Spacer()
                                    
                                    // Center Logo
                                    Image("OtoparkLogo")
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .frame(height: 32)
                                    
                                    Spacer()
                                    
                                    // Notification Button
                                    Button(action: { showNotifications = true }) {
                                        ZStack(alignment: .topTrailing) {
                                            Image(systemName: "bell.fill")
                                                .font(.system(size: 18))
                                                .foregroundColor(.white)
                                                .frame(width: 40, height: 40)
                                                .background(Color.white.opacity(0.1))
                                                .clipShape(Circle())
                                                .overlay(
                                                    Circle()
                                                        .stroke(Color.white.opacity(0.2), lineWidth: 1)
                                                )
                                            
                                            // Notification badge
                                            Circle()
                                                .fill(Color.white)
                                                .frame(width: 8, height: 8)
                                                .offset(x: -10, y: 10)
                                        }
                                    }
                                }
                                .padding(.horizontal, 20)
                                .padding(.top, 56)
                                .padding(.bottom, 20)
                            }
                            .background(
                                Color.brandOrange
                                    .clipShape(RoundedCorner(radius: 32, corners: [.bottomLeft, .bottomRight]))
                            )
                            .shadow(color: Color.brandOrange.opacity(0.3), radius: 15, x: 0, y: 5)
                            
                            // Floating Search Bar
                            VStack(spacing: 0) {
                                HStack(spacing: 0) {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 20, weight: .medium))
                                        .foregroundColor(.gray)
                                        .padding(.leading, 20)
                                    
                                    TextField("Konum veya otopark ara...", text: $searchText, onEditingChanged: { editing in
                                        withAnimation(.spring(response: 0.3)) {
                                            isSearching = editing
                                        }
                                    })
                                    .font(.system(size: 14, weight: .medium))
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 16)
                                    .submitLabel(.search)
                                    .onSubmit {
                                        performSearch()
                                    }
                                    
                                    // Klavye kapatma butonu
                                    if isSearching || !searchText.isEmpty {
                                        Button(action: {
                                            // Haptic feedback
                                            let generator = UIImpactFeedbackGenerator(style: .light)
                                            generator.impactOccurred()
                                            
                                            // Klavyeyi kapat
                                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                            
                                            withAnimation(.spring(response: 0.3)) {
                                                isSearching = false
                                                if searchText.isEmpty {
                                                    // Arama temizlendi
                                                }
                                            }
                                        }) {
                                            Image(systemName: searchText.isEmpty ? "keyboard.chevron.compact.down" : "xmark.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundColor(.gray)
                                                .frame(width: 36, height: 36)
                                        }
                                        .padding(.trailing, 8)
                                    }
                                    
                                    Button(action: {}) {
                                        Image(systemName: "slider.horizontal.3")
                                            .font(.system(size: 16))
                                            .foregroundColor(Color(hex: "666666"))
                                            .frame(width: 40, height: 40)
                                            .background(Color(hex: "f8f9fa"))
                                            .cornerRadius(20)
                                    }
                                    .padding(.trailing, 8)
                                }
                                .background(Color.white)
                                .cornerRadius(28)
                                .shadow(color: .black.opacity(0.08), radius: 20, x: 0, y: 10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 28)
                                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                                )
                                
                                // Arama Önerileri
                                if isSearching && !searchText.isEmpty {
                                    SearchSuggestionsView(
                                        searchText: searchText,
                                        parkingLots: viewModel.parkingLots,
                                        onSelectParking: { parking in
                                            // Klavyeyi kapat
                                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                            
                                            // Haritayı o otoparka odakla
                                            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                                viewModel.region.center = parking.coordinate
                                                viewModel.region.span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                                                viewModel.selectedParkingLot = parking
                                                searchText = ""
                                                isSearching = false
                                            }
                                        },
                                        onSelectDistrict: { district, parkings in
                                            // Klavyeyi kapat
                                            UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                                            
                                            // İlk otoparğa odaklan
                                            if let firstParking = parkings.first {
                                                withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                                                    viewModel.region.center = firstParking.coordinate
                                                    viewModel.region.span = MKCoordinateSpan(latitudeDelta: 0.03, longitudeDelta: 0.03)
                                                    searchText = ""
                                                    isSearching = false
                                                }
                                            }
                                        }
                                    )
                                    .transition(.asymmetric(
                                        insertion: .opacity.combined(with: .move(edge: .top)),
                                        removal: .opacity
                                    ))
                                }
                            }
                            .padding(.horizontal, 16)
                            .offset(y: -10)
                            
                            Spacer()
                        }
                        .ignoresSafeArea(.all, edges: .top)
                    }
                } else if selectedTab == 1 {
                    // Rezervasyonlar
                    ReservationsView()
                } else if selectedTab == 2 {
                    // QR Code
                    QRCodeView()
                        .environmentObject(authService)
                } else if selectedTab == 3 {
                    // Kampanyalar
                    CampaignsView()
                } else if selectedTab == 4 {
                    SimpleProfileView()
                }
            }
            
            // Modern Floating Tab Bar - Stitch Tasarımı
            if !hideTabBar {
                VStack {
                    Spacer()
                    
                    ZStack {
                        // Tab bar arka plan - Yuvarlak floating
                        Capsule()
                            .fill(Color(UIColor.systemBackground))
                            .frame(height: 72)
                            .shadow(color: .black.opacity(0.12), radius: 20, x: 0, y: 8)
                            .overlay(
                                Capsule()
                                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                            )
                        
                        HStack(spacing: 0) {
                            // Harita
                            ModernTabButton(
                                icon: "map.fill",
                                label: "Harita",
                                isSelected: selectedTab == 0,
                                action: { selectedTab = 0 }
                            )
                            
                            // Rezervasyon
                            ModernTabButton(
                                icon: "calendar",
                                label: "Rezerv.",
                                isSelected: selectedTab == 1,
                                action: { selectedTab = 1 }
                            )
                            
                            // QR - Ortada floating buton
                            VStack(spacing: 2) {
                                Button(action: { selectedTab = 2 }) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange)
                                            .frame(width: 64, height: 64)
                                            .shadow(color: Color.brandOrange.opacity(0.5), radius: 12, x: 0, y: 6)
                                        
                                        VStack(spacing: 2) {
                                            Image(systemName: "qrcode.viewfinder")
                                                .font(.system(size: 24, weight: .semibold))
                                                .foregroundColor(.white)
                                            Text("QR")
                                                .font(.system(size: 10, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                    }
                                }
                                .offset(y: -20)
                            }
                            .frame(maxWidth: .infinity)
                            
                            // Kampanya
                            ModernTabButton(
                                icon: "megaphone.fill",
                                label: "Kampanya",
                                isSelected: selectedTab == 3,
                                action: { selectedTab = 3 }
                            )
                            
                            // Profil
                            ModernTabButton(
                                icon: "person.fill",
                                label: "Profil",
                                isSelected: selectedTab == 4,
                                action: { selectedTab = 4 }
                            )
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
                .ignoresSafeArea(.keyboard)
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .animation(.spring(response: 0.3, dampingFraction: 0.8), value: hideTabBar)
            }
        }
        .sheet(isPresented: $showLogin) {
            LoginView(isLoggedIn: $isLoggedIn)
                .environmentObject(authService)
        }
        .sheet(isPresented: $showRegister) {
            RegisterView(isLoggedIn: $isLoggedIn)
                .environmentObject(authService)
        }
        .sheet(isPresented: $showChat) {
            ChatView(isPresented: $showChat)
        }
        .sheet(isPresented: $showNotifications) {
            NotificationsView()
                .presentationDetents([.fraction(0.92)])
                .presentationDragIndicator(.hidden)
        }
    }
    
    // MARK: - Arama Fonksiyonu
    private func performSearch() {
        guard !searchText.isEmpty else { return }
        
        // Klavyeyi kapat
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        
        // Önce otopark isimlerinde ara
        let matchingParkings = viewModel.parkingLots.filter { parking in
            parking.name.localizedCaseInsensitiveContains(searchText) ||
            parking.address.localizedCaseInsensitiveContains(searchText)
        }
        
        if let firstMatch = matchingParkings.first {
            // Eşleşen otopark bulundu
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                viewModel.region.center = firstMatch.coordinate
                viewModel.region.span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                viewModel.selectedParkingLot = firstMatch
                searchText = ""
                isSearching = false
            }
        } else {
            // Otopark bulunamadı, coğrafi arama yap
            searchLocation(query: searchText)
        }
    }
    
    private func searchLocation(query: String) {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query + ", İstanbul, Türkiye"
        request.region = viewModel.region
        
        let search = MKLocalSearch(request: request)
        search.start { response, error in
            guard let response = response, let firstItem = response.mapItems.first else {
                print("❌ Konum bulunamadı: \(query)")
                return
            }
            
            let coordinate = firstItem.placemark.coordinate
            
            // O bölgedeki otoparkları bul
            let nearbyParkings = viewModel.parkingLots.filter { parking in
                let distance = CLLocation(latitude: parking.coordinate.latitude, longitude: parking.coordinate.longitude)
                    .distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
                return distance < 2000 // 2km içindeki otoparklar
            }
            
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                viewModel.region.center = coordinate
                viewModel.region.span = MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                
                // Yakında otopark varsa ilkini seç
                if let nearestParking = nearbyParkings.first {
                    viewModel.selectedParkingLot = nearestParking
                }
                
                searchText = ""
                isSearching = false
            }
        }
    }
}


// Kampanya kartı component
// Custom Tab Button Component
struct CustomTabButton: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(isSelected ? .brandOrange : .gray)
                
                Text(label)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(isSelected ? .brandOrange : .gray)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct CampaignCardSimple: View {
    let title: String
    let description: String
    let discount: Int
    let validUntil: String
    var isActive: Bool = true

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header with discount badge
            ZStack(alignment: .topTrailing) {
                LinearGradient(
                    gradient: Gradient(colors: isActive ? 
                        [Color.brandOrange, Color.brandOrange.opacity(0.7)] : 
                        [Color.gray, Color.gray.opacity(0.7)]
                    ),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .frame(height: 120)

                // Discount Badge
                VStack(spacing: 4) {
                    Text("%\(discount)")
                        .font(.system(size: 32, weight: .bold))
                        .foregroundColor(.white)
                    Text(isActive ? "İNDİRİM" : "SONA ERDİ")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundColor(.white)
                }
                .padding(12)
                .background(Color.white.opacity(0.2))
                .clipShape(Circle())
                .padding(16)
            }
            .opacity(isActive ? 1.0 : 0.6)

            // Content
            VStack(alignment: .leading, spacing: 12) {
                Text(title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(2)

                Text(description)
                    .font(.system(size: 14))
                    .foregroundColor(.secondary)
                    .lineLimit(3)

                Divider()
                    .padding(.vertical, 4)

                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: isActive ? "clock" : "xmark.circle")
                            .font(.system(size: 12))
                            .foregroundColor(isActive ? .gray : .red)
                        Text(isActive ? "Son Geçerlilik:" : "Sona Erdi:")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                        Text(validUntil)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(isActive ? .brandOrange : .gray)
                    }

                    Spacer()

                    if isActive {
                        Button(action: {}) {
                            HStack(spacing: 6) {
                                Text("Detaylar")
                                    .font(.system(size: 14, weight: .semibold))
                                Image(systemName: "arrow.right.circle.fill")
                                    .font(.system(size: 16))
                            }
                            .foregroundColor(.brandOrange)
                        }
                    }
                }
            }
            .padding(16)
            .background(Color(UIColor.secondarySystemGroupedBackground))
        }
        .background(Color(UIColor.secondarySystemGroupedBackground))
        .cornerRadius(20)
        .shadow(color: Color.black.opacity(0.08), radius: 10, x: 0, y: 4)
    }
}

struct SimpleProfileView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    @State private var showEditProfile = false
    @State private var showLogin = false
    @State private var showRegister = false
    @State private var showSubscriptions = false
    @State private var showSettings = false
    @State private var showPaymentMethods = false
    @State private var showVehicles = false
    @State private var showTransactionHistory = false
    @State private var showHelpCenter = false
    @State private var notificationsEnabled = false
    @State private var locationEnabled = true
    
    var body: some View {
        ZStack(alignment: .top) {
            // Arka plan - tam ekran beyaz üst, gri alt
            VStack(spacing: 0) {
                Color.white.frame(height: 120)
                Color(hex: "f8f6f6")
            }
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 0) {
                    // Header - safeArea dahil
                    Text("Profilim")
                        .font(.system(size: 20, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .background(Color.white)
                    
                    // Profile Card
                    VStack(spacing: 16) {
                        // Avatar with edit button
                        ZStack(alignment: .bottomTrailing) {
                            if let user = authService.currentUser {
                                Circle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 96, height: 96)
                                    .overlay(
                                        Circle()
                                            .stroke(Color(hex: "f8f6f6"), lineWidth: 4)
                                    )
                                    .overlay(
                                        Text(String(user.firstName.prefix(1)) + String(user.lastName.prefix(1)))
                                            .font(.system(size: 32, weight: .bold))
                                            .foregroundColor(.brandOrange)
                                    )
                            } else {
                                Circle()
                                    .fill(Color.gray.opacity(0.2))
                                    .frame(width: 96, height: 96)
                                    .overlay(
                                        Circle()
                                            .stroke(Color(hex: "f8f6f6"), lineWidth: 4)
                                    )
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 40))
                                            .foregroundColor(.gray)
                                    )
                            }
                            
                            Button(action: { showEditProfile = true }) {
                                Image(systemName: "pencil")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(.white)
                                    .frame(width: 28, height: 28)
                                    .background(Color.brandOrange)
                                    .clipShape(Circle())
                                    .overlay(
                                        Circle()
                                            .stroke(Color.white, lineWidth: 4)
                                    )
                            }
                        }
                        
                        // Name and email
                        if let user = authService.currentUser {
                            VStack(spacing: 4) {
                                Text("\(user.firstName) \(user.lastName)")
                                    .font(.system(size: 20, weight: .bold))
                                Text(user.email)
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                            }
                            
                            // Edit Profile Button
                            Button(action: { showEditProfile = true }) {
                                Text("Profili Düzenle")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.brandOrange)
                                    .frame(maxWidth: 200)
                                    .padding(.vertical, 10)
                                    .background(Color.brandOrange.opacity(0.1))
                                    .cornerRadius(24)
                            }
                            .padding(.top, 8)
                        } else {
                            // Guest login buttons
                            VStack(spacing: 12) {
                                Text("Hoş Geldiniz!")
                                    .font(.system(size: 20, weight: .bold))
                                
                                Button(action: { showLogin = true }) {
                                    Text("Giriş Yap")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(maxWidth: 200)
                                        .padding(.vertical, 14)
                                        .background(Color.brandOrange)
                                        .cornerRadius(12)
                                }
                                
                                Button(action: { showRegister = true }) {
                                    Text("Kayıt Ol")
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundColor(.brandOrange)
                                        .frame(maxWidth: 200)
                                        .padding(.vertical, 14)
                                        .background(Color.brandOrange.opacity(0.1))
                                        .cornerRadius(12)
                                }
                            }
                        }
                    }
                    .padding(.vertical, 24)
                    .frame(maxWidth: .infinity)
                    .background(Color.white)
                    
                    // Spacer
                    Color(hex: "f8f6f6").frame(height: 16)
                    
                    // Quick Action Cards + HESAP Section (only for logged in users)
                    if authService.currentUser != nil {
                        VStack(spacing: 0) {
                            // Quick Action Cards
                            HStack(spacing: 12) {
                                // Aboneliklerim Card (Orange)
                                Button(action: { showSubscriptions = true }) {
                                    ZStack(alignment: .topTrailing) {
                                        VStack(alignment: .leading, spacing: 0) {
                                            ZStack {
                                                RoundedRectangle(cornerRadius: 8)
                                                    .fill(Color.white.opacity(0.2))
                                                    .frame(width: 32, height: 32)
                                                Image(systemName: "creditcard.fill")
                                                    .font(.system(size: 16))
                                                    .foregroundColor(.white)
                                            }
                                            Spacer()
                                            Text("Aboneliklerim")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(.white)
                                        }
                                        .padding(16)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .frame(height: 88)
                                        
                                        Circle()
                                            .fill(Color.white.opacity(0.1))
                                            .frame(width: 64, height: 64)
                                            .blur(radius: 20)
                                            .offset(x: 16, y: -16)
                                    }
                                    .background(Color.brandOrange)
                                    .cornerRadius(16)
                                    .shadow(color: Color.brandOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                                }
                                
                                // Uygulama Ayarları Card (White)
                                Button(action: { showSettings = true }) {
                                    VStack(alignment: .leading, spacing: 0) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 8)
                                                .fill(Color.gray.opacity(0.1))
                                                .frame(width: 32, height: 32)
                                            Image(systemName: "gearshape.fill")
                                                .font(.system(size: 16))
                                                .foregroundColor(.gray)
                                        }
                                        Spacer()
                                        Text("Uygulama Ayarları")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundColor(.primary)
                                    }
                                    .padding(16)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .frame(height: 88)
                                    .background(Color.white)
                                    .cornerRadius(16)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                                    )
                                }
                            }
                            .padding(.horizontal, 24)
                            .padding(.top, 24)
                            
                            // HESAP Section Header
                            Text("HESAP")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.gray)
                                .tracking(1)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 24)
                                .padding(.top, 24)
                                .padding(.bottom, 8)
                            
                            // Kayıtlı Araçlar
                            Button(action: { showVehicles = true }) {
                                HStack {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange.opacity(0.1))
                                            .frame(width: 40, height: 40)
                                        Image(systemName: "car.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    Text("Kayıtlı Araçlar")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.primary)
                                        .padding(.leading, 16)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.gray.opacity(0.4))
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                            }
                            
                            Divider().padding(.leading, 72)
                            
                            // Ödeme Yöntemleri
                            Button(action: { showPaymentMethods = true }) {
                                HStack {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange.opacity(0.1))
                                            .frame(width: 40, height: 40)
                                        Image(systemName: "wallet.pass.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    Text("Ödeme Yöntemleri")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.primary)
                                        .padding(.leading, 16)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.gray.opacity(0.4))
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                            }
                            
                            Divider().padding(.leading, 72)
                            
                            // Geçmiş İşlemler
                            Button(action: { showTransactionHistory = true }) {
                                HStack(spacing: 16) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.brandOrange.opacity(0.1))
                                            .frame(width: 40, height: 40)
                                        Image(systemName: "clock.fill")
                                            .font(.system(size: 16))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    Text("Geçmiş İşlemler")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.primary)
                                    
                                    Spacer()
                                    
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.gray.opacity(0.4))
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                            }
                        }
                        .background(Color.white)
                        
                        // Spacer
                        Color(hex: "f8f6f6").frame(height: 16)
                    }
                    
                    // DESTEK Section
                    VStack(alignment: .leading, spacing: 0) {
                        Text("DESTEK")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.gray)
                            .tracking(1)
                            .padding(.horizontal, 24)
                            .padding(.top, 24)
                            .padding(.bottom, 8)
                        
                        // Yardım Merkezi
                        Button(action: { showHelpCenter = true }) {
                            HStack(spacing: 16) {
                                ZStack {
                                    Circle()
                                        .fill(Color.brandOrange.opacity(0.1))
                                        .frame(width: 40, height: 40)
                                    Image(systemName: "questionmark.circle.fill")
                                        .font(.system(size: 16))
                                        .foregroundColor(.brandOrange)
                                }
                                
                                Text("Yardım Merkezi")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundColor(.primary)
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.gray.opacity(0.4))
                            }
                            .padding(.horizontal, 24)
                            .padding(.vertical, 14)
                        }
                        
                        if authService.currentUser != nil {
                            Divider().padding(.leading, 72)
                            
                            // Çıkış Yap
                            Button(action: {
                                authService.logout()
                            }) {
                                HStack(spacing: 16) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.red.opacity(0.1))
                                            .frame(width: 40, height: 40)
                                        Image(systemName: "rectangle.portrait.and.arrow.right")
                                            .font(.system(size: 16))
                                            .foregroundColor(.red)
                                    }
                                    
                                    Text("Çıkış Yap")
                                        .font(.system(size: 16, weight: .medium))
                                        .foregroundColor(.red)
                                    
                                    Spacer()
                                }
                                .padding(.horizontal, 24)
                                .padding(.vertical, 14)
                            }
                        }
                    }
                    .background(Color.white)
                    
                    // Bottom spacing
                    Color(hex: "f8f6f6").frame(height: 120)
                }
            }
        }
        .sheet(isPresented: $showEditProfile) {
            if let user = authService.currentUser {
                EditProfileView(user: user)
                    .environmentObject(authService)
            }
        }
        .sheet(isPresented: $showLogin) {
            LoginView(isLoggedIn: .constant(false))
                .environmentObject(authService)
        }
        .sheet(isPresented: $showRegister) {
            RegisterView(isLoggedIn: .constant(false))
                .environmentObject(authService)
        }
        .sheet(isPresented: $showSubscriptions) {
            SubscriptionsView()
        }
        .sheet(isPresented: $showSettings) {
            AppSettingsView()
        }
        .sheet(isPresented: $showPaymentMethods) {
            SavedCardsView()
        }
        .sheet(isPresented: $showHelpCenter) {
            HelpCenterView()
        }
        .sheet(isPresented: $showVehicles) {
            VehiclesView()
        }
        .sheet(isPresented: $showTransactionHistory) {
            TransactionHistoryView()
        }
    }
}

// MARK: - Inline Car Row
struct InlineCarRow: View {
    let plate: String
    let carInfo: String
    let isTruck: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Car Icon
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white)
                    .frame(width: 36, height: 36)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
                
                Image(systemName: isTruck ? "box.truck.fill" : "car.fill")
                    .font(.system(size: 16))
                    .foregroundColor(.gray)
            }
            
            // Car Info
            VStack(alignment: .leading, spacing: 2) {
                Text(plate)
                    .font(.system(size: 14, weight: .semibold))
                Text(carInfo)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 4) {
                Button(action: {}) {
                    Image(systemName: "pencil")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .frame(width: 32, height: 32)
                }
                
                Button(action: {}) {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .frame(width: 32, height: 32)
                }
            }
        }
        .padding(12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Inline Card Row
struct InlineCardRow: View {
    let cardType: String
    let cardName: String
    let lastDigits: String
    let isVisa: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            // Card Logo
            ZStack {
                RoundedRectangle(cornerRadius: 4)
                    .fill(Color.white)
                    .frame(width: 44, height: 32)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
                
                if isVisa {
                    Text("VISA")
                        .font(.system(size: 10, weight: .black))
                        .italic()
                        .foregroundColor(Color(hex: "1A1F71"))
                } else {
                    ZStack {
                        Circle()
                            .fill(Color(hex: "EB001B"))
                            .frame(width: 14, height: 14)
                            .offset(x: -4)
                        Circle()
                            .fill(Color(hex: "F79E1B"))
                            .frame(width: 14, height: 14)
                            .offset(x: 4)
                    }
                }
            }
            
            // Card Info
            VStack(alignment: .leading, spacing: 2) {
                Text(cardName)
                    .font(.system(size: 14, weight: .semibold))
                Text("•••• \(lastDigits)")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundColor(.gray)
            }
            
            Spacer()
            
            // Action Buttons
            HStack(spacing: 4) {
                Button(action: {}) {
                    Image(systemName: "pencil")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .frame(width: 32, height: 32)
                }
                
                Button(action: {}) {
                    Image(systemName: "trash")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .frame(width: 32, height: 32)
                }
            }
        }
        .padding(12)
        .background(Color.gray.opacity(0.05))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Modern Tab Button Component
struct ModernTabButton: View {
    let icon: String
    let label: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 24, weight: .medium))
                    .foregroundColor(isSelected ? .brandOrange : .gray)
                
                Text(label)
                    .font(.system(size: 10, weight: isSelected ? .bold : .medium))
                    .foregroundColor(isSelected ? .brandOrange : .gray)
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Favorites Placeholder View (Stitch Design)
struct FavoritesPlaceholderView: View {
    @State private var selectedTab: Int = 0
    @State private var searchText: String = ""
    
    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color(hex: "fafafa").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Spacer for header
                Spacer().frame(height: 70)
                
                // Tab Switcher
                HStack(spacing: 0) {
                    Button(action: { withAnimation { selectedTab = 0 } }) {
                        Text("Favoriler")
                            .font(.system(size: 14, weight: selectedTab == 0 ? .bold : .medium))
                            .foregroundColor(selectedTab == 0 ? .brandOrange : .gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(selectedTab == 0 ? Color.white : Color.clear)
                            .cornerRadius(25)
                            .shadow(color: selectedTab == 0 ? .black.opacity(0.05) : .clear, radius: 2, x: 0, y: 1)
                    }
                    
                    Button(action: { withAnimation { selectedTab = 1 } }) {
                        Text("Geçmiş")
                            .font(.system(size: 14, weight: selectedTab == 1 ? .bold : .medium))
                            .foregroundColor(selectedTab == 1 ? .brandOrange : .gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(selectedTab == 1 ? Color.white : Color.clear)
                            .cornerRadius(25)
                            .shadow(color: selectedTab == 1 ? .black.opacity(0.05) : .clear, radius: 2, x: 0, y: 1)
                    }
                }
                .padding(4)
                .background(Color.gray.opacity(0.08))
                .cornerRadius(28)
                .overlay(
                    RoundedRectangle(cornerRadius: 28)
                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .background(Color.white)
                
                // Search Bar
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18))
                        .foregroundColor(.gray)
                    TextField("Kayıtlı otoparklarda ara...", text: $searchText)
                        .font(.system(size: 15))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color.white)
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
                .overlay(
                    RoundedRectangle(cornerRadius: 16)
                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                )
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                
                // Content
                ScrollView {
                    VStack(spacing: 16) {
                        if selectedTab == 0 {
                            // Favorite Cards
                            LegacyFavoriteParkingCard(
                                name: "İspark Kadıköy Rıhtım",
                                location: "Rasimpaşa, Kadıköy",
                                status: .open,
                                distance: "1.2 km",
                                price: "25₺/saat",
                                isFavorite: true
                            )
                            
                            LegacyFavoriteParkingCard(
                                name: "Mall of İstanbul Otopark",
                                location: "Ziya Gökalp, Başakşehir",
                                status: .full,
                                distance: "12.5 km",
                                price: "Ücretsiz",
                                isFavorite: true
                            )
                            
                            LegacyFavoriteParkingCard(
                                name: "Zorlu Center P1",
                                location: "Levazım, Beşiktaş",
                                status: .limited,
                                distance: "5.8 km",
                                price: "60₺/saat",
                                isFavorite: false
                            )
                        } else {
                            // History Cards
                            HistoryParkingCard(
                                name: "İspark Taksim",
                                location: "Taksim, Beyoğlu",
                                date: "10 Aralık 2025",
                                duration: "3 saat",
                                totalPrice: "75₺"
                            )
                            
                            HistoryParkingCard(
                                name: "Cevahir AVM Otopark",
                                location: "Şişli, İstanbul",
                                date: "8 Aralık 2025",
                                duration: "2 saat",
                                totalPrice: "Ücretsiz"
                            )
                        }
                        
                        // Bottom spacing
                        Spacer().frame(height: 120)
                    }
                    .padding(.horizontal, 16)
                }
            }
            
            // Fixed Header
            HStack {
                Button(action: {}) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                        .background(Color(hex: "f8f9fa"))
                        .clipShape(Circle())
                }
                
                Spacer()
                
                Text("Favoriler/Geçmiş")
                    .font(.system(size: 17, weight: .bold))
                
                Spacer()
                
                Button(action: {}) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                        .background(Color(hex: "f8f9fa"))
                        .clipShape(Circle())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 50)
            .padding(.bottom, 12)
            .background(Color.white.opacity(0.98))
        }
        .navigationBarHidden(true)
    }
}

// MARK: - Legacy Favorite Parking Card Component (for FavoritesHistoryView)
enum ParkingStatus {
    case open, full, limited
    
    var text: String {
        switch self {
        case .open: return "AÇIK"
        case .full: return "DOLU"
        case .limited: return "AZ YER"
        }
    }
    
    var color: Color {
        switch self {
        case .open: return .green
        case .full: return Color.brandOrange
        case .limited: return .yellow
        }
    }
}

struct LegacyFavoriteParkingCard: View {
    let name: String
    let location: String
    let status: ParkingStatus
    let distance: String
    let price: String
    @State var isFavorite: Bool
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                // Image with status badge
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.brandOrange.opacity(0.15))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Image(systemName: "parkingsign.circle.fill")
                                .font(.system(size: 28))
                                .foregroundColor(.brandOrange.opacity(0.6))
                        )
                    
                    // Status badge
                    Text(status.text)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(status.color)
                        .cornerRadius(8)
                        .offset(x: -8, y: -8)
                }
                
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(name)
                            .font(.system(size: 15, weight: .bold))
                            .lineLimit(1)
                        
                        Spacer()
                        
                        Button(action: { isFavorite.toggle() }) {
                            Image(systemName: isFavorite ? "heart.fill" : "heart")
                                .font(.system(size: 16))
                                .foregroundColor(isFavorite ? .brandOrange : .gray.opacity(0.4))
                        }
                    }
                    
                    Text(location)
                        .font(.system(size: 12))
                        .foregroundColor(Color(hex: "666666"))
                        .lineLimit(1)
                    
                    HStack(spacing: 8) {
                        // Distance badge
                        HStack(spacing: 4) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 11))
                            Text(distance)
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundColor(.brandOrange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.brandOrange.opacity(0.1))
                        .cornerRadius(6)
                        
                        // Price badge
                        HStack(spacing: 4) {
                            Image(systemName: "creditcard.fill")
                                .font(.system(size: 10))
                            Text(price)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(price == "Ücretsiz" ? .green : Color(hex: "666666"))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(price == "Ücretsiz" ? Color.green.opacity(0.1) : Color.gray.opacity(0.08))
                        .cornerRadius(6)
                        .overlay(
                            RoundedRectangle(cornerRadius: 6)
                                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                        )
                    }
                }
            }
            
            // Action buttons
            HStack(spacing: 12) {
                Button(action: {}) {
                    HStack(spacing: 6) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 14))
                        Text("Yol Tarifi")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(status == .full ? Color.gray : Color.brandOrange)
                    .cornerRadius(12)
                    .shadow(color: status == .full ? .clear : Color.brandOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                }
                .disabled(status == .full)
                
                Button(action: {}) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16))
                        .foregroundColor(.primary)
                        .frame(width: 44, height: 44)
                        .background(Color.gray.opacity(0.08))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                        )
                }
            }
            .padding(.top, 14)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.gray.opacity(0.08), lineWidth: 1)
        )
    }
}

// MARK: - History Parking Card Component
struct HistoryParkingCard: View {
    let name: String
    let location: String
    let date: String
    let duration: String
    let totalPrice: String
    
    var body: some View {
        HStack(spacing: 14) {
            // Image
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.gray.opacity(0.1))
                .frame(width: 70, height: 70)
                .overlay(
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 24))
                        .foregroundColor(.gray.opacity(0.5))
                )
            
            VStack(alignment: .leading, spacing: 6) {
                Text(name)
                    .font(.system(size: 15, weight: .bold))
                    .lineLimit(1)
                
                Text(location)
                    .font(.system(size: 12))
                    .foregroundColor(Color(hex: "666666"))
                
                HStack(spacing: 12) {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 10))
                        Text(date)
                            .font(.system(size: 11))
                    }
                    .foregroundColor(Color(hex: "666666"))
                    
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 10))
                        Text(duration)
                            .font(.system(size: 11))
                    }
                    .foregroundColor(Color(hex: "666666"))
                }
            }
            
            Spacer()
            
            Text(totalPrice)
                .font(.system(size: 15, weight: .bold))
                .foregroundColor(totalPrice == "Ücretsiz" ? .green : .brandOrange)
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.gray.opacity(0.08), lineWidth: 1)
        )
    }
}

// MARK: - Filter Chip Button (Stitch Design)
struct FilterChipButton: View {
    let title: String
    let isSelected: Bool
    
    var body: some View {
        Button(action: {}) {
            Text(title)
                .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? .white : .gray)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isSelected ? Color.brandOrange : Color.white)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isSelected ? Color.clear : Color.gray.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: isSelected ? Color.brandOrange.opacity(0.3) : .black.opacity(0.03), radius: 5, x: 0, y: 2)
        }
    }
}

// MARK: - Parking Card View (Stitch Design)
struct ParkingCardView: View {
    let parkingLot: ParkingLot
    
    var body: some View {
        HStack(spacing: 12) {
            // Left content
            VStack(alignment: .leading, spacing: 8) {
                // Status badges
                HStack(spacing: 6) {
                    Text(parkingLot.availableSpots > 0 ? "Açık" : "Dolu")
                        .font(.system(size: 10, weight: .bold))
                        .textCase(.uppercase)
                        .foregroundColor(parkingLot.availableSpots > 0 ? Color(red: 0.13, green: 0.55, blue: 0.13) : .red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            (parkingLot.availableSpots > 0 ? Color.green : Color.red).opacity(0.1)
                        )
                        .cornerRadius(10)
                    
                    Text("•")
                        .foregroundColor(.gray.opacity(0.5))
                        .font(.system(size: 10))
                    
                    Text("300m uzakta")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.gray)
                }
                
                // Parking name
                Text(parkingLot.name)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                // Price
                HStack(spacing: 4) {
                    Text("₺\(Int(parkingLot.pricePerHour))")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(.brandOrange)
                    Text("/ saat")
                        .font(.system(size: 13))
                        .foregroundColor(.gray)
                }
                
                // Action buttons
                HStack(spacing: 8) {
                    Button(action: {}) {
                        Text("Yol Tarifi")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Color.brandOrange)
                            .cornerRadius(20)
                            .shadow(color: Color.brandOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    
                    Button(action: {}) {
                        Image(systemName: "bookmark")
                            .font(.system(size: 16))
                            .foregroundColor(.gray)
                            .frame(width: 40, height: 40)
                            .background(Color.gray.opacity(0.08))
                            .cornerRadius(20)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            
            // Right side - Image
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.brandOrange.opacity(0.2))
                    .frame(width: 100, height: 120)
                    .overlay(
                        Image(systemName: "parkingsign.circle.fill")
                            .font(.system(size: 40))
                            .foregroundColor(.brandOrange.opacity(0.5))
                    )
                
                // 360 view badge
                Image(systemName: "rotate.3d")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                    .padding(6)
                    .background(Color.white.opacity(0.9))
                    .cornerRadius(6)
                    .padding(6)
            }
        }
        .padding(12)
        .background(Color.white)
        .cornerRadius(24)
        .shadow(color: .black.opacity(0.08), radius: 20, x: 0, y: 8)
    }
}

// MARK: - Search Suggestions View
struct SearchSuggestionsView: View {
    let searchText: String
    let parkingLots: [ParkingLot]
    let onSelectParking: (ParkingLot) -> Void
    let onSelectDistrict: (String, [ParkingLot]) -> Void
    
    // Eşleşen otoparklar
    var matchingParkings: [ParkingLot] {
        guard !searchText.isEmpty else { return [] }
        return parkingLots.filter { parking in
            parking.name.localizedCaseInsensitiveContains(searchText) ||
            parking.address.localizedCaseInsensitiveContains(searchText)
        }.prefix(5).map { $0 }
    }
    
    // İlçe bazlı gruplar
    var districtGroups: [(district: String, parkings: [ParkingLot])] {
        guard !searchText.isEmpty else { return [] }
        
        // Adres içinde ilçe ara
        var groups: [String: [ParkingLot]] = [:]
        
        for parking in parkingLots {
            // Adresten ilçe çıkarmaya çalış
            let address = parking.address.lowercased()
            let search = searchText.lowercased()
            
            if address.contains(search) {
                // İlçe adını çıkar (basit yaklaşım)
                let components = parking.address.components(separatedBy: ",")
                if let district = components.first(where: { $0.lowercased().contains(search) }) {
                    let cleanDistrict = district.trimmingCharacters(in: .whitespaces)
                    if groups[cleanDistrict] == nil {
                        groups[cleanDistrict] = []
                    }
                    groups[cleanDistrict]?.append(parking)
                }
            }
        }
        
        return groups.map { (district: $0.key, parkings: $0.value) }
            .sorted { $0.parkings.count > $1.parkings.count }
            .prefix(3)
            .map { $0 }
    }
    
    // Popüler ilçeler (varsayılan öneriler)
    var popularDistricts: [String] {
        ["Kadıköy", "Beşiktaş", "Şişli", "Bakırköy", "Üsküdar", "Fatih"]
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Öneriler listesi
            ScrollView {
                VStack(spacing: 4) {
                    // Eşleşen Otoparklar
                    if !matchingParkings.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("OTOPARKLAR")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.gray)
                                .tracking(1)
                                .padding(.horizontal, 16)
                                .padding(.top, 12)
                            
                            ForEach(matchingParkings) { parking in
                                Button(action: { onSelectParking(parking) }) {
                                    HStack(spacing: 12) {
                                        // Otopark ikonu
                                        ZStack {
                                            Circle()
                                                .fill(Color.brandOrange.opacity(0.1))
                                                .frame(width: 40, height: 40)
                                            
                                            Image(systemName: "car.fill")
                                                .font(.system(size: 16))
                                                .foregroundColor(.brandOrange)
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(parking.name)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(.primary)
                                                .lineLimit(1)
                                            
                                            Text(parking.address)
                                                .font(.system(size: 12))
                                                .foregroundColor(.gray)
                                                .lineLimit(1)
                                        }
                                        
                                        Spacer()
                                        
                                        // Boş yer göstergesi
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("\(parking.availableSpots)")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundColor(parking.availableSpots > 5 ? .green : .orange)
                                            
                                            Text("boş")
                                                .font(.system(size: 10))
                                                .foregroundColor(.gray)
                                        }
                                        
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 12))
                                            .foregroundColor(.gray)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(Color.white)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                        
                        Divider()
                            .padding(.vertical, 8)
                    }
                    
                    // İlçe Önerileri
                    if !districtGroups.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("BÖLGELER")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.gray)
                                .tracking(1)
                                .padding(.horizontal, 16)
                            
                            ForEach(districtGroups, id: \.district) { group in
                                Button(action: { onSelectDistrict(group.district, group.parkings) }) {
                                    HStack(spacing: 12) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.blue.opacity(0.1))
                                                .frame(width: 40, height: 40)
                                            
                                            Image(systemName: "mappin.circle.fill")
                                                .font(.system(size: 18))
                                                .foregroundColor(.blue)
                                        }
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(group.district)
                                                .font(.system(size: 14, weight: .semibold))
                                                .foregroundColor(.primary)
                                            
                                            Text("\(group.parkings.count) otopark")
                                                .font(.system(size: 12))
                                                .foregroundColor(.gray)
                                        }
                                        
                                        Spacer()
                                        
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 12))
                                            .foregroundColor(.gray)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 10)
                                    .background(Color.white)
                                }
                                .buttonStyle(PlainButtonStyle())
                            }
                        }
                    }
                    
                    // Sonuç bulunamadı
                    if matchingParkings.isEmpty && districtGroups.isEmpty && searchText.count > 2 {
                        VStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 32))
                                .foregroundColor(.gray.opacity(0.5))
                            
                            Text("'\(searchText)' için sonuç bulunamadı")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                            
                            Text("Farklı bir arama terimi deneyin")
                                .font(.system(size: 12))
                                .foregroundColor(.gray.opacity(0.7))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 24)
                    }
                }
            }
            .frame(maxHeight: 300)
        }
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.1), radius: 15, x: 0, y: 5)
        .padding(.top, 8)
    }
}
