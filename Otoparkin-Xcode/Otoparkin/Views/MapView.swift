import SwiftUI
import MapKit
import CoreLocation
import UIKit

struct MapView: View {
    @ObservedObject var viewModel: ParkingViewModel
    @Binding var hideTabBar: Bool
    @EnvironmentObject var locationManager: LocationManager
    @State private var isLocating = false
    @State private var hasInitiallyLocated = false
    @State private var showLocationDeniedAlert = false
    @State private var showFavorites = false
    @State private var favoriteCount: Int = 0
    @State private var isInitialLoadDone = false
    
    // 60 saniyede bir otomatik yenileme (performans için artırıldı)
    let refreshTimer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    
    var body: some View {
        ZStack {
            MapRepresentable(viewModel: viewModel, locationManager: locationManager)
                .ignoresSafeArea()
            
            // Sağ taraftaki butonlar - Ekranın sağ ortasında, biraz aşağıda
            VStack {
                Spacer()
                
                HStack {
                    Spacer()
                    
                    // Butonlar dikey - Favoriler üstte, Konum altta
                    VStack(spacing: 10) {
                        // Favoriler Butonu (Turuncu Kalp)
                        Button(action: {
                            let generator = UIImpactFeedbackGenerator(style: .medium)
                            generator.impactOccurred()
                            showFavorites = true
                        }) {
                            ZStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 44, height: 44)
                                    .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)
                                
                                Image(systemName: "heart.fill")
                                    .font(.system(size: 18, weight: .semibold))
                                    .foregroundColor(.brandOrange)
                                
                                // Favori sayısı badge
                                if favoriteCount > 0 {
                                    Text("\(favoriteCount)")
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundColor(.white)
                                        .frame(width: 16, height: 16)
                                        .background(Color.red)
                                        .clipShape(Circle())
                                        .offset(x: 14, y: -14)
                                }
                            }
                        }
                        
                        // Konumuma Git butonu
                        Button(action: {
                            goToUserLocation()
                        }) {
                            ZStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 44, height: 44)
                                    .shadow(color: .black.opacity(0.15), radius: 6, x: 0, y: 3)
                                
                                if isLocating {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .brandOrange))
                                        .scaleEffect(0.8)
                                } else {
                                    Image(systemName: locationButtonIcon)
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(locationButtonColor)
                                }
                            }
                        }
                        .disabled(isLocating)
                    }
                    .padding(.trailing, 12)
                }
                
                Spacer()
                    .frame(height: viewModel.selectedParkingLot == nil ? 140 : 220)
            }
            .onAppear {
                print("📍 MapView açıldı")
                
                // Otopark verilerini yükle (ilk açılışta)
                if !isInitialLoadDone {
                    loadParkingData()
                    isInitialLoadDone = true
                }
                
                // Konum iznini kontrol et ve iste
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    requestLocationPermissionIfNeeded()
                }
            }
            .onReceive(refreshTimer) { _ in
                // 10 saniyede bir otomatik yenileme
                print("🔄 Otomatik yenileme...")
                Task {
                    await viewModel.loadParkingsFromFirebase()
                }
            }
            .onChange(of: locationManager.location) { newLocation in
                // Konum güncellemelerini sadece logluyoruz, haritayı taşımıyoruz
                // Haritayı taşımak için kullanıcının konum butonuna basması gerekir
                if let location = newLocation {
                    print("📍 Konum güncellendi: \(location.coordinate.latitude), \(location.coordinate.longitude)")
                }
            }
            .onChange(of: locationManager.authorizationStatus) { newStatus in
                print("🔄 Konum izni durumu değişti: \(newStatus.rawValue)")
                
                switch newStatus {
                case .authorizedWhenInUse, .authorizedAlways:
                    print("✅ Konum izni verildi!")
                    locationManager.startUpdatingLocation()
                    // Haritayı konuma taşımıyoruz - kullanıcı butona basınca taşınacak
                    
                case .denied, .restricted:
                    print("❌ Konum izni reddedildi")
                    // Alert gösterme - kullanıcı butona basınca gösterilecek
                    
                default:
                    break
                }
            }
            .alert("Konum İzni Gerekli", isPresented: $showLocationDeniedAlert) {
                Button("Ayarlar") {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        UIApplication.shared.open(url)
                    }
                }
                Button("İptal", role: .cancel) {}
            } message: {
                Text("Konumunuzu görmek ve en yakın otoparkları bulmak için Ayarlar'dan konum iznini etkinleştirin.")
            }
            .sheet(isPresented: $showFavorites) {
                FavoriteParkingsView(
                    allParkingLots: viewModel.parkingLots,
                    onSelectParking: { parking in
                        showFavorites = false
                        // Haritayı o otoparka odakla
                        withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                            viewModel.region.center = parking.coordinate
                            viewModel.region.span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
                            viewModel.selectedParkingLot = parking
                        }
                    }
                )
                .environmentObject(locationManager)
            }
            .onAppear {
                loadFavoriteCount()
            }
            .onChange(of: showFavorites) { _ in
                loadFavoriteCount()
            }
            
            if let selectedLot = viewModel.selectedParkingLot {
                VStack {
                    Spacer()
                    ParkingLotDetailCard(
                        parkingLot: selectedLot,
                        onClose: {
                            withAnimation(.spring(response: 0.35, dampingFraction: 0.8)) {
                                viewModel.selectedParkingLot = nil
                                hideTabBar = false
                            }
                        }
                    )
                    .padding(.horizontal, 16)
                    .padding(.bottom, 25) // Bar gizlendiği için daha aşağı alındı
                    .transition(.asymmetric(
                        insertion: .modifier(
                            active: ParkingCardModifier(offset: 300, opacity: 0, scale: 0.8, blur: 10),
                            identity: ParkingCardModifier(offset: 0, opacity: 1, scale: 1, blur: 0)
                        ),
                        removal: .modifier(
                            active: ParkingCardModifier(offset: 200, opacity: 0, scale: 0.9, blur: 5),
                            identity: ParkingCardModifier(offset: 0, opacity: 1, scale: 1, blur: 0)
                        )
                    ))
                }
                .animation(.spring(response: 0.5, dampingFraction: 0.8, blendDuration: 0.3), value: viewModel.selectedParkingLot?.id)
            }
        }
        .onChange(of: viewModel.selectedParkingLot) { newValue in
            withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                hideTabBar = newValue != nil
            }
        }
    }
    
    // MARK: - Computed Properties
    
    private var locationButtonIcon: String {
        switch locationManager.authorizationStatus {
        case .denied, .restricted:
            return "location.slash.fill"
        case .notDetermined:
            return "location"
        default:
            return locationManager.location != nil ? "location.fill" : "location"
        }
    }
    
    private var locationButtonColor: Color {
        switch locationManager.authorizationStatus {
        case .denied, .restricted:
            return .red
        case .notDetermined:
            return .orange
        default:
            return locationManager.location != nil ? .blue : .orange
        }
    }
    
    // MARK: - Helper Functions
    
    private func requestLocationPermissionIfNeeded() {
        print("📍 Konum izni durumu kontrol ediliyor: \(locationManager.authorizationStatus.rawValue)")
        
        switch locationManager.authorizationStatus {
        case .notDetermined:
            print("📍 Konum izni belirlenmemiş, izin isteniyor...")
            locationManager.requestLocationPermission()
            
        case .authorizedWhenInUse, .authorizedAlways:
            print("✅ Konum izni var, konum alınıyor...")
            locationManager.startUpdatingLocation()
            // Haritayı konuma taşımıyoruz - kullanıcı butona basınca taşınacak
            
        case .denied, .restricted:
            print("❌ Konum izni reddedilmiş")
            
        @unknown default:
            print("❓ Bilinmeyen konum izni durumu")
        }
    }
    
    private func goToUserLocation() {
        print("🎯 Konumuma git butonuna basıldı")
        
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.prepare()
        generator.impactOccurred()
        
        // Konum izni kontrolü
        let status = locationManager.authorizationStatus
        print("📍 Mevcut konum izni: \(status.rawValue)")
        
        switch status {
        case .notDetermined:
            print("📍 Konum izni belirlenmemiş, izin isteniyor...")
            locationManager.requestLocationPermission()
            return
            
        case .denied, .restricted:
            print("❌ Konum izni reddedilmiş, ayarlara yönlendiriliyor...")
            showLocationDeniedAlert = true
            return
            
        case .authorizedWhenInUse, .authorizedAlways:
            // Konum varsa oraya git
            if let userLocation = locationManager.location {
                print("📍 Kullanıcı konumuna gidiliyor: \(userLocation.coordinate.latitude), \(userLocation.coordinate.longitude)")
                centerOnUserLocation(userLocation)
            } else {
                // Konum henüz yok, alınmaya çalışılıyor
                print("⏳ Konum bekleniyor...")
                isLocating = true
                locationManager.startUpdatingLocation()
                
                // 5 saniye bekle
                DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
                    self.isLocating = false
                    
                    if let location = self.locationManager.location {
                        print("✅ Konum alındı!")
                        self.centerOnUserLocation(location)
                    } else {
                        print("⚠️ Konum alınamadı")
                        // Varsayılan olarak İstanbul'a git
                        withAnimation(.easeInOut(duration: 0.8)) {
                            self.viewModel.region.center = CLLocationCoordinate2D(latitude: 41.0370, longitude: 28.9850)
                            self.viewModel.region.span = MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                        }
                    }
                }
            }
            
        @unknown default:
            print("❓ Bilinmeyen konum izni durumu")
        }
    }
    
    private func centerOnUserLocation(_ location: CLLocation) {
        print("🎯 Harita kullanıcı konumuna odaklanıyor...")
        
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(.success)
        
        withAnimation(.easeInOut(duration: 0.8)) {
            viewModel.region.center = location.coordinate
            viewModel.region.span = MKCoordinateSpan(latitudeDelta: 0.01, longitudeDelta: 0.01)
        }
        
        print("✅ Harita odaklandı: \(location.coordinate.latitude), \(location.coordinate.longitude)")
    }
    
    private func loadFavoriteCount() {
        let favorites = FavoritesManager.shared.getFavorites()
        favoriteCount = favorites.count
    }
    
    // MARK: - Otopark Verisi Yükleme
    
    private func loadParkingData() {
        print("🅿️ Otopark verileri yükleniyor...")
        Task {
            await viewModel.loadParkingsFromFirebase()
            print("✅ Otopark verileri yüklendi: \(viewModel.parkingLots.count) adet")
        }
    }
}


