import SwiftUI
import UIKit

struct HelpCenterView: View {
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    
    let faqs = [
        FAQ(icon: "calendar.badge.clock", question: "Nasıl rezervasyon yaparım?"),
        FAQ(icon: "creditcard", question: "Otopark ücretleri nedir?"),
        FAQ(icon: "qrcode.viewfinder", question: "QR kodum çalışmıyor"),
        FAQ(icon: "person.crop.circle.badge.xmark", question: "Üyeliğimi nasıl iptal ederim?"),
        FAQ(icon: "car.fill", question: "Aracımı nasıl eklerim?"),
        FAQ(icon: "clock.arrow.circlepath", question: "Rezervasyonumu nasıl iptal ederim?")
    ]
    
    var body: some View {
        ZStack {
            Color(hex: "f8f6f6")
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundColor(.primary)
                            .frame(width: 48, height: 48)
                    }
                    
                    Spacer()
                    
                    Text("Yardım Merkezi")
                        .font(.system(size: 18, weight: .bold))
                    
                    Spacer()
                    
                    Color.clear
                        .frame(width: 48, height: 48)
                }
                .padding(.horizontal, 8)
                .background(Color.white)
                
                ScrollView {
                    VStack(spacing: 0) {
                        // Arama Çubuğu
                        HStack(spacing: 12) {
                            Image(systemName: "magnifyingglass")
                                .font(.system(size: 20))
                                .foregroundColor(Color(hex: "886c63"))
                            
                            TextField("Bir sorunuz mu var? Arayın...", text: $searchText)
                                .font(.system(size: 16))
                        }
                        .padding(14)
                        .background(Color(hex: "f4f1f0"))
                        .cornerRadius(25)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 16)
                        .background(Color.white)
                        
                        // Destek Seçenekleri
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Destek Seçenekleri")
                                .font(.system(size: 20, weight: .bold))
                                .padding(.horizontal, 16)
                                .padding(.top, 16)
                            
                            HStack(spacing: 12) {
                                SupportOptionCard(
                                    icon: "headphones",
                                    title: "Canlı Destek",
                                    action: { openLiveChat() }
                                )
                                
                                SupportOptionCard(
                                    icon: "envelope.fill",
                                    title: "Bize Yazın",
                                    action: { openEmail() }
                                )
                            }
                            .padding(.horizontal, 16)
                        }
                        
                        // SSS
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Sıkça Sorulan Sorular")
                                .font(.system(size: 20, weight: .bold))
                                .padding(.horizontal, 16)
                                .padding(.top, 24)
                            
                            VStack(spacing: 12) {
                                ForEach(filteredFAQs) { faq in
                                    FAQRow(faq: faq)
                                }
                            }
                            .padding(.horizontal, 16)
                        }
                        
                        // İletişim Bilgileri
                        VStack(alignment: .leading, spacing: 12) {
                            Text("İletişim Bilgileri")
                                .font(.system(size: 20, weight: .bold))
                                .padding(.horizontal, 16)
                                .padding(.top, 24)
                            
                            VStack(spacing: 0) {
                                ContactInfoRow(icon: "globe", label: "Web Sitesi", value: "www.otoparkin.com")
                                
                                Divider()
                                    .padding(.horizontal, 16)
                                
                                ContactInfoRow(icon: "phone.fill", label: "Telefon", value: "+90 262 111 11 11")
                                
                                Divider()
                                    .padding(.horizontal, 16)
                                
                                ContactInfoRow(icon: "envelope.fill", label: "E-posta", value: "destek@otoparkin.com")
                            }
                            .background(Color.white)
                            .cornerRadius(16)
                            .shadow(color: .black.opacity(0.03), radius: 8, x: 0, y: 2)
                            .padding(.horizontal, 16)
                        }
                        
                        // Versiyon
                        Text("Versiyon v1.1")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(.gray)
                            .padding(.top, 24)
                            .padding(.bottom, 40)
                    }
                }
            }
        }
    }
    
    var filteredFAQs: [FAQ] {
        if searchText.isEmpty {
            return faqs
        }
        return faqs.filter { $0.question.localizedCaseInsensitiveContains(searchText) }
    }
    
    private func openLiveChat() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        // Canlı destek açılabilir
    }
    
    private func openEmail() {
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        
        if let url = URL(string: "mailto:destek@otoparkin.com") {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - FAQ Model
struct FAQ: Identifiable {
    let id = UUID()
    let icon: String
    let question: String
}

// MARK: - Support Option Card
struct SupportOptionCard: View {
    let icon: String
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 12) {
                ZStack {
                    Circle()
                        .fill(Color.brandOrange.opacity(0.1))
                        .frame(width: 48, height: 48)
                    
                    Image(systemName: icon)
                        .font(.system(size: 22))
                        .foregroundColor(.brandOrange)
                }
                
                Text(title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.primary)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(Color.white)
            .cornerRadius(16)
            .shadow(color: .black.opacity(0.04), radius: 8, x: 0, y: 2)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
        }
    }
}

// MARK: - FAQ Row
struct FAQRow: View {
    let faq: FAQ
    @State private var isExpanded = false
    
    var body: some View {
        Button(action: {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                isExpanded.toggle()
            }
        }) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.brandOrange.opacity(0.1))
                            .frame(width: 32, height: 32)
                        
                        Image(systemName: faq.icon)
                            .font(.system(size: 14))
                            .foregroundColor(.brandOrange)
                    }
                    
                    Text(faq.question)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.primary)
                        .multilineTextAlignment(.leading)
                    
                    Spacer()
                    
                    Image(systemName: isExpanded ? "chevron.up" : "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.gray)
                }
                .padding(16)
                
                if isExpanded {
                    Text("Bu sorunun cevabı için lütfen canlı destek ile iletişime geçin veya bize e-posta gönderin.")
                        .font(.system(size: 14))
                        .foregroundColor(.gray)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                }
            }
            .background(Color.white)
            .cornerRadius(12)
            .shadow(color: .black.opacity(0.03), radius: 6, x: 0, y: 2)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.gray.opacity(0.1), lineWidth: 1)
            )
        }
    }
}

// MARK: - Contact Info Row
struct ContactInfoRow: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 32, height: 32)
                
                Image(systemName: icon)
                    .font(.system(size: 14))
                    .foregroundColor(.brandOrange)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
                
                Text(value)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.primary)
            }
            
            Spacer()
        }
        .padding(16)
    }
}
