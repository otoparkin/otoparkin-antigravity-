import Foundation

class FirebaseCampaignService {
    static let shared = FirebaseCampaignService()

    private init() {}

    func fetchCampaigns() async -> Result<[Campaign], Error> {
        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/campaigns?key=\(FirebaseConfig.apiKey)") else {
            return .failure(NSError(domain: "FirebaseCampaignService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]))
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30.0

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                print("❌ Invalid response")
                return .failure(NSError(domain: "FirebaseCampaignService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"]))
            }

            print("📡 Firebase Campaigns Response Status: \(httpResponse.statusCode)")

            guard httpResponse.statusCode == 200 else {
                if let errorString = String(data: data, encoding: .utf8) {
                    print("❌ Firebase Error Response: \(errorString)")
                }
                return .failure(NSError(domain: "FirebaseCampaignService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "Failed to fetch campaigns"]))
            }

            let jsonResponse = try JSONSerialization.jsonObject(with: data) as? [String: Any]

            guard let documents = jsonResponse?["documents"] as? [[String: Any]] else {
                print("⚠️ No documents found in response")
                return .success([])
            }

            var campaigns: [Campaign] = []
            let dateFormatter = ISO8601DateFormatter()

            for document in documents {
                if let fields = document["fields"] as? [String: Any],
                   let docName = document["name"] as? String {

                    // Extract ID from document name
                    let id = docName.components(separatedBy: "/").last ?? UUID().uuidString
                    
                    // Title (required)
                    guard let title = (fields["title"] as? [String: Any])?["stringValue"] as? String else {
                        print("⚠️ Skipping campaign without title")
                        continue
                    }
                    
                    // Description
                    let description = (fields["description"] as? [String: Any])?["stringValue"] as? String ?? ""
                    
                    // Discount amount - support multiple field names
                    var discount = 0
                    if let discountStr = (fields["discount"] as? [String: Any])?["integerValue"] as? String {
                        discount = Int(discountStr) ?? 0
                    } else if let discountStr = (fields["discountPercent"] as? [String: Any])?["integerValue"] as? String {
                        discount = Int(discountStr) ?? 0
                    } else if let discountStr = (fields["discountAmount"] as? [String: Any])?["integerValue"] as? String {
                        discount = Int(discountStr) ?? 0
                    } else if let discountDouble = (fields["discount"] as? [String: Any])?["doubleValue"] as? Double {
                        discount = Int(discountDouble)
                    } else if let discountDouble = (fields["discountAmount"] as? [String: Any])?["doubleValue"] as? Double {
                        discount = Int(discountDouble)
                    }
                    
                    // Discount type
                    var discountType: DiscountType = .percentage
                    if let discountTypeStr = (fields["discountType"] as? [String: Any])?["stringValue"] as? String {
                        if discountTypeStr.lowercased().contains("fixed") || discountTypeStr.lowercased().contains("sabit") {
                            discountType = .fixed
                        }
                    }
                    
                    // Start date
                    var startDate = Date()
                    if let startDateStr = (fields["startDate"] as? [String: Any])?["timestampValue"] as? String {
                        startDate = dateFormatter.date(from: startDateStr) ?? Date()
                    }
                    
                    // End/Valid until date - support multiple field names
                    var validUntil = Date().addingTimeInterval(86400 * 30) // Default 30 days
                    if let validUntilStr = (fields["validUntil"] as? [String: Any])?["timestampValue"] as? String {
                        validUntil = dateFormatter.date(from: validUntilStr) ?? validUntil
                    } else if let endDateStr = (fields["endDate"] as? [String: Any])?["timestampValue"] as? String {
                        validUntil = dateFormatter.date(from: endDateStr) ?? validUntil
                    }
                    
                    // Image URL - support multiple field names with URL encoding safety
                    var imageURL: String? = nil
                    let urlKeys = ["imageURL", "imageUrl", "image", "image_url", "image_uri", "imageUri", "photo", "picture", "banner"]
                    for key in urlKeys {
                        if let urlString = (fields[key] as? [String: Any])?["stringValue"] as? String, !urlString.isEmpty {
                            let trimmed = urlString.trimmingCharacters(in: .whitespacesAndNewlines)
                            
                            // 1. Zaten geçerli bir URL ise direkt kullan (double encoding'i önler)
                            if let _ = URL(string: trimmed) {
                                imageURL = trimmed
                                break
                            }
                            
                            // 2. Geçerli değilse encode etmeyi dene (sadece boşluklar veya özel karakterler varsa)
                            if let encoded = trimmed.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
                               let _ = URL(string: encoded) {
                                imageURL = encoded
                                break
                            }
                            
                            // 3. Fallback
                            imageURL = trimmed
                            break
                        }
                    }
                    
                    // Category
                    var category: CampaignCategory = .all
                    if let categoryStr = (fields["category"] as? [String: Any])?["stringValue"] as? String {
                        switch categoryStr.lowercased() {
                        case "avm", "mall", "shopping":
                            category = .avm
                        case "airport", "havalimanı", "havalimani":
                            category = .airport
                        case "street", "cadde", "sokak":
                            category = .street
                        case "valet", "vale":
                            category = .valet
                        default:
                            category = .all
                        }
                    }
                    
                    // Featured flag
                    var isFeatured = false
                    if let featuredValue = (fields["featured"] as? [String: Any])?["booleanValue"] as? Bool {
                        isFeatured = featuredValue
                    } else if let featuredValue = (fields["isFeatured"] as? [String: Any])?["booleanValue"] as? Bool {
                        isFeatured = featuredValue
                    }
                    
                    // Active flag
                    var isActive = true
                    if let activeValue = (fields["active"] as? [String: Any])?["booleanValue"] as? Bool {
                        isActive = activeValue
                    } else if let activeValue = (fields["isActive"] as? [String: Any])?["booleanValue"] as? Bool {
                        isActive = activeValue
                    }
                    
                    // Promo code
                    let promoCode = (fields["promoCode"] as? [String: Any])?["stringValue"] as? String
                    
                    // Terms / Usage Conditions
                    let terms = (fields["terms"] as? [String: Any])?["stringValue"] as? String
                    
                    // Only add active campaigns
                    if isActive {
                        let campaign = Campaign(
                            id: id,
                            title: title,
                            description: description,
                            discount: discount,
                            discountType: discountType,
                            startDate: startDate,
                            validUntil: validUntil,
                            imageURL: imageURL,
                            category: category,
                            isFeatured: isFeatured,
                            isActive: isActive,
                            promoCode: promoCode,
                            terms: terms
                        )

                        campaigns.append(campaign)
                        print("✅ Parsed campaign: \(title) - \(discount)% - Featured: \(isFeatured)")
                    }
                }
            }

            print("✅ Successfully fetched \(campaigns.count) campaigns from Firebase")
            return .success(campaigns)

        } catch {
            print("❌ Firebase Campaign Fetch Error: \(error.localizedDescription)")
            return .failure(error)
        }
    }

    func addCampaign(_ campaign: Campaign) async -> Result<Bool, Error> {
        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/campaigns?key=\(FirebaseConfig.apiKey)") else {
            return .failure(NSError(domain: "FirebaseCampaignService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]))
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let dateFormatter = ISO8601DateFormatter()
        
        let body: [String: Any] = [
            "fields": [
                "title": ["stringValue": campaign.title],
                "description": ["stringValue": campaign.description],
                "discount": ["integerValue": "\(campaign.discount)"],
                "discountType": ["stringValue": campaign.discountType.rawValue],
                "startDate": ["timestampValue": dateFormatter.string(from: campaign.startDate)],
                "validUntil": ["timestampValue": dateFormatter.string(from: campaign.validUntil)],
                "imageURL": ["stringValue": campaign.imageURL ?? ""],
                "category": ["stringValue": campaign.category.rawValue],
                "featured": ["booleanValue": campaign.isFeatured],
                "active": ["booleanValue": campaign.isActive],
                "promoCode": ["stringValue": campaign.promoCode ?? ""],
                "terms": ["stringValue": campaign.terms ?? ""]
            ]
        ]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            let (_, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                return .failure(NSError(domain: "FirebaseCampaignService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to add campaign"]))
            }
            
            return .success(true)
        } catch {
            return .failure(error)
        }
    }
    
    func deleteCampaign(id: String) async -> Result<Bool, Error> {
        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/campaigns/\(id)?key=\(FirebaseConfig.apiKey)") else {
            return .failure(NSError(domain: "FirebaseCampaignService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]))
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        
        do {
            let (_, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                return .failure(NSError(domain: "FirebaseCampaignService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to delete campaign"]))
            }
            
            return .success(true)
        } catch {
            return .failure(error)
        }
    }
}
