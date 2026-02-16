import Foundation

struct Review: Identifiable, Codable {
    var id: String = UUID().uuidString
    var parkingId: String
    var parkingName: String
    var userId: String
    var userName: String
    var rating: Int // 1-5
    var comment: String
    var status: ReviewStatus
    var createdAt: Date
    var updatedAt: Date?
    
    enum ReviewStatus: String, Codable {
        case pending = "pending"
        case approved = "approved"
        case rejected = "rejected"
    }
    
    init(
        id: String = UUID().uuidString,
        parkingId: String,
        parkingName: String,
        userId: String,
        userName: String,
        rating: Int,
        comment: String,
        status: ReviewStatus = .pending,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.parkingId = parkingId
        self.parkingName = parkingName
        self.userId = userId
        self.userName = userName
        self.rating = min(5, max(1, rating)) // 1-5 arası
        self.comment = comment
        self.status = status
        self.createdAt = createdAt
    }
}


