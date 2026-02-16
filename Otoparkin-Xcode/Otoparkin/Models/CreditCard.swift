import Foundation

// MARK: - Payment Method Model
struct PaymentMethod: Identifiable, Codable, Equatable {
    let id: String
    var cardNumber: String
    var cardHolder: String
    var expiryDate: String
    var cardType: String
    var isDefault: Bool
    
    var maskedNumber: String {
        let last4 = String(cardNumber.suffix(4))
        return "**** **** **** \(last4)"
    }
    
    var cardIcon: String {
        switch cardType.lowercased() {
        case "visa": return "v.square.fill"
        case "mastercard": return "m.square.fill"
        default: return "creditcard.fill"
        }
    }
}

// MARK: - Compatibility Aliases
// Eğer projede hala CreditCard ismini bekleyen yerler varsa build hatasını önler
typealias CreditCard = PaymentMethod
typealias SavedCard = PaymentMethod