// MARK: - Map Components (Moved back from modular state)

struct ParkingCardModifier: ViewModifier {
    let offset: CGFloat
    let opacity: Double
    let scale: CGFloat
    let blur: CGFloat
    
    func body(content: Content) -> some View {
        content
            .offset(y: offset)
            .opacity(opacity)
            .scaleEffect(scale)
            .blur(radius: blur)
    }
}

struct ParkingLotDetailCard: View {
    let parkingLot: ParkingLot
    let onClose: () -> Void
    @State private var showingDetail = false
    @State private var isFavorite = false
    @EnvironmentObject var locationManager: LocationManager
    
    private let primaryColor = Color(hex: "E94F1C")
    
    private var occupancyPercent: Int {
        guard parkingLot.capacity > 0 else { return 0 }
        let used = parkingLot.capacity - parkingLot.availableSpots
        return Int((Double(used) / Double(parkingLot.capacity)) * 100)
    }
    
    private var occupancyColor: Color {
        let percent = occupancyPercent
        if percent > 90 { return .red }
        if percent > 70 { return .orange }
        return .green
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Main Card
            HStack(spacing: 12) {
                // Left: Photo Section
                ZStack(alignment: .topLeading) {
                    if let imageURL = parkingLot.coverImage, !imageURL.isEmpty {
                        CachedAsyncImage(url: URL(string: imageURL)) { image in
                            image.resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.gray.opacity(0.1)
                        }
                        .frame(width: 110, height: 130)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                    } else {
                        RoundedRectangle(cornerRadius: 16)
                            .fill(primaryColor.opacity(0.1))
                            .frame(width: 110, height: 130)
                            .overlay(
                                Image(systemName: "p.square.fill")
                                    .font(.system(size: 32))
                                    .foregroundColor(primaryColor)
                            )
                    }
                    
                    // Open/Closed Status Badge
                    HStack(spacing: 4) {
                        Circle()
                            .fill(Color.green) // Assuming it's open for now, can be linked to logic
                            .frame(width: 6, height: 6)
                        Text("AÇIK")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(.green)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.9))
                    .cornerRadius(8)
                    .padding(6)
                }
                
                // Right: Details Section
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(parkingLot.name)
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.primary)
                                .lineLimit(1)
                            
