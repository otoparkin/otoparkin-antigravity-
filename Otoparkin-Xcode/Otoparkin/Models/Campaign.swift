import Foundation

enum CampaignCategory: String, CaseIterable, Codable {
    case all = "Tümü"
    case avm = "AVM"
    case airport = "Havalimanı"
    case street = "Cadde"
    case valet = "Vale"
    
    var icon: String {
        switch self {
        case .all: return "square.grid.2x2"
        case .avm: return "building.2"
        case .airport: return "airplane"
        case .street: return "road.lanes"
        case .valet: return "car.side"
        }
    }
}

enum DiscountType: String, Codable {
    case percentage = "percentage"
    case fixed = "fixed"
    
    var displayText: String {
        switch self {
        case .percentage: return "İndirim"
        case .fixed: return "₺ İndirim"
        }
    }
}
struct Campaign: Identifiable, Codable {
    let id: String
    let title: String
    let description: String
    let discount: Int
    let discountType: DiscountType
    let startDate: Date
    let validUntil: Date
    let imageURL: String?
    let category: CampaignCategory
    let isFeatured: Bool
    let isActive: Bool
    let promoCode: String?
    let terms: String?

    init(
        id: String,
        title: String,
        description: String,
        discount: Int,
        discountType: DiscountType = .percentage,
        startDate: Date = Date(),
        validUntil: Date,
        imageURL: String? = nil,
        category: CampaignCategory = .all,
        isFeatured: Bool = false,
        isActive: Bool = true,
        promoCode: String? = nil,
        terms: String? = nil
    ) {
        self.id = id
        self.title = title
        self.description = description
        self.discount = discount
        self.discountType = discountType
        self.startDate = startDate
        self.validUntil = validUntil
        self.imageURL = imageURL
        self.category = category
        self.isFeatured = isFeatured
        self.isActive = isActive
        self.promoCode = promoCode
        self.terms = terms
    }

    var isExpired: Bool {
        return Date() > validUntil
    }
    
    var isStarted: Bool {
        return Date() >= startDate
    }
    
    var isValid: Bool {
        return isActive && isStarted && !isExpired
    }
    
    var daysRemaining: Int {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day], from: Date(), to: validUntil)
        return max(0, components.day ?? 0)
    }
    
    var remainingText: String {
        let days = daysRemaining
        if days == 0 {
            return "Son gün!"
        } else if days <= 3 {
            return "Son \(days) Gün"
        } else if days <= 7 {
            return "\(days) gün kaldı"
        } else {
            return validUntilFormatted + " tarihine kadar"
        }
    }
    
    var discountText: String {
        switch discountType {
        case .percentage:
            return "%\(discount)"
        case .fixed:
            return "\(discount)₺"
        }
    }

    var validUntilFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMMM yyyy"
        formatter.locale = Locale(identifier: "tr_TR")
        formatter.timeZone = TimeZone.current
        return formatter.string(from: validUntil)
    }
    
    var startDateFormatted: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMMM yyyy"
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: startDate)
    }
    
    var generatedPromoCode: String {
        return promoCode ?? "OTOPARK\(discount)"
    }
}

extension Campaign {
    static var sampleCampaigns: [Campaign] {
        let calendar = Calendar.current
        let futureDate = calendar.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        let nearFutureDate = calendar.date(byAdding: .day, value: 3, to: Date()) ?? Date()

        return [
            Campaign(
                id: "featured1",
                title: "İlk Kullanıma Özel",
                description: "İlk otopark rezervasyonunda %50'ye varan iade kazan.",
                discount: 50,
                discountType: .percentage,
                validUntil: futureDate,
                imageURL: "https://lh3.googleusercontent.com/aida-public/AB6AXuCvNV_hN_IbTJCRVkSQaxkTMjqZo29P59mFkwMm9zF3C1VcEpX5adGn4ktktlN5cfHNeoPyJgHEdjxPvyDpmAYQoO5IQ9RY5Dk9exULEfWIcnZJMDwHiZmozqyNxmLY9qer7PB4_WhLPOBFAw4vUMGG0oXfkgtO33ag2nyeiOwbRhXOw-vMpppO3-ynjLZhE7esLTZIUegkqdQO5yeSCpEF85TU5Fha-qsFeiL4Kr9q8YYFWbpZYpjOvlKHjS_GjnlAZaYQVEArlV4",
                category: .all,
                isFeatured: true
            ),
            Campaign(
                id: "sample1",
                title: "Mall of Istanbul",
                description: "Hafta içi yapacağınız 200₺ üzeri alışverişlerde 3 saat ücretsiz otopark.",
                discount: 100,
                discountType: .percentage,
                validUntil: nearFutureDate,
                category: .avm,
                isFeatured: false
            ),
            Campaign(
                id: "sample2",
                title: "Havalimanı %20 İndirim",
                description: "Uzun süreli (3 gün ve üzeri) parklanmalarda geçerli anında indirim.",
                discount: 20,
                discountType: .percentage,
                validUntil: futureDate,
                category: .airport,
                isFeatured: false
            ),
            Campaign(
                id: "sample3",
                title: "Elektrikli Araç Fırsatı",
                description: "Anlaşmalı noktalarda şarj istasyonu kullanımında otopark ücreti yok.",
                discount: 100,
                discountType: .percentage,
                validUntil: calendar.date(byAdding: .year, value: 1, to: Date()) ?? Date(),
                category: .street,
                isFeatured: false
            )
        ]
    }
}
