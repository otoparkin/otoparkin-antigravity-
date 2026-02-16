import SwiftUI
import MapKit

struct MapRepresentable: UIViewRepresentable {
    @ObservedObject var viewModel: ParkingViewModel
    @ObservedObject var locationManager: LocationManager
    
    func makeUIView(context: Context) -> MKMapView {
        let mapView = MKMapView()
        mapView.delegate = context.coordinator
        mapView.showsUserLocation = true
        mapView.userTrackingMode = .none
        mapView.showsCompass = true
        mapView.showsScale = true
        
        // İlk region'u ayarla
        mapView.setRegion(viewModel.region, animated: false)
        
        return mapView
    }
    
    func updateUIView(_ uiView: MKMapView, context: Context) {
        // Region değişikliği kontrolü - daha hassas
        let currentRegion = uiView.region
        let targetRegion = viewModel.region
        
        let centerLatDiff = abs(currentRegion.center.latitude - targetRegion.center.latitude)
        let centerLonDiff = abs(currentRegion.center.longitude - targetRegion.center.longitude)
        let spanLatDiff = abs(currentRegion.span.latitudeDelta - targetRegion.span.latitudeDelta)
        let spanLonDiff = abs(currentRegion.span.longitudeDelta - targetRegion.span.longitudeDelta)
        
        // Değişiklik varsa animasyonlu geçiş yap
        let hasSignificantChange = centerLatDiff > 0.0001 || centerLonDiff > 0.0001 || spanLatDiff > 0.0001 || spanLonDiff > 0.0001
        
        if hasSignificantChange && !context.coordinator.isUserInteracting {
            // Camera kullanarak smooth animasyon
            let camera = MKMapCamera(
                lookingAtCenter: targetRegion.center,
                fromDistance: calculateCameraDistance(for: targetRegion.span),
                pitch: 0,
                heading: 0
            )
            
            UIView.animate(withDuration: 0.8, delay: 0, options: [.curveEaseInOut]) {
                uiView.setCamera(camera, animated: true)
            }
        }
        
        
        // Seçili otopark yoksa haritadaki tüm seçimleri kaldır (aynı pini tekrar seçebilmek için)
        if viewModel.selectedParkingLot == nil && !uiView.selectedAnnotations.isEmpty {
            for annotation in uiView.selectedAnnotations {
                uiView.deselectAnnotation(annotation, animated: true)
            }
        }
        
        // Annotations güncelle
        updateAnnotations(on: uiView)
    }
    
    private func calculateCameraDistance(for span: MKCoordinateSpan) -> CLLocationDistance {
        // Span'dan yaklaşık kamera mesafesi hesapla
        let latMeters = span.latitudeDelta * 111000 // 1 derece ≈ 111km
        return latMeters * 1.5
    }
    
