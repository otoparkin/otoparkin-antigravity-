import Foundation
import MapKit
import CoreLocation

class RouteViewModel: ObservableObject {
    @Published var route: MKRoute?
    @Published var alternateRoutes: [MKRoute] = []
    @Published var isCalculating = false
    @Published var isNavigating = false
    @Published var currentStepIndex = 0
    @Published var trafficLevel: TrafficLevel = .unknown
    @Published var hasTrafficInfo = false
    
    var formattedTravelTime: String {
        guard let route = route else { return "--" }
        let minutes = Int(route.expectedTravelTime / 60)
        if minutes < 60 {
            return "\(minutes) dk"
        } else {
            let hours = minutes / 60
            let remainingMinutes = minutes % 60
            return "\(hours) sa \(remainingMinutes) dk"
        }
    }
    
    var formattedDistance: String {
        guard let route = route else { return "--" }
        let kilometers = route.distance / 1000
        if kilometers < 1 {
            return "\(Int(route.distance)) m"
        }
        return String(format: "%.1f km", kilometers)
    }
    
    var currentStep: MKRoute.Step? {
        guard let route = route, currentStepIndex < route.steps.count else { return nil }
        return route.steps[currentStepIndex]
    }
    
    var nextStepInstruction: String? {
        guard let route = route, currentStepIndex + 1 < route.steps.count else { return nil }
        return route.steps[currentStepIndex + 1].instructions
    }
    
    func calculateRoute(from source: CLLocationCoordinate2D, to destination: CLLocationCoordinate2D) {
        isCalculating = true
        
        let sourcePlacemark = MKPlacemark(coordinate: source)
        let destinationPlacemark = MKPlacemark(coordinate: destination)
        
        let request = MKDirections.Request()
        request.source = MKMapItem(placemark: sourcePlacemark)
        request.destination = MKMapItem(placemark: destinationPlacemark)
        request.transportType = .automobile
        request.requestsAlternateRoutes = true
        
        let directions = MKDirections(request: request)
        directions.calculate { [weak self] response, error in
            DispatchQueue.main.async {
                self?.isCalculating = false
                
                if let error = error {
                    print("❌ Rota hatası: \(error.localizedDescription)")
                    return
                }
                
                guard let routes = response?.routes, !routes.isEmpty else {
                    print("❌ Rota bulunamadı")
                    return
                }
                
                self?.alternateRoutes = routes
                self?.route = routes[0]
                self?.calculateTrafficLevel(for: routes[0])
                
                print("✅ \(routes.count) rota hesaplandı")
            }
        }
    }
    
    func selectRoute(at index: Int) {
        guard index < alternateRoutes.count else { return }
        route = alternateRoutes[index]
        calculateTrafficLevel(for: alternateRoutes[index])
    }
    
    private func calculateTrafficLevel(for route: MKRoute) {
        let expectedTime = route.expectedTravelTime // saniye
        let distance = route.distance // metre
        
        let avgSpeedMS = distance / expectedTime
        let avgSpeedKMH = avgSpeedMS * 3.6
        
        hasTrafficInfo = true
        
        if avgSpeedKMH > 40 {
            trafficLevel = .light
        } else if avgSpeedKMH > 20 {
            trafficLevel = .moderate
        } else {
            trafficLevel = .heavy
        }
        
        print("🚦 Trafik: Ortalama hız \(Int(avgSpeedKMH)) km/h - \(trafficLevel.text)")
    }
    
    func startNavigation() {
        isNavigating = true
        currentStepIndex = 0
    }
    
    func stopNavigation() {
        isNavigating = false
        currentStepIndex = 0
    }
    
    func updateCurrentStep(userLocation: CLLocationCoordinate2D) {
        guard let route = route, isNavigating else { return }
        
        if currentStepIndex < route.steps.count - 1 {
            let currentStep = route.steps[currentStepIndex]
            
            let stepEndLocation = CLLocation(
                latitude: currentStep.polyline.coordinate.latitude,
                longitude: currentStep.polyline.coordinate.longitude
            )
            let userLoc = CLLocation(latitude: userLocation.latitude, longitude: userLocation.longitude)
            
            if userLoc.distance(from: stepEndLocation) < 30 {
                currentStepIndex += 1
            }
        }
    }
}
