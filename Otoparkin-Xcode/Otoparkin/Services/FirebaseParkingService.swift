import Foundation
import CoreLocation

class FirebaseParkingService {
    static let shared = FirebaseParkingService()

    private init() {}

    func fetchParkings() async -> Result<[ParkingLot], Error> {
        guard let url = URL(string: "\(FirebaseConfig.firestoreURL)/parkings?key=\(FirebaseConfig.apiKey)") else {
            return .failure(NSError(domain: "FirebaseParkingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"]))
        }
        
        print("🔄 Fetching parkings from: \(url)")

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 30.0 // 30 saniye timeout

        do {
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                let error = NSError(domain: "FirebaseParkingService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
                print("❌ Invalid response: \(error)")
                return .failure(error)
            }

            print("📡 Firebase Parkings Response Status: \(httpResponse.statusCode)")

            guard httpResponse.statusCode == 200 else {
                if let errorString = String(data: data, encoding: .utf8) {
                    print("❌ Firebase Error Response: \(errorString)")
                }
                let error = NSError(domain: "FirebaseParkingService", code: httpResponse.statusCode, userInfo: [NSLocalizedDescriptionKey: "HTTP \(httpResponse.statusCode)"])
                return .failure(error)
            }

            let jsonResponse = try JSONSerialization.jsonObject(with: data) as? [String: Any]

            guard let documents = jsonResponse?["documents"] as? [[String: Any]] else {
                print("⚠️ No documents found in response or invalid format")
                print("📦 Response: \(String(describing: jsonResponse))")
                return .success([])
            }

            var parkings: [ParkingLot] = []

            for document in documents {
                if let fields = document["fields"] as? [String: Any],
                   let name = (fields["name"] as? [String: Any])?["stringValue"] as? String,
                   let latStr = (fields["latitude"] as? [String: Any])?["doubleValue"],
                   let lngStr = (fields["longitude"] as? [String: Any])?["doubleValue"],
                   let docName = document["name"] as? String {
                    
                    // Capacity - integerValue string veya int olabilir
                    var capacity = 50 // default
                    if let capacityDict = fields["capacity"] as? [String: Any] {
                        if let capStr = capacityDict["integerValue"] as? String, let cap = Int(capStr) {
                            capacity = cap
                        } else if let cap = capacityDict["integerValue"] as? Int {
                            capacity = cap
                        }
                    }

                    // Extract ID from document name (format: projects/.../documents/parkings/ID)
                    let id = docName.components(separatedBy: "/").last ?? UUID().uuidString

                    let latitude: Double
                    let longitude: Double

                    if let lat = latStr as? Double {
                        latitude = lat
                    } else if let latString = latStr as? String, let lat = Double(latString) {
                        latitude = lat
                    } else {
                        continue
                    }

                    if let lng = lngStr as? Double {
                        longitude = lng
                    } else if let lngString = lngStr as? String, let lng = Double(lngString) {
                        longitude = lng
                    } else {
                        continue
                    }

                    let address = (fields["address"] as? [String: Any])?["stringValue"] as? String ?? ""

                    // pricePerHour veya hourlyPrice olabilir
                    var pricePerHour = 0.0
                    
                    // Önce pricePerHour dene
                    if let priceDict = fields["pricePerHour"] as? [String: Any] {
                        if let price = priceDict["doubleValue"] as? Double {
                            pricePerHour = price
                        } else if let priceString = priceDict["doubleValue"] as? String, let price = Double(priceString) {
                            pricePerHour = price
                        } else if let priceInt = priceDict["integerValue"] as? String, let price = Double(priceInt) {
                            pricePerHour = price
                        }
                    }
                    
                    // hourlyPrice dene (Admin panel bu isimle gönderiyor)
                    if pricePerHour == 0, let priceDict = fields["hourlyPrice"] as? [String: Any] {
                        if let price = priceDict["doubleValue"] as? Double {
                            pricePerHour = price
                        } else if let priceString = priceDict["doubleValue"] as? String, let price = Double(priceString) {
                            pricePerHour = price
                        } else if let priceInt = priceDict["integerValue"] as? String, let price = Double(priceInt) {
                            pricePerHour = price
                        }
                    }

                    // Extract features
                    var features: [String: Bool] = [:]
                    if let featuresMap = fields["features"] as? [String: Any],
                       let mapValue = featuresMap["mapValue"] as? [String: Any],
                       let fieldsMap = mapValue["fields"] as? [String: Any] {
                        for (key, value) in fieldsMap {
                            if let boolDict = value as? [String: Any],
                               let boolValue = boolDict["booleanValue"] as? Bool {
                                features[key] = boolValue
                            }
                        }
                    }
                    
                    // Extract images array
                    var images: [String] = []
                    if let imagesDict = fields["images"] as? [String: Any],
                       let arrayValue = imagesDict["arrayValue"] as? [String: Any],
                       let values = arrayValue["values"] as? [[String: Any]] {
                        for value in values {
                            if let imageUrl = value["stringValue"] as? String, !imageUrl.isEmpty {
                                images.append(imageUrl)
                            }
                        }
                    }
                    
                    // Extract cover image
                    let coverImage = (fields["coverImage"] as? [String: Any])?["stringValue"] as? String

                    let parking = ParkingLot(
                        id: id,
                        name: name,
                        coordinate: CLLocationCoordinate2D(latitude: latitude, longitude: longitude),
                        capacity: capacity,
                        availableSpots: Int.random(in: 0...capacity),
                        pricePerHour: pricePerHour,
                        address: address,
                        features: features,
                        images: images,
                        coverImage: coverImage,
                        isIndoor: features["indoor"] ?? false,
                        hasWash: features["wash"] ?? false,
                        hasCharging: features["charging"] ?? false,
                        hasToilet: features["toilet"] ?? false,
                        hasCamera: features["camera"] ?? false,
                        hasDisabled: features["disabled"] ?? false
                    )

                    parkings.append(parking)
                }
            }

            print("✅ Successfully fetched \(parkings.count) parkings from Firebase")
            return .success(parkings)

        } catch {
            print("❌ Firebase Parking Fetch Error: \(error.localizedDescription)")
            if let nsError = error as NSError? {
                print("   Domain: \(nsError.domain)")
                print("   Code: \(nsError.code)")
                print("   UserInfo: \(nsError.userInfo)")
            }
            return .failure(error)
        }
    }
}
