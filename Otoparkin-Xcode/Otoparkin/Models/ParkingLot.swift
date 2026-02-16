import Foundation
import CoreLocation
import MapKit

struct ParkingLot: Identifiable, Equatable {
    let id: String
    let name: String
    let coordinate: CLLocationCoordinate2D
    let capacity: Int
    let availableSpots: Int
    let pricePerHour: Double
    let address: String
    let features: [String: Bool]
    let images: [String]  // Otopark resimleri URL'leri
    let coverImage: String?  // Kapak resmi URL'si (ilk resim)
    
    // Yeni Alanlar
    let isIndoor: Bool       // Kapalı otopark mı?
    let hasWash: Bool        // Yıkama var mı?
    let hasCharging: Bool    // Şarj istasyonu var mı?
    let hasToilet: Bool      // Tuvalet var mı?
    let hasCamera: Bool      // Kamera var mı?
    let hasDisabled: Bool    // Engelli park yeri var mı?
    
    // Equatable conformance - id'yi karşılaştır
    static func == (lhs: ParkingLot, rhs: ParkingLot) -> Bool {
        return lhs.id == rhs.id
    }

    // Init from MKMapItem
    init(mapItem: MKMapItem) {
        self.id = UUID().uuidString
        self.name = mapItem.name ?? "Bilinmeyen Otopark"
        self.coordinate = mapItem.placemark.coordinate
        self.address = mapItem.placemark.title ?? "Adres Yok"

        // Mock data for fields not available in MapKit
        self.capacity = Int.random(in: 50...200)
        self.availableSpots = Int.random(in: 0...capacity)
        self.pricePerHour = Double.random(in: 10...50)
        self.features = [:]
        self.images = []
        self.coverImage = nil
        
        // Mock new fields
        self.isIndoor = Bool.random()
        self.hasWash = Bool.random()
        self.hasCharging = Bool.random()
        self.hasToilet = Bool.random()
        self.hasCamera = Bool.random()
        self.hasDisabled = Bool.random()
    }

    init(id: String, name: String, coordinate: CLLocationCoordinate2D, capacity: Int, availableSpots: Int, pricePerHour: Double, address: String, features: [String: Bool] = [:], images: [String] = [], coverImage: String? = nil, isIndoor: Bool = false, hasWash: Bool = false, hasCharging: Bool = false, hasToilet: Bool = false, hasCamera: Bool = false, hasDisabled: Bool = false) {
        self.id = id
        self.name = name
        self.coordinate = coordinate
        self.capacity = capacity
        self.availableSpots = availableSpots
        self.pricePerHour = pricePerHour
        self.address = address
        self.features = features
        self.images = images
        self.coverImage = coverImage
        self.isIndoor = isIndoor
        self.hasWash = hasWash
        self.hasCharging = hasCharging
        self.hasToilet = hasToilet
        self.hasCamera = hasCamera
        self.hasDisabled = hasDisabled
    }

    var occupancyRate: Double {
        return Double(capacity - availableSpots) / Double(capacity)
    }

    var colorStatus: String {
        if occupancyRate > 0.9 { return "red" }
        if occupancyRate > 0.5 { return "orange" }
        return "green"
    }
}
