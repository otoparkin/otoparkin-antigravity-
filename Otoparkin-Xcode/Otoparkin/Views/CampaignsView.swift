import SwiftUI

struct CampaignsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var campaigns: [Campaign] = []
    @State private var isLoading = true
    @State private var selectedCategory: CampaignCategory = .all
    @State private var selectedCampaign: Campaign?
    
    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color(hex: "f8f6f6").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                // Filter Chips
                filterChipsView
                
                if isLoading {
                    Spacer()
                    VStack(spacing: 16) {
                        ProgressView().scaleEffect(1.2)
                        Text("Kampanyalar yükleniyor...").font(.system(size: 14)).foregroundColor(.gray)
                    }
                    Spacer()
                } else if campaigns.isEmpty {
                    Spacer()
                    EmptyCampaignsView()
                    Spacer()
                } else {
                    // Main Content
                    ScrollView(showsIndicators: false) {
                        VStack(spacing: 20) {
                            ForEach(filteredCampaigns) { campaign in
                                CampaignListCard(campaign: campaign)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        let generator = UIImpactFeedbackGenerator(style: .medium)
                                        generator.impactOccurred()
                                        selectedCampaign = campaign
                                    }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 4)
                        .padding(.bottom, 100)
                    }
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(item: $selectedCampaign) { campaign in
            CampaignDetailView(campaign: campaign)
        }
        .task {
            await loadCampaigns()
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: { dismiss() }) {
                Image(systemName: "arrow.left")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.black)
                    .frame(width: 44, height: 44)
                    .background(Color.white)
                    .clipShape(Circle())
                    .shadow(color: .black.opacity(0.05), radius: 5)
            }
            
            Spacer()
            
            Text("Tüm Kampanyalar")
                .font(.system(size: 20, weight: .bold))
            
            Spacer()
            
            Button(action: { /* Sort action */ }) {
                Image(systemName: "line.3.horizontal.decrease.circle")
                    .font(.system(size: 24))
                    .foregroundColor(.black)
                    .frame(width: 44, height: 44)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(Color(hex: "f8f6f6").opacity(0.95))
    }
    
    private var filterChipsView: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(CampaignCategory.allCases, id: \.self) { category in
                    FilterChip(
                        title: category.rawValue,
                        icon: category.icon,
                        isSelected: selectedCategory == category
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            selectedCategory = category
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
    }
    
    private var filteredCampaigns: [Campaign] {
        if selectedCategory == .all {
            return campaigns
        }
        return campaigns.filter { $0.category == selectedCategory }
    }
    
    private func loadCampaigns() async {
        isLoading = true
        let result = await FirebaseCampaignService.shared.fetchCampaigns()
        switch result {
        case .success(let fetched):
            campaigns = fetched.filter { $0.isActive }
        case .failure:
            campaigns = Campaign.sampleCampaigns
        }
        isLoading = false
    }
}

struct FilterChip: View {
    let title: String
    let icon: String?
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 16))
                }
                Text(title)
                    .font(.system(size: 14, weight: isSelected ? .bold : .medium))
            }
            .foregroundColor(isSelected ? .white : .black)
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .background(isSelected ? Color.brandOrange : Color.white)
            .cornerRadius(24)
            .shadow(color: isSelected ? Color.brandOrange.opacity(0.25) : .black.opacity(0.05), radius: 10, y: 5)
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(Color.gray.opacity(0.1), lineWidth: isSelected ? 0 : 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct CampaignListCard: View {
    let campaign: Campaign
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top Image Section
            ZStack(alignment: .bottomLeading) {
                if let url = campaign.imageURL, !url.isEmpty {
                    CachedAsyncImage(url: URL(string: url)) { image in
                        image.resizable().aspectRatio(contentMode: .fill)
                    } placeholder: {
                        Color.gray.opacity(0.1)
                    }
                    .frame(height: 192)
                    .clipped()
                } else {
                    Color.brandOrange.opacity(0.8).frame(height: 192)
                }
                
                // Gradient
                LinearGradient(colors: [.black.opacity(0.6), .clear], startPoint: .bottom, endPoint: .center)
                    .frame(height: 192)
                
                // Badge
                if campaign.isFeatured {
                    Text("Süper Fırsat")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.brandOrange.opacity(0.9))
                        .cornerRadius(8)
                        .padding(16)
                }
            }
            
            // Bottom Info Section
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(campaign.title)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.black)
                    
                    Text(campaign.description)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.gray)
                        .lineLimit(2)
                }
                
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "timer")
                            .font(.system(size: 14))
                        Text(campaign.remainingText)
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(.brandOrange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.brandOrange.opacity(0.1))
                    .cornerRadius(8)
                    
                    Spacer()
                    
                    Text("Kampanyayı Kullan")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(Color.brandOrange)
                        .cornerRadius(20)
                        .shadow(color: Color.brandOrange.opacity(0.3), radius: 5)
                }
            }
            .padding(20)
        }
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 5)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Empty State View
struct EmptyCampaignsView: View {
    var body: some View {
        VStack(spacing: 20) {
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 100, height: 100)
                Image(systemName: "tag.slash.fill")
                    .font(.system(size: 40))
                    .foregroundColor(.brandOrange)
            }
            
