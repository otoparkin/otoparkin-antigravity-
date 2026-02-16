import SwiftUI
import MapKit

struct ParkingLotDetailView: View {
    let parkingLot: ParkingLot
    @EnvironmentObject var authService: FirebaseAuthService
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel = ParkingViewModel()
    @State private var showAddReservation = false
    @State private var showLoginRequired = false
    @State private var showReviewSheet = false
    @State private var reviews: [Review] = []
    @State private var isLoadingReviews = false
    @State private var isFavorite = false
    @State private var showAllReviews = false
    
    // Modern renkler (HTML tasarımına göre)
    private let primaryColor = Color(hex: "E94F1C")
    private let bgColor = Color(hex: "FAFAFA")
    
    private var occupancyPercent: Int {
        guard parkingLot.capacity > 0 else { return 0 }
        return Int((Double(parkingLot.capacity - parkingLot.availableSpots) / Double(parkingLot.capacity)) * 100)
    }
    
    var body: some View {
        ZStack(alignment: .top) {
            bgColor.ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 24) {
                    Spacer().frame(height: 100)
                    
                    // 1. Image Carousel
                    imageCarouselSection
                    
                    // 2. Hero Info Section
                    heroInfoSection
                    
                    // 3. Status & Occupancy Grid
                    infoGridSection
                    
                    // 4. Features
                    featuresSection
                    
                    // 5. Pricing
                    pricingSection
                    
                    // 6. Map & Directions
                    mapSection
                    
                    // 7. Reviews
                    reviewsSection
                    
                    // Bottom Button
                    reserveButton
                        .padding(.top, 8)
                    
                    Spacer().frame(height: 50)
                }
            }
            .coordinateSpace(name: "scroll")
            
