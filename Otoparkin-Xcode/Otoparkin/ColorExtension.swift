import SwiftUI

extension Color {
    static var brandOrange: Color {
        let theme = UserDefaults.standard.string(forKey: "selected_theme") ?? "Otomatik"
        if theme == "Koyu" {
            return Color(hex: "1A237E") // Lacivert
        }
        return Color(hex: "E94E1B") // Turuncu
    }
    
    static var brandWhite: Color {
        let theme = UserDefaults.standard.string(forKey: "selected_theme") ?? "Otomatik"
        if theme == "Koyu" {
            return Color(hex: "000000") // Siyah
        }
        return .white
    }
    
    static var brandBackground: Color {
        let theme = UserDefaults.standard.string(forKey: "selected_theme") ?? "Otomatik"
        if theme == "Koyu" {
            return Color(hex: "121212") // Koyu Gri
        }
        return Color(hex: "f8f6f6") // Standart açık arka plan
    }
    
    static var brandText: Color {
        let theme = UserDefaults.standard.string(forKey: "selected_theme") ?? "Otomatik"
        if theme == "Koyu" {
            return .white
        }
        return .primary
    }
    
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 3: // RGB (12-bit)
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4) & 0xF * 17, (int & 0xF) * 17)
        case 6: // RGB (24-bit)
            (a, r, g, b) = (255, int >> 16, (int >> 8) & 0xFF, int & 0xFF)
        case 8: // ARGB (32-bit)
            (a, r, g, b) = (int >> 24, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (1, 1, 1, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue:  Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}