            Text("Aktif Kampanya Yok")
                .font(.system(size: 18, weight: .bold))
            
            Text("Şu an aktif kampanya bulunmuyor.\nYeni kampanyalar için takipte kalın!")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 40)
    }
}

// MARK: - Category Filter View
struct CategoryFilterView: View {
    @Binding var selectedCategory: CampaignCategory
    
    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(CampaignCategory.allCases, id: \.self) { category in
                    CategoryChip(
                        title: category.rawValue,
                        isSelected: selectedCategory == category
                    ) {
                        withAnimation(.spring(response: 0.3)) {
                            selectedCategory = category
                        }
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .background(Color(hex: "f8f6f6").opacity(0.95))
    }
}

// MARK: - Category Chip
struct CategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: isSelected ? .bold : .medium))
                .foregroundColor(isSelected ? .white : Color(hex: "886c63"))
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isSelected ? Color.brandOrange : Color.white)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(isSelected ? Color.clear : Color.gray.opacity(0.15), lineWidth: 1)
                )
                .shadow(color: isSelected ? Color.brandOrange.opacity(0.3) : .black.opacity(0.03), radius: 6, x: 0, y: 3)
        }
        .buttonStyle(PlainButtonStyle())
    }
}

// MARK: - Featured Campaign Card (Hero)
struct FeaturedCampaignCard: View {
    let campaign: Campaign
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomLeading) {
                // Background Image
                if let imageURL = campaign.imageURL, !imageURL.isEmpty {
                    CachedAsyncImage(url: URL(string: imageURL)) { image in
                        image
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } placeholder: {
                        ZStack {
                            defaultBackground
                            ProgressView().tint(.white)
                        }
                    }
                    .frame(height: 200)
                    .clipped()
                } else {
                    defaultBackground
                }
                
                // Gradient Overlay
                LinearGradient(
                    colors: [Color.clear, Color.black.opacity(0.3), Color.black.opacity(0.8)],
                    startPoint: .top,
                    endPoint: .bottom
                )
                
                // Content
                VStack(alignment: .leading, spacing: 8) {
                    // Featured Badge
                    HStack(spacing: 6) {
                        Image(systemName: "star.fill")
                            .font(.system(size: 10))
                        Text("Öne Çıkan")
                            .font(.system(size: 11, weight: .bold))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.brandOrange.opacity(0.9))
                    .cornerRadius(8)
                    
                    // Title
                    Text(campaign.title)
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                    
                    // Description
                    Text(campaign.description)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.white.opacity(0.9))
                        .lineLimit(2)
                    
                    // CTA Button
                    HStack(spacing: 6) {
                        Text("Hemen Kullan")
                            .font(.system(size: 14, weight: .bold))
                        Image(systemName: "arrow.right")
                            .font(.system(size: 12, weight: .bold))
                    }
                    .foregroundColor(.brandOrange)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Color.white)
                    .cornerRadius(20)
                    .padding(.top, 4)
                }
                .padding(20)
            }
            .frame(height: 200)
            .cornerRadius(20)
            .shadow(color: .black.opacity(0.15), radius: 15, x: 0, y: 8)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private var defaultBackground: some View {
        LinearGradient(
            colors: [Color.brandOrange, Color.brandOrange.opacity(0.7)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .frame(height: 200)
        .overlay(
            Image(systemName: "tag.fill")
                .font(.system(size: 60))
                .foregroundColor(.white.opacity(0.15))
        )
    }
}

// MARK: - Campaign Card
struct CampaignCard: View {
    let campaign: Campaign
    let onTap: () -> Void
    
    private var urgencyBadge: (text: String, color: Color)? {
        let days = campaign.daysRemaining
        if days == 0 {
            return ("Son Gün!", .red)
        } else if days <= 3 {
            return ("Son \(days) Gün", .orange)
        } else if days <= 7 {
            return ("\(days) gün kaldı", .blue)
        }
        return nil
    }
    
    private var categoryBadge: (text: String, color: Color) {
        switch campaign.category {
        case .all:
            return ("Genel", .gray)
        case .avm:
            return ("AVM", .orange)
        case .airport:
            return ("Havalimanı", .blue)
        case .street:
            return ("Cadde", .purple)
        case .valet:
            return ("Vale", .green)
        }
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Top Section
            HStack(alignment: .top, spacing: 14) {
                // Left Content
                VStack(alignment: .leading, spacing: 8) {
                    // Badge
                    HStack(spacing: 6) {
                        if let urgency = urgencyBadge {
                            Text(urgency.text)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(urgency.color)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(urgency.color.opacity(0.1))
                                .cornerRadius(6)
                        } else {
                            Text(categoryBadge.text)
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(categoryBadge.color)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(categoryBadge.color.opacity(0.1))
                                .cornerRadius(6)
                        }
                    }
                    
                    // Title
                    Text(campaign.title)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(.primary)
                        .lineLimit(2)
                    
                    // Description
                    Text(campaign.description)
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "886c63"))
                        .lineLimit(3)
                }
                
                // Right - Image
                ZStack {
                    if let imageURL = campaign.imageURL, !imageURL.isEmpty {
                        CachedAsyncImage(url: URL(string: imageURL)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            placeholderImage
                                .overlay(ProgressView().scaleEffect(0.6))
                        }
                    } else {
                        placeholderImage
                    }
                }
                .frame(width: 80, height: 80)
                .cornerRadius(12)
                .clipped()
            }
            
            // Divider
            Rectangle()
                .fill(Color.gray.opacity(0.1))
                .frame(height: 1)
                .padding(.vertical, 14)
            
            // Bottom Section
            HStack {
                // Validity
                HStack(spacing: 6) {
                    Image(systemName: "clock")
                        .font(.system(size: 14))
                        .foregroundColor(Color(hex: "886c63"))
                    Text(campaign.remainingText)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(Color(hex: "886c63"))
                }
                
                Spacer()
                
                // Action Button
                Button(action: onTap) {
                    HStack(spacing: 6) {
                        Image(systemName: "ticket.fill")
                            .font(.system(size: 14))
                        Text("Kullan")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundColor(.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color(hex: "f8f6f6"))
                    .cornerRadius(20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20)
                            .stroke(Color.gray.opacity(0.15), lineWidth: 1)
                    )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(20)
        .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: 4)
    }
    
    private var placeholderImage: some View {
        ZStack {
            Color.gray.opacity(0.1)
            Image(systemName: "photo")
                .font(.system(size: 24))
                .foregroundColor(.gray.opacity(0.4))
        }
    }
}

