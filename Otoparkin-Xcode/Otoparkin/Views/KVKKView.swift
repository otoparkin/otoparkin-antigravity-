import SwiftUI

struct KVKKView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    // Logo ve Başlık
                    VStack(alignment: .leading, spacing: 12) {
                        Image(systemName: "shield.lefthalf.filled")
                            .font(.system(size: 44))
                            .foregroundColor(.brandOrange)
                        
                        Text("Gizlilik Politikası ve Kullanım Koşulları")
                            .font(.system(size: 24, weight: .bold))
                        
                        Text("Son Güncelleme: 22 Aralık 2025")
                            .font(.system(size: 13))
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 8)
                    
                    Text("Otoparkin olarak, kişisel verilerinizin güvenliği ve gizliliği bizim için en üst önceliktir. Bu metin, hizmetlerimizi kullanırken verilerinizin nasıl toplandığı, kullanıldığı ve korunduğu hakkında sizi bilgilendirme amacı taşımaktadır.")
                        .font(.system(size: 15))
                        .foregroundColor(.secondary)
                        .lineSpacing(4)
                    
                    Divider()
                    
                    // Bölümler
                    SectionView(
                        title: "1. Veri Sorumlusu",
                        content: "6698 sayılı Kişisel Verilerin Korunması Kanunu ('KVKK') uyarınca, kişisel verileriniz veri sorumlusu olarak Otoparkin tarafından aşağıda açıklanan kapsamda işlenebilecektir."
                    )
                    
                    SectionView(
                        title: "2. Hangi Verileri Topluyoruz?",
                        content: "Hizmet kalitemizi artırmak için şu verileri topluyoruz:\n• Kimlik Bilgileri: Ad, soyad.\n• İletişim Bilgileri: E-posta, telefon numarası.\n• Araç Bilgileri: Plaka numarası.\n• Konum Bilgileri: Size en yakın otoparkı bulabilmek için anlık konum verisi.\n• İşlem Bilgileri: Rezervasyon geçmişi ve ödeme detayları."
                    )
                    
                    SectionView(
                        title: "3. Veri İşleme Amaçlarımız",
                        content: "Verileriniz; rezervasyon işlemlerinin yönetilmesi, ödemelerin güvenli şekilde gerçekleştirilmesi, müşteri destek hizmetlerinin sağlanması ve yasal yükümlülüklerin yerine getirilmesi amacıyla işlenir."
                    )
                    
                    SectionView(
                        title: "4. Üçüncü Taraflarla Paylaşım",
                        content: "Kişisel verileriniz, yalnızca hizmetin ifası için gerekli olan iş ortaklarımızla (ödeme sistemleri, otopark işletmecileri) ve yasal mercilerin talebi halinde ilgili kurumlarla paylaşılır. Verileriniz asla reklam amaçlı üçüncü taraflara satılmaz."
                    )
                    
                    SectionView(
                        title: "5. Kullanıcı Haklarınız",
                        content: "KVKK uyarınca; verilerinizin işlenip işlenmediğini öğrenme, yanlış işlenen verilerin düzeltilmesini talep etme ve verilerinizin silinmesini isteme hakkına sahipsiniz. Talepleriniz için destek@otoparkin.com adresinden bize ulaşabilirsiniz."
                    )
                    
                    SectionView(
                        title: "6. Çerezler ve Takip Teknolojileri",
                        content: "Uygulama deneyiminizi iyileştirmek için teknik çerezler kullanmaktayız. Bu çerezler oturum yönetimi ve uygulama güvenliği için gereklidir."
                    )
                    
                    // Onay butonu
                    Button(action: {
                        dismiss()
                    }) {
                        Text("Anladım ve Kabul Ediyorum")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(Color.brandOrange)
                            .cornerRadius(12)
                            .shadow(color: Color.brandOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .padding(.vertical, 20)
                }
                .padding(24)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray.opacity(0.5))
                            .font(.system(size: 24))
                    }
                }
            }
        }
    }
}

// KVKK Bölüm Component
struct SectionView: View {
    let title: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.primary)
            
            Text(content)
                .font(.system(size: 14))
                .foregroundColor(.secondary)
                .lineSpacing(4)
        }
    }
}








