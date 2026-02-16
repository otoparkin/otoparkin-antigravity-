import Foundation

struct Reservation: Identifiable, Codable {
    var id = UUID().uuidString
    var userId: String
    var parkingLotId: String
    var parkingLotName: String
    var parkingLotAddress: String
    var startDate: Date
    var endDate: Date
    var pricePerHour: Double
    var vehiclePlate: String?
    var status: ReservationStatus
    var createdAt: Date
    
    enum ReservationStatus: String, Codable {
        case upcoming = "Yaklaşan"
        case active = "Aktif"
        case completed = "Tamamlandı"
        case cancelled = "İptal Edildi"
        
        var color: String {
            switch self {
            case .upcoming: return "blue"
            case .active: return "green"
            case .completed: return "gray"
            case .cancelled: return "red"
            }
        }
        
        var icon: String {
            switch self {
            case .upcoming: return "clock.fill"
            case .active: return "checkmark.circle.fill"
            case .completed: return "checkmark.seal.fill"
            case .cancelled: return "xmark.circle.fill"
            }
        }
    }
    
    var totalHours: Int {
        let interval = endDate.timeIntervalSince(startDate)
        return Int(interval / 3600)
    }
    
    var totalPrice: Double {
        return Double(totalHours) * pricePerHour
    }
    
    var formattedStartDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy, HH:mm"
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: startDate)
    }
    
    var formattedEndDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "d MMM yyyy, HH:mm"
        formatter.locale = Locale(identifier: "tr_TR")
        return formatter.string(from: endDate)
    }
}