// MARK: - Campaign Detail View
struct CampaignDetailView: View {
    let campaign: Campaign
    @Environment(\.dismiss) var dismiss
    
    private let primaryColor = Color(hex: "e94f1c")
    
    var body: some View {
        ZStack(alignment: .top) {
            Color.white.ignoresSafeArea()
            
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Header Image Section
                    ZStack(alignment: .topLeading) {
                        if let imageURL = campaign.imageURL, !imageURL.isEmpty {
                            CachedAsyncImage(url: URL(string: imageURL)) { image in
                                image.resizable()
                                    .aspectRatio(contentMode: .fill)
                            } placeholder: {
                                ZStack {
                                    Color.brandOrange.opacity(0.8)
                                    ProgressView().tint(.white)
                                }
                            }
                            .frame(width: UIScreen.main.bounds.width, height: 320)
                            .clipped()
                        } else {
                            Color.brandOrange
                                .frame(width: UIScreen.main.bounds.width, height: 320)
                        }
                        
                        // Gradient Overlay (Improved to not mask image)
                        LinearGradient(
                            colors: [
                                Color.black.opacity(0.4),
                                Color.clear,
                                Color.white.opacity(0.1)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .frame(height: 320)
                        
                        // Back Button
                        Button(action: { dismiss() }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.black)
                                .padding(12)
                                .background(Color.white.opacity(0.9))
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.1), radius: 10)
                        }
                        .padding(.top, 48)
                        .padding(.leading, 24)
                    }
                    
                    VStack(alignment: .leading, spacing: 0) {
                        // Badges
                        HStack(spacing: 8) {
                            Text("FIRSAT")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(primaryColor)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(primaryColor.opacity(0.1))
                                .clipShape(Capsule())
                            
                            Text(campaign.discountText + " İNDİRİM")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundColor(Color(hex: "8b4513"))
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.orange.opacity(0.1))
                                .clipShape(Capsule())
                        }
                        .padding(.top, 4)
                        
                        // Headline
                        Text(campaign.title)
                            .font(.system(size: 30, weight: .heavy))
                            .lineSpacing(0)
                            .padding(.top, 16)
                        
                        // Validity
                        HStack(spacing: 6) {
                            Image(systemName: "calendar")
                                .font(.system(size: 18))
                                .foregroundColor(primaryColor)
                            Text("Geçerlilik: \(campaign.validUntilFormatted)")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(Color(hex: "886c63"))
                        }
                        .padding(.top, 12)
                        
                        // Body Text
                        Text(campaign.description)
                            .font(.system(size: 16))
                            .foregroundColor(Color(hex: "4a4a4a"))
                            .lineSpacing(6)
                            .padding(.top, 24)
                        
                        // Conditions Block
                        if let terms = campaign.terms, !terms.isEmpty {
                            VStack(alignment: .leading, spacing: 16) {
                                HStack(spacing: 10) {
                                    Image(systemName: "info.circle.fill")
                                        .foregroundColor(primaryColor)
                                        .font(.system(size: 20))
                                    Text("Kullanım Koşulları")
                                        .font(.system(size: 18, weight: .bold))
                                }
                                
                                VStack(alignment: .leading, spacing: 12) {
                                    ForEach(terms.components(separatedBy: "\n").filter({ !$0.isEmpty }), id: \.self) { condition in
                                        ConditionRow(text: condition)
                                    }
                                }
                            }
                            .padding(20)
                            .background(Color(hex: "f8f6f6"))
                            .cornerRadius(20)
                            .padding(.top, 32)
                        }
                        
                        // Action Button
                        Button(action: { /* Use campaign action */ }) {
                            HStack(spacing: 10) {
                                Image(systemName: "qrcode")
                                    .font(.system(size: 22))
                                Text("Kampanyayı Kullan")
                                    .font(.system(size: 17, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 18)
                            .background(primaryColor)
                            .cornerRadius(16)
                            .shadow(color: primaryColor.opacity(0.3), radius: 10, x: 0, y: 5)
                        }
                        .padding(.top, 24)
                        
                        Text("Kodu kullanmak için kasada QR kodu gösteriniz.")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                            .frame(maxWidth: .infinity)
                            .multilineTextAlignment(.center)
                            .padding(.top, 12)
                        
                        Spacer().frame(height: 100)
                    }
                    .padding(.horizontal, 24)
                }
            }
        }
        .navigationBarHidden(true)
    }
}

