import Foundation
import UIKit

public class FirebaseStorageService {
    public static let shared = FirebaseStorageService()
    
    private let storageURL = "https://firebasestorage.googleapis.com/v0/b/\(FirebaseConfig.storageBucket)/o"
    
    public func uploadProfileImage(userId: String, image: UIImage) async throws -> String {
        guard let imageData = image.jpegData(compressionQuality: 0.7) else {
            throw AuthError.custom("Resim verisi hazırlanamadı")
        }
        
        let fileName = "profile_images/\(userId).jpg"
        let encodedName = fileName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? fileName
        
        let url = URL(string: "\(storageURL)?name=\(encodedName)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("image/jpeg", forHTTPHeaderField: "Content-Type")
        request.httpBody = imageData
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
            throw AuthError.custom("Resim yükleme başarısız oldu")
        }
        
        // Firebase Storage indirme URL'si şablonu:
        // https://firebasestorage.googleapis.com/v0/b/[BUCKET]/o/[NAME]?alt=media
        let downloadURL = "\(storageURL)/\(encodedName.replacingOccurrences(of: "/", with: "%2F"))?alt=media"
        
        return downloadURL
    }
}
