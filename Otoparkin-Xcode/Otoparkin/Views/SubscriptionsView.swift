import SwiftUI

struct SubscriptionsView: View {
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        ZStack {
            Color(hex: "f8f6f6").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: { dismiss() }) {
                        Image(systemName: "arrow.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color.white)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                    }
                    
                    Spacer()
                    
                    Text("Aboneliklerim")
                        .font(.system(size: 17, weight: .bold))
                    
                    Spacer()
                    
                    Color.clear.frame(width: 40, height: 40)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                .padding(.bottom, 12)
                
                Spacer()
                
                // Coming Soon Content
                VStack(spacing: 24) {
                    ZStack {
                        Circle()
                            .fill(Color.brandOrange.opacity(0.1))
                            .frame(width: 120, height: 120)
                        
                        Image(systemName: "star.bubble.fill")
                            .font(.system(size: 50))
                            .foregroundColor(.brandOrange)
                            .shadow(color: Color.brandOrange.opacity(0.3), radius: 10, x: 0, y: 5)
                    }
                    
                    VStack(spacing: 12) {
                        Text("Abonelik Sistemi Yakında!")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.primary)
                        
                        Text("Size özel avantajlı abonelik paketleri ve kampayalar üzerinde çalışıyoruz. Çok yakında burada olacağız!")
                            .font(.system(size: 16))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    
                    Button(action: { dismiss() }) {
                        Text("Ana Sayfaya Dön")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(.white)
                            .padding(.horizontal, 32)
                            .padding(.vertical, 14)
                            .background(Color.brandOrange)
                            .cornerRadius(12)
                            .shadow(color: Color.brandOrange.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .padding(.top, 8)
                }
                
                Spacer()
                Spacer()
            }
        }
    }
}