struct ConditionRow: View {
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Circle()
                .fill(Color(hex: "e94f1c"))
                .frame(width: 6, height: 6)
                .padding(.top, 6)
            Text(text)
                .font(.system(size: 14))
                .foregroundColor(.black.opacity(0.7))
        }
    }
}

// MARK: - Info Card Component
struct InfoCard: View {
    let icon: String
    let iconColor: Color
    let title: String
    let value: String
    
    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.1))
                    .frame(width: 48, height: 48)
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(iconColor)
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                Text(value)
                    .font(.system(size: 16, weight: .semibold))
            }
            
            Spacer()
        }
        .padding(16)
        .background(Color.white)
        .cornerRadius(16)
    }
}

// MARK: - Wrapper for Login Check (Optional - if needed)
struct CampaignsViewWrapper: View {
    @ObservedObject var authService: FirebaseAuthService
    @Binding var isLoggedIn: Bool
    @State private var showLoginAlert = false

    var body: some View {
        ZStack {
            if authService.isLoggedIn {
                CampaignsView()
            } else {
                // Guest view - shows login required
                VStack(spacing: 24) {
                    Image(systemName: "lock.shield")
                        .font(.system(size: 80))
                        .foregroundColor(.brandOrange)

                    VStack(spacing: 12) {
                        Text("Kampanyaları Görmek İçin")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(.primary)

                        Text("Kampanyalarımızdan yararlanmak için lütfen giriş yapın")
                            .font(.system(size: 16))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }

                    Button(action: {
                        showLoginAlert = true
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "person.circle.fill")
                                .font(.system(size: 20))
                            Text("Giriş Yap")
                                .font(.system(size: 18, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: 280)
                        .padding()
                        .background(Color.brandOrange)
                        .cornerRadius(15)
                    }
                    .padding(.top, 8)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color(UIColor.systemGroupedBackground))
            }
        }
        .sheet(isPresented: $showLoginAlert) {
            LoginView(isLoggedIn: $isLoggedIn)
                .environmentObject(authService)
        }
    }
}
