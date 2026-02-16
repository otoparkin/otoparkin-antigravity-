import Foundation

class AIService {
    static let shared = AIService()
    
    private let parkingKeywords = [
        "park", "otopark", "araba", "araç", "vehicle", "car", "fiyat", "price", "yer", "location", "nerede", "where", "uygulama", "app", "otozeka", "ücret", "boş", "dolu"
    ]
    
    func sendMessage(_ text: String) async -> String {
        // Simulate network delay
        try? await Task.sleep(nanoseconds: 1_000_000_000)
        
        let lowerText = text.lowercased(with: Locale(identifier: "tr_TR"))
        let isRelated = parkingKeywords.contains { lowerText.contains($0) }
        
        if !isRelated {
            return "Üzgünüm, sadece otopark, araçlar ve uygulama ile ilgili soruları cevaplayabilirim."
        }
        
        // Simple keyword-based responses
        if lowerText.contains("fiyat") || lowerText.contains("price") || lowerText.contains("ücret") {
            return "Otopark ücretlerimiz saatlik 20 TL'den başlamaktadır. Günlük kullanımda indirim uygulanır."
        }
        
        if lowerText.contains("nerede") || lowerText.contains("location") || lowerText.contains("yer") {
            return "Size en yakın otopark alanlarını harita üzerinden görüntüleyebilirsiniz."
        }
        
        if (lowerText.contains("nasıl") && (lowerText.contains("kullan") || lowerText.contains("çalış"))) {
            return "Uygulamamız üzerinden haritadan boş yer seçip rezervasyon yapabilirsiniz. Girişte QR kodu okutmanız yeterlidir."
        }
        
        if lowerText.contains("merhaba") || lowerText.contains("selam") {
             return "Merhaba! Ben Otozeka. Size nasıl yardımcı olabilirim?"
        }

        return "Bu konu hakkında size yardımcı olabilirim. Lütfen otopark veya araçlarla ilgili daha spesifik bir soru sorun."
    }
}
