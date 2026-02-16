import Foundation

class ReviewService: ObservableObject {
    static let shared = ReviewService()
    
    @Published var reviews: [Review] = []
    @Published var isLoading = false
    
    private init() {}
    
    // MARK: - Otopark Yorumlarını Getir
    func fetchReviews(for parkingId: String) async -> [Review] {
        let urlString = "https://firestore.googleapis.com/v1/projects/otoparkin/databases/(default)/documents/reviews"
        
        guard let url = URL(string: urlString) else { return [] }
        
        do {
            let (data, _) = try await URLSession.shared.data(from: url)
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            
            guard let documents = json?["documents"] as? [[String: Any]] else { return [] }
            
            var fetchedReviews: [Review] = []
            
            for doc in documents {
                if let fields = doc["fields"] as? [String: Any] {
                    let docParkingId = (fields["parkingId"] as? [String: Any])?["stringValue"] as? String ?? ""
                    
                    // Sadece bu otoparka ait yorumları al
                    guard docParkingId == parkingId else { continue }
                    
                    // Sadece onaylı yorumları göster
                    let status = (fields["status"] as? [String: Any])?["stringValue"] as? String ?? "pending"
                    guard status == "approved" else { continue }
                    
                    let docName = doc["name"] as? String ?? ""
                    let id = docName.components(separatedBy: "/").last ?? UUID().uuidString
                    
                    let parkingName = (fields["parkingName"] as? [String: Any])?["stringValue"] as? String ?? ""
                    let userId = (fields["userId"] as? [String: Any])?["stringValue"] as? String ?? ""
                    let userName = (fields["userName"] as? [String: Any])?["stringValue"] as? String ?? "Anonim"
                    
                    var rating = 5
                    if let ratingStr = (fields["rating"] as? [String: Any])?["integerValue"] as? String {
                        rating = Int(ratingStr) ?? 5
                    }
                    
                    let comment = (fields["comment"] as? [String: Any])?["stringValue"] as? String ?? ""
                    let dateStr = (fields["createdAt"] as? [String: Any])?["timestampValue"] as? String
                    
                    var date = Date()
                    if let ds = dateStr {
                        let formatter = ISO8601DateFormatter()
                        date = formatter.date(from: ds) ?? Date()
                    }
                    
                    let review = Review(
                        id: id,
                        parkingId: parkingId,
                        parkingName: parkingName,
                        userId: userId,
                        userName: userName,
                        rating: rating,
                        comment: comment,
                        status: .approved,
                        createdAt: date
                    )
                    
                    fetchedReviews.append(review)
                }
            }
            
            // Tarihe göre sırala (en yeni önce)
            fetchedReviews.sort { $0.createdAt > $1.createdAt }
            
            return fetchedReviews
            
        } catch {
            print("❌ Yorumlar çekilemedi: \(error.localizedDescription)")
            return []
        }
    }
    
    // MARK: - Yorum Gönder
    func submitReview(
        parkingId: String,
        parkingName: String,
        userId: String,
        userName: String,
        rating: Int,
        comment: String
    ) async -> Bool {
        let urlString = "https://firestore.googleapis.com/v1/projects/otoparkin/databases/(default)/documents/reviews"
        
        guard let url = URL(string: urlString) else { return false }
        
        let reviewData: [String: Any] = [
            "fields": [
                "parkingId": ["stringValue": parkingId],
                "parkingName": ["stringValue": parkingName],
                "userId": ["stringValue": userId],
                "userName": ["stringValue": userName],
                "rating": ["integerValue": String(rating)],
                "comment": ["stringValue": comment],
                "status": ["stringValue": "pending"],
                "createdAt": ["timestampValue": ISO8601DateFormatter().string(from: Date())]
            ]
        ]
        
        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            // Kimlik doğrulama token'ını ekle
            if let token = FirebaseAuthService.shared.token {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
            
            request.httpBody = try JSONSerialization.data(withJSONObject: reviewData)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            if let httpResponse = response as? HTTPURLResponse {
                print("📡 Yorum gönderim cevabı: \(httpResponse.statusCode)")
                if (200...299).contains(httpResponse.statusCode) {
                    print("✅ Yorum başarıyla kaydedildi (onay bekliyor)")
                    return true
                } else {
                    if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                        print("❌ Firestore Hatası: \(errorJson)")
                    }
                }
            }
        } catch {
            print("❌ Yorum gönderilemedi: \(error.localizedDescription)")
        }
        
        return false
    }
}