            headerBar
        }
        .navigationBarHidden(true)
        .onAppear {
            loadReviews()
            viewModel.selectedParkingLot = parkingLot
            isFavorite = FavoritesManager.shared.isFavorite(parkingLot.id)
        }
        .sheet(isPresented: $showReviewSheet) {
            AddReviewView(parkingLot: parkingLot, onSubmit: { loadReviews() })
        }
        .sheet(isPresented: $showAddReservation) {
            AddReservationView(viewModel: viewModel, preselectedParkingLot: parkingLot)
                .environmentObject(authService)
        }
        .sheet(isPresented: $showAllReviews) {
            AllReviewsView(parkingLot: parkingLot, reviews: reviews)
        }
    }
    
    // MARK: - Subviews
    
    private var headerBar: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 20, weight: .medium))
                    .foregroundColor(.black)
                    .frame(width: 44, height: 44)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
            }
            
            Spacer()
            
            Text("Otopark Detayı")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.black.opacity(0.8))
            
            Spacer()
            
            Button(action: { 
                isFavorite = FavoritesManager.shared.toggleFavorite(parkingLot.id)
            }) {
                Image(systemName: isFavorite ? "bookmark.fill" : "bookmark")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(isFavorite ? primaryColor : .black)
                    .frame(width: 44, height: 44)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.1), radius: 8, x: 0, y: 4)
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(
            Color.white.opacity(0.85)
                .blur(radius: 12)
                .ignoresSafeArea(edges: .top)
        )
    }
    
    private var imageCarouselSection: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                if parkingLot.images.isEmpty {
                    ForEach(["İç Mekan", "Giriş", "Dış Görünüm"], id: \.self) { label in
                        carouselImagePlaceholder(label: label)
                    }
                } else {
                    ForEach(parkingLot.images, id: \.self) { imageURL in
                        CachedAsyncImage(url: URL(string: imageURL)) { image in
                            image.resizable().aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Color.gray.opacity(0.1)
                        }
                        .frame(width: 320, height: 200)
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
    
    private func carouselImagePlaceholder(label: String) -> some View {
        ZStack(alignment: .bottomLeading) {
            RoundedRectangle(cornerRadius: 24)
                .fill(LinearGradient(colors: [Color.gray.opacity(0.2), Color.gray.opacity(0.1)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 320, height: 200)
            
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.2).blur(radius: 4))
                .cornerRadius(12)
                .padding(16)
        }
        .overlay(RoundedRectangle(cornerRadius: 24).stroke(Color.white.opacity(0.3), lineWidth: 1))
    }
    
    private var heroInfoSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                HStack(spacing: 4) {
                    Image(systemName: "garage.home")
                        .font(.system(size: 14))
                    Text(parkingLot.isIndoor ? "KAPALI OTOPARK" : "AÇIK OTOPARK")
                        .font(.system(size: 10, weight: .bold))
                }
                .foregroundColor(primaryColor)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(primaryColor.opacity(0.1))
                .cornerRadius(8)
                
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .foregroundColor(.yellow)
                    Text("4.5")
                        .font(.system(size: 14, weight: .bold))
                    Text("(128)")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            
            Text(parkingLot.name)
                .font(.system(size: 26, weight: .heavy))
                .foregroundColor(Color(hex: "111827"))
            
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "location.on")
                    .foregroundColor(.secondary)
                Text("\(parkingLot.address) • 1.2 km")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.secondary)
            }
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var infoGridSection: some View {
        HStack(spacing: 12) {
            // Open Status Card
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                        .shadow(color: .green.opacity(0.5), radius: 4)
                    Text("ŞU AN AÇIK")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.green)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("23:00")
                        .font(.system(size: 24, weight: .bold))
                    Text("Kapanış Saati")
                        .font(.system(size: 12))
                        .foregroundColor(.secondary)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .cornerRadius(24)
            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
            
            // Occupancy Card
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("DOLULUK")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(parkingLot.availableSpots) Boş")
                        .font(.system(size: 10, weight: .bold))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(6)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("%\(occupancyPercent)")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(primaryColor)
                    
                    ProgressView(value: Double(occupancyPercent), total: 100)
                        .accentColor(primaryColor)
                        .scaleEffect(x: 1, y: 1.5, anchor: .center)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .cornerRadius(24)
            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
        }
        .padding(.horizontal, 20)
    }
    
    private var featuresSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Özellikler")
                .font(.system(size: 14, weight: .bold))
                .padding(.horizontal, 20)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    featureBadge(icon: "videocam", label: "7/24 Kamera")
                    featureBadge(icon: "ev.charger", label: "Şarj İstasyonu")
                    featureBadge(icon: "accessible", label: "Engelli Yeri")
                    featureBadge(icon: "roofing", label: "Kapalı Alan")
                }
                .padding(.horizontal, 20)
            }
        }
    }
    
    private func featureBadge(icon: String, label: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(primaryColor)
                .font(.system(size: 18))
            Text(label)
                .font(.system(size: 12, weight: .semibold))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.03), radius: 5, x: 0, y: 2)
    }
    
    private var pricingSection: some View {
        VStack(spacing: 0) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "payments")
                        .foregroundColor(primaryColor)
                    Text("Fiyat Tarifesi")
                        .font(.system(size: 14, weight: .bold))
                }
                Spacer()
                Text("SAATLİK")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(primaryColor)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(primaryColor.opacity(0.1))
                    .cornerRadius(6)
            }
            .padding(16)
            .background(Color.gray.opacity(0.03))
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                priceCard(label: "0-1 Saat", price: "₺20")
                priceCard(label: "1-3 Saat", price: "₺35")
                priceCard(label: "3-6 Saat", price: "₺50")
                priceCard(label: "Gün Boyu", price: "₺120", isSpecial: true)
            }
            .padding(16)
        }
        .background(Color.white)
        .cornerRadius(24)
        .padding(.horizontal, 20)
        .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
    }
    
    private func priceCard(label: String, price: String, isSpecial: Bool = false) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(isSpecial ? primaryColor : .secondary)
            Text(price)
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(isSpecial ? primaryColor : .primary)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(isSpecial ? primaryColor.opacity(0.05) : Color.gray.opacity(0.05))
        .cornerRadius(16)
    }
    
    private var mapSection: some View {
        VStack(spacing: 12) {
            ZStack(alignment: .bottomTrailing) {
                // Mock Map Image
                CachedAsyncImage(url: URL(string: "https://lh3.googleusercontent.com/aida-public/AB6AXuA1DZlDOYaaKcUg4mhU8XFfkv3CH13xJ56GwYOKIbganWyXJm8KwCGX5hk9VfKyQWBH3hCqvwsneEwlHuBIPPe1UXo_-2oESoVtchvO_8ueJQ0CwKY3gTNLcUX4m1gnB9ffWPULU6XVcsTpO4SFqrlP_pREI79CIELyHgp2Y97hSuH5xfOUZW-JVhvIIpo1QskfaB_1cFpcs8nwoCkNgzLE3tDILr3nkxegXUVlkarH7YhH-H4FqdmuIaokYASXoN4xHaHqciqOSsE")) { image in
                    image.resizable().aspectRatio(contentMode: .fill)
                } placeholder: {
                    Color.gray.opacity(0.1)
                }
                .frame(height: 160)
                .clipShape(RoundedRectangle(cornerRadius: 24))
                
                Button(action: openInMaps) {
                    HStack(spacing: 6) {
                        Image(systemName: "directions")
                            .font(.system(size: 14))
                        Text("Yol Tarifi Al")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .cornerRadius(12)
                    .shadow(radius: 5)
                    .padding(16)
                }
                
                VStack {
                    Image(systemName: "near_me.fill")
                        .foregroundColor(primaryColor)
                        .padding(8)
                        .background(Color.white.opacity(0.9))
                        .clipShape(Circle())
                    Spacer()
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(.horizontal, 20)
    }
    
    private var reviewsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Değerlendirmeler")
                    .font(.system(size: 18, weight: .bold))
                Spacer()
                Button(action: { showAllReviews = true }) {
                    Text("Tümünü Gör")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(primaryColor)
                }
            }
            
            VStack(spacing: 20) {
                HStack(spacing: 16) {
                    VStack {
                        Text("4.5")
                            .font(.system(size: 36, weight: .heavy))
                        HStack(spacing: 2) {
                            ForEach(0..<5) { i in
                                Image(systemName: i < 4 ? "star.fill" : (i == 4 ? "star.leadinghalf.filled" : "star"))
                                    .font(.system(size: 12))
                                    .foregroundColor(.yellow)
                            }
                        }
                    }
                    
                    Rectangle()
                        .fill(Color.gray.opacity(0.2))
                        .frame(width: 1, height: 40)
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Genel memnuniyet yüksek")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.secondary)
                        Button(action: { showReviewSheet = true }) {
                            Text("Değerlendir")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 36)
                                .background(Color(hex: "111827"))
                                .cornerRadius(12)
                        }
                    }
                }
                
                VStack(spacing: 12) {
                    if reviews.isEmpty && !isLoadingReviews {
                        Text("Henüz yorum yapılmamış.")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                            .padding(.vertical, 10)
                    } else {
                        ForEach(reviews.prefix(2)) { review in
                            modernReviewRow(review: review)
                        }
                    }
                }
            }
            .padding(20)
            .background(Color.white)
            .cornerRadius(24)
            .shadow(color: .black.opacity(0.04), radius: 10, x: 0, y: 4)
        }
        .padding(.horizontal, 20)
    }
    
    private func modernReviewRow(review: Review) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 8) {
                    Text(String(review.userName.prefix(1)).uppercased())
                        .font(.system(size: 12, weight: .bold))
                        .frame(width: 32, height: 32)
                        .background(primaryColor.opacity(0.1))
                        .foregroundColor(primaryColor)
                        .clipShape(Circle())
                    
                    Text(review.userName)
                        .font(.system(size: 12, weight: .bold))
                }
                
                Spacer()
                
                Text("2 gün önce")
                    .font(.system(size: 10))
                    .foregroundColor(.secondary)
            }
            
            Text(review.comment)
                .font(.system(size: 12))
                .foregroundColor(.secondary)
                .lineLimit(2)
                .lineSpacing(2)
        }
        .padding(12)
        .background(Color.gray.opacity(0.03))
        .cornerRadius(16)
    }
    
    private var reserveButton: some View {
        Button(action: {
            if authService.isLoggedIn { showAddReservation = true }
            else { showLoginRequired = true }
        }) {
            Text("Hemen Rezervasyon Yap")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(primaryColor)
                .cornerRadius(30)
                .shadow(color: primaryColor.opacity(0.3), radius: 10, x: 0, y: 5)
        }
        .padding(.horizontal, 20)
    }
    
    private func openInMaps() {
        let placemark = MKPlacemark(coordinate: parkingLot.coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = parkingLot.name
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
    
    private func loadReviews() {
        isLoadingReviews = true
        Task {
            let fetchedReviews = await ReviewService.shared.fetchReviews(for: parkingLot.id)
            await MainActor.run {
                reviews = fetchedReviews
                isLoadingReviews = false
            }
        }
    }
}

// MARK: - Helper Components (AddReviewView, AllReviewsView as internal or separate)

struct AddReviewView: View {
    let parkingLot: ParkingLot
    var onSubmit: () -> Void
    @Environment(\.dismiss) var dismiss
    @State private var rating = 5
    @State private var comment = ""
    @State private var isSubmitting = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Puan Ver")) {
                    HStack {
                        Spacer()
                        ForEach(1...5, id: \.self) { index in
                            Image(systemName: index <= rating ? "star.fill" : "star")
                                .font(.title)
                                .foregroundColor(.brandOrange)
                                .onTapGesture { rating = index }
                        }
                        Spacer()
                    }
                }
                Section(header: Text("Yorum")) {
                    TextEditor(text: $comment).frame(height: 100)
                }
                Button(action: submitReview) {
                    if isSubmitting { ProgressView() }
                    else { Text("Gönder").frame(maxWidth: .infinity) }
                }
                .foregroundColor(.white).padding().background(Color.brandOrange).cornerRadius(10)
            }
            .navigationTitle("Yorum Yap")
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) { Button("İptal") { dismiss() } }
            }
        }
    }
    
    func submitReview() {
        isSubmitting = true
        Task {
            let user = FirebaseAuthService.shared.currentUser
            let success = await ReviewService.shared.submitReview(
                parkingId: parkingLot.id,
                parkingName: parkingLot.name,
                userId: user?.id ?? "anonymous",
                userName: user?.fullName ?? "Misafir",
                rating: rating,
                comment: comment
            )
            await MainActor.run {
                isSubmitting = false
                if success { onSubmit(); dismiss() }
            }
        }
    }
}

struct AllReviewsView: View {
    let parkingLot: ParkingLot
    let reviews: [Review]
    @Environment(\.dismiss) var dismiss
    var body: some View {
        NavigationView {
            List(reviews) { review in
                ReviewRow(review: review)
            }
            .navigationTitle("Tüm Yorumlar")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) { Button("Kapat") { dismiss() } }
            }
        }
    }
}

// StitchPriceRow, FeatureItem, ReviewRow are defined in Utils/ViewExtensions.swift
