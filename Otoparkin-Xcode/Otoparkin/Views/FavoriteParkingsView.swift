import SwiftUI
import MapKit
import UIKit

struct FavoriteParkingsView: View {
    let allParkingLots: [ParkingLot]
    let onSelectParking: (ParkingLot) -> Void
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var locationManager: LocationManager
    @State private var searchText = ""
    @State private var selectedTab = 0 // 0: Favoriler, 1: Geçmiş
    
    var favoriteParkingLots: [ParkingLot] {
        let favoriteIds = FavoritesManager.shared.getFavorites()
        var lots = allParkingLots.filter { favoriteIds.contains($0.id) }
        
        if !searchText.isEmpty {
            lots = lots.filter {
                $0.name.localizedCaseInsensitiveContains(searchText) ||
                $0.address.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return lots
    }
    
    private func deleteFavorites(at offsets: IndexSet) {
        // Haptic feedback
        let generator = UINotificationFeedbackGenerator()
        generator.notificationOccurred(.success)
        
        // Her silinen indexte favoriyi kaldır
        for index in offsets {
            let parking = favoriteParkingLots[index]
            _ = FavoritesManager.shared.toggleFavorite(parking.id)
        }
    }
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Tab Selector
                HStack(spacing: 0) {
                    TabButton(title: "Favoriler", isSelected: selectedTab == 0) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedTab = 0
                        }
                    }
                    
                    TabButton(title: "Geçmiş", isSelected: selectedTab == 1) {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedTab = 1
                        }
                    }
                }
                .padding(4)
                .background(Color(hex: "f5f5f5"))
                .cornerRadius(25)
                .padding(.horizontal, 16)
                .padding(.top, 8)
                
                // Arama Çubuğu
                HStack(spacing: 12) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 18))
                        .foregroundColor(.gray)
                    
                    TextField("Kayıtlı otoparklarda ara...", text: $searchText)
                        .font(.system(size: 15))
                    
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.gray)
                        }
                    }
                }
                .padding(14)
                .background(Color.white)
                .cornerRadius(16)
                .shadow(color: .black.opacity(0.05), radius: 5, x: 0, y: 2)
                .padding(.horizontal, 16)
                .padding(.top, 16)
                
                if selectedTab == 0 {
                    // Favoriler Listesi
                    if favoriteParkingLots.isEmpty {
                        VStack(spacing: 20) {
                            Spacer()
                            
                            ZStack {
                                Circle()
                                    .fill(Color.brandOrange.opacity(0.1))
                                    .frame(width: 120, height: 120)
                                
                                Image(systemName: "heart.slash")
                                    .font(.system(size: 50))
                                    .foregroundColor(.brandOrange.opacity(0.5))
                            }
                            
                            Text("Favori Otopark Yok")
                                .font(.system(size: 20, weight: .bold))
                            
                            Text("Haritada beğendiğiniz otoparkları favorilere ekleyin")
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                            
                            Spacer()
                        }
                    } else {
                        List {
                            ForEach(favoriteParkingLots) { parking in
                                FavoriteParkingCard(
                                    parking: parking,
                                    userLocation: locationManager.location,
                                    onSelect: {
                                        onSelectParking(parking)
                                    },
                                    onRemoveFavorite: {
                                        // Favoriden kaldır
                                        withAnimation(.easeInOut(duration: 0.3)) {
                                            _ = FavoritesManager.shared.toggleFavorite(parking.id)
                                        }
                                    }
                                )
                                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                            }
                            .onDelete { indexSet in
                                deleteFavorites(at: indexSet)
                            }
                        }
                        .listStyle(.plain)
                        .scrollContentBackground(.hidden)
                    }
                } else {
                    // Geçmiş (Şimdilik boş)
                    VStack(spacing: 20) {
                        Spacer()
                        
                        ZStack {
                            Circle()
                                .fill(Color.gray.opacity(0.1))
                                .frame(width: 120, height: 120)
                            
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 50))
                                .foregroundColor(.gray.opacity(0.5))
                        }
                        
                        Text("Geçmiş Yok")
                            .font(.system(size: 20, weight: .bold))
                        
                        Text("Ziyaret ettiğiniz otoparklar burada görünecek")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                        
                        Spacer()
                    }
                }
            }
            .background(Color(hex: "fafafa"))
            .navigationTitle("Favoriler/Geçmiş")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.primary)
                    }
                }
            }
        }
    }
}

// MARK: - Tab Button
struct TabButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(isSelected ? .brandOrange : .gray)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(isSelected ? Color.white : Color.clear)
                .cornerRadius(20)
                .shadow(color: isSelected ? .black.opacity(0.05) : .clear, radius: 4, x: 0, y: 2)
        }
    }
}

// MARK: - Favorite Parking Card
struct FavoriteParkingCard: View {
    let parking: ParkingLot
    let userLocation: CLLocation?
    let onSelect: () -> Void
    let onRemoveFavorite: () -> Void
    @State private var showRemoveAlert = false
    
