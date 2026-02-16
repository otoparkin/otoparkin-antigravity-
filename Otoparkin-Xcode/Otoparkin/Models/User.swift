import Foundation

struct User: Identifiable, Codable {
    var id: String
    var firstName: String
    var lastName: String
    var birthDate: Date
    var email: String
    var phone: String
    var profileImageUrl: String?
    var createdAt: Date
    
    init(
        id: String = UUID().uuidString,
        firstName: String,
        lastName: String,
        birthDate: Date = Date(),
        email: String,
        phone: String,
        profileImageUrl: String? = nil,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.firstName = firstName
        self.lastName = lastName
        self.birthDate = birthDate
        self.email = email
        self.phone = phone
        self.profileImageUrl = profileImageUrl
        self.createdAt = createdAt
    }
    
    // Tam isim
    var fullName: String {
        return "\(firstName) \(lastName)"
    }
    
    // Baş harfler (avatar için)
    var initials: String {
        let firstInitial = firstName.prefix(1).uppercased()
        let lastInitial = lastName.prefix(1).uppercased()
        return "\(firstInitial)\(lastInitial)"
    }
}

// MARK: - Auth Error
enum AuthError: Error, LocalizedError {
    case invalidCredentials
    case emailAlreadyExists
    case weakPassword
    case networkError
    case userNotFound
    case tokenExpired
    case emptyFields
    case invalidEmail
    case invalidPhone
    case passwordMismatch
    case custom(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidCredentials:
            return "E-posta veya şifre hatalı"
        case .emailAlreadyExists:
            return "Bu e-posta adresi zaten kullanımda"
        case .weakPassword:
            return "Şifre çok zayıf. En az 6 karakter olmalıdır"
        case .networkError:
            return "Bağlantı hatası. İnternet bağlantınızı kontrol edin"
        case .userNotFound:
            return "Kullanıcı bulunamadı"
        case .tokenExpired:
            return "Oturum süresi doldu. Lütfen tekrar giriş yapın"
        case .emptyFields:
            return "Lütfen tüm alanları doldurun"
        case .invalidEmail:
            return "Geçersiz e-posta adresi"
        case .invalidPhone:
            return "Geçersiz telefon numarası"
        case .passwordMismatch:
            return "Şifreler eşleşmiyor"
        case .custom(let message):
            return message
        }
    }
}

