import SwiftUI
import MapKit
import Combine

class ParkingViewModel: ObservableObject {
    @Published var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 41.0082, longitude: 28.9784), // Istanbul
        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
    )
    @Published var parkingLots: [ParkingLot] = []
    @Published var selectedParkingLot: ParkingLot?
    @Published var searchText = ""
    @Published var isLoading = false

    // Haritayı sadece ilk yüklemede taşı, sonraki yenilemelerde taşıma
    private var hasInitiallyLoaded = false

    private var cancellables = Set<AnyCancellable>()

    init() {
        // Debounce search text to avoid too many requests
        $searchText
            .debounce(for: .milliseconds(500), scheduler: RunLoop.main)
            .removeDuplicates()
            .sink { [weak self] text in
                if !text.isEmpty {
                    self?.searchParking(query: text)
                }
            }
            .store(in: &cancellables)

        // Firebase'i init'de çağırmıyoruz - harita yüklenince çağrılacak
    }

    @MainActor
    func loadParkingsFromFirebase() async {
        isLoading = true
        let result = await FirebaseParkingService.shared.fetchParkings()

        switch result {
        case .success(let parkings):
            self.parkingLots = parkings
            print("Loaded \(parkings.count) parkings from Firebase")

            // Haritayı sadece İLK yüklemede taşı, sonraki yenilemelerde taşıma
            if !hasInitiallyLoaded, let firstParking = parkings.first {
                hasInitiallyLoaded = true
                withAnimation {
                    self.region = MKCoordinateRegion(
                        center: firstParking.coordinate,
                        span: MKCoordinateSpan(latitudeDelta: 0.05, longitudeDelta: 0.05)
                    )
                }
            }

        case .failure(let error):
            print("Failed to load parkings from Firebase: \(error.localizedDescription)")
            // Fallback to MKLocalSearch
            if !hasInitiallyLoaded {
            searchParking()
            }
        }

        isLoading = false
    }

    func searchParking(query: String? = nil) {
        // If query is provided, search both Firebase and MKLocalSearch
        if let query = query {
            // Search in existing parkings first
            let filtered = parkingLots.filter { parking in
                parking.name.localizedCaseInsensitiveContains(query) ||
                parking.address.localizedCaseInsensitiveContains(query)
            }

            if !filtered.isEmpty {
                self.parkingLots = filtered
                if let firstResult = filtered.first {
                    withAnimation {
                        self.region = MKCoordinateRegion(
                            center: firstResult.coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                        )
                    }
                }
                return
            }
        }

        // Fallback to MKLocalSearch
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = query ?? "Otopark"
        request.region = region

        let search = MKLocalSearch(request: request)
        search.start { [weak self] response, error in
            guard let self = self, let response = response else {
                print("Search error: \(error?.localizedDescription ?? "Unknown error")")
                return
            }

            DispatchQueue.main.async {
                self.parkingLots = response.mapItems.map { ParkingLot(mapItem: $0) }

                // If a specific query was made, move the map to the first result
                if let firstItem = response.mapItems.first, query != nil {
                    withAnimation {
                        self.region = MKCoordinateRegion(
                            center: firstItem.placemark.coordinate,
                            span: MKCoordinateSpan(latitudeDelta: 0.02, longitudeDelta: 0.02)
                        )
                    }
                }
            }
        }
    }
}
