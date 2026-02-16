import Foundation
import CoreLocation
import Combine

class LocationManager: NSObject, ObservableObject {
    private let locationManager = CLLocationManager()
    
    @Published var location: CLLocation?
    @Published var authorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var isAuthorized: Bool = false
    @Published var isRequestingPermission: Bool = false
    
    override init() {
        super.init()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyBest
        locationManager.distanceFilter = 10 // 10 metre değişimde güncelle
        // Foreground-only konum: Background Location mode yoksa `allowsBackgroundLocationUpdates = true`
        // uygulama açılışında NSException'e sebep olabilir.
        locationManager.pausesLocationUpdatesAutomatically = true
        // Background Location mode yoksa `allowsBackgroundLocationUpdates = true` yapmak fatal error verdirir.
        locationManager.allowsBackgroundLocationUpdates = false
        if #available(iOS 11.0, *) {
            locationManager.showsBackgroundLocationIndicator = false
        }
        
        print("🔧 LocationManager başlatıldı")
        
        // Mevcut izin durumunu al
        authorizationStatus = locationManager.authorizationStatus
        updateAuthorizationStatus()
        
        print("📍 Başlangıç izin durumu: \(authorizationStatus.rawValue)")
    }
    
    func requestLocationPermission() {
        print("📍 LocationManager: Konum izni isteniyor...")
        print("📍 Mevcut izin durumu: \(locationManager.authorizationStatus.rawValue)")
        
        let currentStatus = locationManager.authorizationStatus
        
        switch currentStatus {
        case .notDetermined:
            print("📍 İzin belirlenmemiş, requestWhenInUseAuthorization çağrılıyor...")
            isRequestingPermission = true
            
            // Ana thread'de çağır
            DispatchQueue.main.async { [weak self] in
                self?.locationManager.requestWhenInUseAuthorization()
            }
            
        case .authorizedWhenInUse, .authorizedAlways:
            print("✅ İzin zaten verilmiş, konum güncellemeleri başlatılıyor...")
            startUpdatingLocation()
            
            // Anlık konum iste
            locationManager.requestLocation()
            
        case .denied, .restricted:
            print("❌ İzin reddedilmiş veya kısıtlanmış - kullanıcıyı ayarlara yönlendir")
            
        @unknown default:
            print("❓ Bilinmeyen izin durumu")
        }
    }
    
    func startUpdatingLocation() {
        print("▶️ LocationManager: Konum güncellemeleri başlatıldı")
        locationManager.startUpdatingLocation()
    }
    
    func stopUpdatingLocation() {
        print("⏸️ LocationManager: Konum güncellemeleri durduruldu")
        locationManager.stopUpdatingLocation()
    }
    
    private func checkAuthorizationStatus() {
        authorizationStatus = locationManager.authorizationStatus
        print("🔍 LocationManager: İzin durumu kontrol ediliyor: \(authorizationStatus.rawValue)")
        updateAuthorizationStatus()
    }
    
    private func updateAuthorizationStatus() {
        switch authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            print("✅ LocationManager: Konum izni verildi")
            isAuthorized = true
            startUpdatingLocation()
        case .denied, .restricted:
            print("❌ LocationManager: Konum izni reddedildi")
            isAuthorized = false
            stopUpdatingLocation()
        case .notDetermined:
            print("⏳ LocationManager: Konum izni henüz belirlenmedi")
            isAuthorized = false
        @unknown default:
            print("❓ LocationManager: Bilinmeyen izin durumu")
            isAuthorized = false
        }
    }
}

// MARK: - CLLocationManagerDelegate
extension LocationManager: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        print("📍 LocationManager: Konum güncellendi - Lat: \(location.coordinate.latitude), Lon: \(location.coordinate.longitude)")
        self.location = location
    }
    
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        print("❌ LocationManager: Konum hatası - \(error.localizedDescription)")
    }
    
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let newStatus = manager.authorizationStatus
        print("🔄 LocationManager: İzin durumu değişti -> \(newStatus.rawValue)")
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            
            self.authorizationStatus = newStatus
            self.isRequestingPermission = false
            self.updateAuthorizationStatus()
            
            // İzin verildiyse hemen konum al
            switch newStatus {
            case .authorizedWhenInUse, .authorizedAlways:
                print("✅ Konum izni verildi! Konum alınıyor...")
                self.startUpdatingLocation()
                self.locationManager.requestLocation()
                
            case .denied:
                print("❌ Konum izni reddedildi")
                self.stopUpdatingLocation()
                
            case .restricted:
                print("⚠️ Konum erişimi kısıtlanmış")
                self.stopUpdatingLocation()
                
            case .notDetermined:
                print("⏳ Konum izni henüz belirlenmedi")
                
            @unknown default:
                print("❓ Bilinmeyen izin durumu")
            }
        }
    }
}