    private func updateAnnotations(on mapView: MKMapView) {
        let currentAnnotations = mapView.annotations.filter { !($0 is MKUserLocation) }
        let currentIds = Set(currentAnnotations.compactMap { ($0 as? MKPointAnnotation)?.subtitle })
        let newIds = Set(viewModel.parkingLots.map { $0.id })

        if currentIds != newIds {
            mapView.removeAnnotations(currentAnnotations)

            let newAnnotations = viewModel.parkingLots.map { lot -> MKPointAnnotation in
                let annotation = MKPointAnnotation()
                annotation.coordinate = lot.coordinate
                annotation.title = lot.name
                annotation.subtitle = lot.id
                return annotation
            }
            mapView.addAnnotations(newAnnotations)
        }
    }
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, MKMapViewDelegate {
        var parent: MapRepresentable
        var isUserInteracting = false
        
        init(_ parent: MapRepresentable) {
            self.parent = parent
        }
        
        // Kullanıcı haritayı sürüklemeye başladığında
        func mapView(_ mapView: MKMapView, regionWillChangeAnimated animated: Bool) {
            // Gesture recognizer kontrolü - kullanıcı mı hareket ettiriyor
            if let gestureRecognizers = mapView.subviews.first?.gestureRecognizers {
                for recognizer in gestureRecognizers {
                    if recognizer.state == .began || recognizer.state == .changed {
                        isUserInteracting = true
                        return
                    }
                }
            }
        }
        
        func mapView(_ mapView: MKMapView, regionDidChangeAnimated animated: Bool) {
            isUserInteracting = false
            
            // Sadece ViewModel'i güncelle (otoparkları yenileme - sadece açılışta yüklenir)
            DispatchQueue.main.async {
                self.parent.viewModel.region = mapView.region
            }
        }
        
        func mapView(_ mapView: MKMapView, viewFor annotation: MKAnnotation) -> MKAnnotationView? {
            if annotation is MKUserLocation { return nil }
            
            let identifier = "CustomPin"
            var annotationView = mapView.dequeueReusableAnnotationView(withIdentifier: identifier)
            
            if annotationView == nil {
                annotationView = MKAnnotationView(annotation: annotation, reuseIdentifier: identifier)
                annotationView?.canShowCallout = false
            } else {
                annotationView?.annotation = annotation
            }
            
            if let subtitle = annotation.subtitle, let idString = subtitle,
               let lot = parent.viewModel.parkingLots.first(where: { $0.id == idString }) {

                let color: UIColor
                if lot.availableSpots > 20 {
                    color = .systemGreen
                } else if lot.availableSpots > 0 {
                    color = .systemOrange
                } else {
                    color = .systemRed
                }

                annotationView?.image = createCustomPinImage(text: "P", color: color)
                annotationView?.centerOffset = CGPoint(x: 0, y: -25)

            } else {
                annotationView?.image = createCustomPinImage(text: "?", color: .gray)
                annotationView?.centerOffset = CGPoint(x: 0, y: -25)
            }
            
            return annotationView
        }
        
        private static let pinCache = NSCache<NSString, UIImage>()
        
        func createCustomPinImage(text: String, color: UIColor) -> UIImage {
            let cacheKey = "\(text)_\(color.hashValue)" as NSString
            if let cachedImage = Self.pinCache.object(forKey: cacheKey) {
                return cachedImage
            }
            
            // Custom otopark ikonunu kullan (önce bunu kontrol et)
            if let customIcon = UIImage(named: "ParkingIcon") {
                let size = CGSize(width: 70, height: 70)
                let renderer = UIGraphicsImageRenderer(size: size)
                let image = renderer.image { _ in
                    customIcon.draw(in: CGRect(origin: .zero, size: size))
                }
                Self.pinCache.setObject(image, forKey: cacheKey)
                return image
            }
            
            // Fallback - varsayılan pin
            let size = CGSize(width: 50, height: 60)
            let renderer = UIGraphicsImageRenderer(size: size)
            
            let image = renderer.image { context in
                let ctx = context.cgContext
                
                // Gölge
                ctx.setShadow(offset: CGSize(width: 0, height: 3), blur: 8, color: UIColor.black.withAlphaComponent(0.3).cgColor)
                
                // Modern Pin Shape
                let path = UIBezierPath()
                let centerX = size.width / 2
                let topRadius: CGFloat = 18
                
                // Üst daire
                path.addArc(
                    withCenter: CGPoint(x: centerX, y: topRadius + 5),
                    radius: topRadius,
                    startAngle: 0,
                    endAngle: .pi * 2,
                    clockwise: true
                )
                
                // Alt sivri
                path.move(to: CGPoint(x: centerX - topRadius * 0.5, y: topRadius * 2 + 5))
                path.addLine(to: CGPoint(x: centerX, y: size.height - 5))
                path.addLine(to: CGPoint(x: centerX + topRadius * 0.5, y: topRadius * 2 + 5))
                path.close()
                
                color.setFill()
                path.fill()
                
                // İç beyaz daire
                let innerCirclePath = UIBezierPath(
                    arcCenter: CGPoint(x: centerX, y: topRadius + 5),
                    radius: topRadius - 4,
                    startAngle: 0,
                    endAngle: .pi * 2,
                    clockwise: true
                )
                UIColor.white.setFill()
                innerCirclePath.fill()
                
                // Metin
                ctx.setShadow(offset: .zero, blur: 0, color: nil)
                
                let paragraphStyle = NSMutableParagraphStyle()
                paragraphStyle.alignment = .center
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: UIFont.systemFont(ofSize: 20, weight: .heavy),
                    .foregroundColor: color,
                    .paragraphStyle: paragraphStyle
                ]
                
                let string = NSString(string: text)
                let textSize = string.size(withAttributes: attrs)
                let textRect = CGRect(
                    x: (size.width - textSize.width) / 2,
                    y: (topRadius + 5) - textSize.height / 2,
                    width: textSize.width,
                    height: textSize.height
                )
                string.draw(in: textRect, withAttributes: attrs)
                
                // Parlama efekti
                let highlightPath = UIBezierPath(
                    arcCenter: CGPoint(x: centerX - 5, y: topRadius),
                    radius: 6,
                    startAngle: 0,
                    endAngle: .pi * 2,
                    clockwise: true
                )
                UIColor.white.withAlphaComponent(0.3).setFill()
                highlightPath.fill()
            }
            
            Self.pinCache.setObject(image, forKey: cacheKey)
            return image
        }
        
        func mapView(_ mapView: MKMapView, didSelect view: MKAnnotationView) {
            guard let annotation = view.annotation,
                  let subtitle = annotation.subtitle,
                  let idString = subtitle else { return }

            if let lot = parent.viewModel.parkingLots.first(where: { $0.id == idString }) {
                // Seçilen otoparka smooth animasyonla git
                let camera = MKMapCamera(
                    lookingAtCenter: lot.coordinate,
                    fromDistance: 2000, // 2km mesafe
                    pitch: 0,
                    heading: 0
                )
                
                mapView.setCamera(camera, animated: true)
                
                DispatchQueue.main.async {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.8)) {
                        self.parent.viewModel.selectedParkingLot = lot
                    }
                }
            }
        }
    }
}
