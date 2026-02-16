import Foundation
import MapKit
import SwiftUI

// MARK: - ParkingAnnotation
class ParkingAnnotation: NSObject, MKAnnotation {
    let parkingLot: ParkingLot
    
    var coordinate: CLLocationCoordinate2D {
        return parkingLot.coordinate
    }
    
    var title: String? {
        return parkingLot.name
    }
    
    var subtitle: String? {
        return parkingLot.address
    }
    
    init(parkingLot: ParkingLot) {
        self.parkingLot = parkingLot
        super.init()
    }
}

// MARK: - Maneuver Type
enum ManeuverType {
    case straight, turnRight, turnLeft, sharpRight, sharpLeft, uTurn, arrive, exitRight, merge
    
    var icon: String {
        switch self {
        case .straight: return "arrow.up"
        case .turnRight: return "arrow.turn.up.right"
        case .turnLeft: return "arrow.turn.up.left"
        case .sharpRight: return "arrow.turn.right.up"
        case .sharpLeft: return "arrow.turn.left.up"
        case .uTurn: return "arrow.uturn.left"
        case .arrive: return "flag.checkered"
        case .exitRight: return "arrow.up.right"
        case .merge: return "arrow.merge"
        }
    }
}

// MARK: - Traffic Level
enum TrafficLevel {
    case light, moderate, heavy, unknown
    
    var color: Color {
        switch self {
        case .light: return .green
        case .moderate: return .yellow
        case .heavy: return .red
        case .unknown: return .gray
        }
    }
    
    var text: String {
        switch self {
        case .light: return "Trafik Akıcı"
        case .moderate: return "Orta Yoğunluk"
        case .heavy: return "Yoğun Trafik"
        case .unknown: return "Trafik Bilgisi Yok"
        }
    }
}