    private var distanceText: String {
        guard let userLocation = userLocation else { return "—" }
        let parkingLocation = CLLocation(latitude: parking.coordinate.latitude, longitude: parking.coordinate.longitude)
        let distance = userLocation.distance(from: parkingLocation)
        if distance < 1000 {
            return "\(Int(distance)) m"
        } else {
            return String(format: "%.1f km", distance / 1000)
        }
    }
    
    private var statusColor: Color {
        if parking.availableSpots > 20 {
            return .green
        } else if parking.availableSpots > 0 {
            return .yellow
        } else {
            return .red
        }
    }
    
    private var statusText: String {
        if parking.availableSpots > 20 {
            return "AÇIK"
        } else if parking.availableSpots > 0 {
            return "AZ YER"
        } else {
            return "DOLU"
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack(alignment: .top, spacing: 14) {
                // Resim
                ZStack(alignment: .topLeading) {
                    if let coverImage = parking.coverImage, !coverImage.isEmpty {
                        AsyncImage(url: URL(string: coverImage)) { phase in
                            switch phase {
                            case .success(let image):
                                image
                                    .resizable()
                                    .aspectRatio(contentMode: .fill)
                            default:
                                parkingPlaceholder
                            }
                        }
                    } else {
                        parkingPlaceholder
                    }
                }
                .frame(width: 80, height: 80)
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    // Status Badge
                    Text(statusText)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(statusColor)
                        .cornerRadius(8)
                        .offset(x: -8, y: -8)
                    , alignment: .topLeading
                )
                
                // Bilgiler
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text(parking.name)
                            .font(.system(size: 16, weight: .bold))
                            .lineLimit(1)
                        
                        Spacer()
                        
                        // Favori butonu
                        Button(action: {
                            showRemoveAlert = true
                        }) {
                            Image(systemName: "heart.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.red)
                        }
                    }
                    
                    Text(parking.address)
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                    
                    HStack(spacing: 10) {
                        // Mesafe
                        HStack(spacing: 4) {
                            Image(systemName: "location.fill")
                                .font(.system(size: 11))
                            Text(distanceText)
                                .font(.system(size: 12, weight: .semibold))
                        }
                        .foregroundColor(.brandOrange)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.brandOrange.opacity(0.1))
                        .cornerRadius(6)
                        
                        // Fiyat
                        HStack(spacing: 4) {
                            Image(systemName: "turkishlirasign")
                                .font(.system(size: 10))
                            Text("\(Int(parking.pricePerHour))₺/saat")
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundColor(.gray)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(6)
                    }
                }
            }
            .padding(16)
            
            // Alt butonlar
            HStack(spacing: 12) {
                // Yol Tarifi Butonu
                Button(action: {
                    openNavigation()
                }) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                            .font(.system(size: 14))
                        Text("Yol Tarifi")
                            .font(.system(size: 14, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .frame(height: 40)
                    .background(parking.availableSpots > 0 ? Color.brandOrange : Color.gray)
                    .cornerRadius(12)
                    .shadow(color: parking.availableSpots > 0 ? Color.brandOrange.opacity(0.3) : .clear, radius: 6, x: 0, y: 3)
                }
                .disabled(parking.availableSpots == 0)
                
                // Paylaş butonu
                Button(action: {
                    shareParking()
                }) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(12)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
        }
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.06), radius: 10, x: 0, y: 4)
        .onTapGesture {
            onSelect()
        }
        .alert("Favoriden Kaldır", isPresented: $showRemoveAlert) {
            Button("İptal", role: .cancel) {}
            Button("Kaldır", role: .destructive) {
                let generator = UIImpactFeedbackGenerator(style: .medium)
                generator.impactOccurred()
                onRemoveFavorite()
            }
        } message: {
            Text("\(parking.name) favorilerden kaldırılsın mı?")
        }
    }
    
    private var parkingPlaceholder: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.brandOrange.opacity(0.1))
            .overlay(
                Image(systemName: "car.fill")
                    .font(.system(size: 24))
                    .foregroundColor(.brandOrange.opacity(0.5))
            )
    }
    
    private func openNavigation() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        let latitude = parking.coordinate.latitude
        let longitude = parking.coordinate.longitude
        
        let appleMapsURL = URL(string: "http://maps.apple.com/?daddr=\(latitude),\(longitude)&dirflg=d&t=m")!
        
        UIApplication.shared.open(appleMapsURL, options: [:], completionHandler: nil)
    }
    
    private func shareParking() {
        let generator = UIImpactFeedbackGenerator(style: .light)
        generator.impactOccurred()
        
        let text = "\(parking.name)\n📍 \(parking.address)\n💰 \(Int(parking.pricePerHour))₺/saat"
        let activityVC = UIActivityViewController(activityItems: [text], applicationActivities: nil)
        
        if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let window = windowScene.windows.first,
           let rootVC = window.rootViewController {
            rootVC.present(activityVC, animated: true)
        }
    }
}
