import Foundation

struct Vehicle: Identifiable, Codable {
    var id = UUID()
    var brand: String
    var model: String
    var year: String
    var plate: String
    var color: String
    var addedDate: Date = Date()
    
    var displayName: String {
        "\(brand) \(model)"
    }
}