                            Text(parkingLot.address)
                                .font(.system(size: 11))
                                .foregroundColor(.secondary)
                                .lineLimit(1)
                        }
                        
                        Spacer()
                        
                        // Favorite Button
                        HStack(spacing: 8) {
                            Button(action: {
                                isFavorite = FavoritesManager.shared.toggleFavorite(parkingLot.id)
                                let generator = UIImpactFeedbackGenerator(style: .medium)
                                generator.impactOccurred()
                            }) {
                                Image(systemName: isFavorite ? "heart.fill" : "heart")
                                    .font(.system(size: 16))
                                    .foregroundColor(isFavorite ? .red : .gray.opacity(0.5))
                                    .frame(width: 32, height: 32)
                                    .background(Color.white)
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.05), radius: 5)
                            }
                            
                            // Close Button
                            Button(action: onClose) {
                                Image(systemName: "xmark")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.gray)
                                    .frame(width: 32, height: 32)
                                    .background(Color.white)
                                    .clipShape(Circle())
                                    .shadow(color: .black.opacity(0.05), radius: 5)
                            }
                        }
                    }
                    
                    // Features & Price
                    HStack(spacing: 8) {
                        HStack(spacing: 3) {
                            Image(systemName: "star.fill")
                                .foregroundColor(.yellow)
                            Text("4.8")
                        }
                        .font(.system(size: 11, weight: .bold))
                        
                        Text("•")
                        
                        Text("₺\(Int(parkingLot.pricePerHour))/saat")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(primaryColor)
                    }
                    .foregroundColor(.secondary)
                    
                    // Occupancy Bar
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("DOLULUK")
                                .font(.system(size: 8, weight: .bold))
                                .foregroundColor(.secondary)
                            Spacer()
                            Text("%\(occupancyPercent)")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(occupancyColor)
                        }
                        
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.gray.opacity(0.1))
                                    .frame(height: 5)
                                Capsule()
                                    .fill(occupancyColor)
                                    .frame(width: geo.size.width * CGFloat(occupancyPercent) / 100, height: 5)
                            }
                        }
                        .frame(height: 5)
                    }
                    .padding(.vertical, 2)
                    
                    // Directions Button
                    Button(action: openDirections) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                .font(.system(size: 12))
                            Text("Yol Tarifi")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 32)
                        .background(primaryColor)
                        .cornerRadius(10)
                    }
                }
            }
            .padding(12)
            .background(Color.white)
            .cornerRadius(24)
            .shadow(color: .black.opacity(0.1), radius: 15, x: 0, y: 8)
            .onTapGesture {
                showingDetail = true
            }
        }
        .padding(.horizontal, 16)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .onAppear {
            isFavorite = FavoritesManager.shared.isFavorite(parkingLot.id)
        }
        .fullScreenCover(isPresented: $showingDetail) {
            ParkingLotDetailView(parkingLot: parkingLot)
        }
    }
    
    private func openDirections() {
        let url = URL(string: "maps://?daddr=\(parkingLot.coordinate.latitude),\(parkingLot.coordinate.longitude)")!
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        }
    }
}
