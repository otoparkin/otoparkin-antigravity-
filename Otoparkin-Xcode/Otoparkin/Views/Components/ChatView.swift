import SwiftUI
import UIKit

struct ChatView: View {
    @Binding var isPresented: Bool
    @State private var messages: [AIMessage] = [
        AIMessage(text: "Merhaba! Ben OtoZeka. Size en yakın veya en ucuz otoparkı bulmanıza nasıl yardımcı olabilirim?", sender: .ai)
    ]
    @State private var inputText: String = ""
    @State private var isLoading: Bool = false
    
    var body: some View {
        ZStack(alignment: .top) {
            // Background
            Color(hex: "f8f6f6").ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    // AI Avatar
                    ZStack {
                        Circle()
                            .fill(Color.brandOrange.opacity(0.1))
                            .frame(width: 40, height: 40)
                        Image(systemName: "cpu.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.brandOrange)
                    }
                    
                    Spacer()
                    
                    // Title and Status
                    VStack(spacing: 2) {
                        Text("OtoZeka Asistanı")
                            .font(.system(size: 17, weight: .bold))
                        
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 6, height: 6)
                            Text("Çevrimiçi")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(.gray)
                        }
                    }
                    
                    Spacer()
                    
                    // Close Button
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.primary)
                            .frame(width: 40, height: 40)
                            .background(Color.gray.opacity(0.1))
                            .clipShape(Circle())
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Color.white)
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                
                // Chat Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 20) {
                            // Date Separator
                            HStack {
                                Text("Bugün")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundColor(.gray)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.gray.opacity(0.1))
                                    .cornerRadius(12)
                            }
                            .padding(.top, 16)
                            
                            ForEach(messages) { message in
                                StitchMessageBubble(message: message)
                            }
                            
                            // Suggestion Chips (shown after first AI message)
                            if messages.count <= 2 {
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 8) {
                                        SuggestionChip(icon: "location.fill", text: "En yakın otopark", isPrimary: true) {
                                            sendSuggestion("En yakın otopark nerede?")
                                        }
                                        SuggestionChip(icon: nil, text: "Boş yer durumu", isPrimary: false) {
                                            sendSuggestion("Şu an boş yer var mı?")
                                        }
                                        SuggestionChip(icon: nil, text: "Fiyatlar", isPrimary: false) {
                                            sendSuggestion("Fiyatlar ne kadar?")
                                        }
                                    }
                                    .padding(.leading, 52)
                                    .padding(.trailing, 16)
                                }
                            }
                            
                            // Loading indicator
                            if isLoading {
                                HStack(spacing: 12) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.gray.opacity(0.2))
                                            .frame(width: 36, height: 36)
                                        Image(systemName: "cpu.fill")
                                            .font(.system(size: 14))
                                            .foregroundColor(.brandOrange)
                                    }
                                    
                                    HStack(spacing: 4) {
                                        ForEach(0..<3) { i in
                                            Circle()
                                                .fill(Color.gray.opacity(0.4))
                                                .frame(width: 6, height: 6)
                                        }
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 14)
                                    .background(Color(hex: "f4f1f0"))
                                    .cornerRadius(16)
                                    
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                            }
                        }
                        .padding(.bottom, 100)
                    }
                    .onChange(of: messages) { _ in
                        if let lastMessage = messages.last {
                            withAnimation {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                }
                
                Spacer()
            }
            
            // Input Area - Fixed Bottom
            VStack {
                Spacer()
                
                VStack(spacing: 8) {
                    HStack(alignment: .bottom, spacing: 8) {
                        // Voice Button
                        Button(action: {}) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 18))
                                .foregroundColor(.gray)
                                .frame(width: 40, height: 40)
                                .background(Color.gray.opacity(0.1))
                                .clipShape(Circle())
                        }
                        
                        // Text Input
                        HStack(spacing: 8) {
                            TextField("Bir şeyler sorun...", text: $inputText)
                                .font(.system(size: 15))
                                .padding(.leading, 16)
                                .padding(.vertical, 12)
                                .disabled(isLoading)
                            
                            // Send Button
                            Button(action: sendMessage) {
                                Image(systemName: "arrow.up")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(.white)
                                    .frame(width: 32, height: 32)
                                    .background(Color.brandOrange)
                                    .cornerRadius(10)
                            }
                            .disabled(inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
                            .padding(.trailing, 6)
                        }
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(24)
                    }
                    
                    Text("OtoZeka yapay zeka tarafından desteklenmektedir.")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
                .padding(.bottom, 24)
                .background(Color.white)
                .shadow(color: .black.opacity(0.05), radius: 10, x: 0, y: -4)
            }
        }
        .navigationBarHidden(true)
    }
    
    private func sendMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        
        let userMessage = AIMessage(text: text, sender: .user)
        messages.append(userMessage)
        inputText = ""
        isLoading = true
        
        Task {
            let response = await AIService.shared.sendMessage(text)
            let aiMessage = AIMessage(text: response, sender: .ai)
            await MainActor.run {
                messages.append(aiMessage)
                isLoading = false
            }
        }
    }
    
    private func sendSuggestion(_ text: String) {
        let userMessage = AIMessage(text: text, sender: .user)
        messages.append(userMessage)
        isLoading = true
        
        Task {
            let response = await AIService.shared.sendMessage(text)
            let aiMessage = AIMessage(text: response, sender: .ai)
            await MainActor.run {
                messages.append(aiMessage)
                isLoading = false
            }
        }
    }
}

// MARK: - Stitch Message Bubble
struct StitchMessageBubble: View {
    let message: AIMessage
    
    var body: some View {
        HStack(alignment: .bottom, spacing: 12) {
            if message.sender == .ai {
                // AI Avatar
                ZStack {
                    Circle()
                        .fill(Color.gray.opacity(0.1))
                        .frame(width: 36, height: 36)
                    Image(systemName: "cpu.fill")
                        .font(.system(size: 14))
                        .foregroundColor(.brandOrange)
                }
            }
            
            VStack(alignment: message.sender == .user ? .trailing : .leading, spacing: 4) {
                // Sender name and time
                HStack(spacing: 6) {
                    if message.sender == .user {
                        Text(message.timeString)
                            .font(.system(size: 10))
                            .foregroundColor(.gray)
                        Text("Ben")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.gray)
                    } else {
                        Text("OtoZeka")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.gray)
                        Text(message.timeString)
                            .font(.system(size: 10))
                            .foregroundColor(.gray)
                    }
                }
                
                // Message bubble
                Text(message.text)
                    .font(.system(size: 15))
                    .foregroundColor(message.sender == .user ? .white : .primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(
                        message.sender == .user
                        ? Color.brandOrange
                        : Color(hex: "f4f1f0")
                    )
                    .cornerRadius(16)
                    .roundedCorner(message.sender == .user ? 4 : 16, corners: message.sender == .user ? .bottomRight : .bottomLeft)
                    .shadow(color: message.sender == .user ? Color.brandOrange.opacity(0.3) : .black.opacity(0.05), radius: 4, x: 0, y: 2)
            }
            .frame(maxWidth: UIScreen.main.bounds.width * 0.75, alignment: message.sender == .user ? .trailing : .leading)
            
            if message.sender == .user {
                // User Avatar
                Circle()
                    .fill(Color.gray.opacity(0.2))
                    .frame(width: 36, height: 36)
                    .overlay(
                        Image(systemName: "person.fill")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: message.sender == .user ? .trailing : .leading)
        .padding(.horizontal, 16)
    }
}

// MARK: - Suggestion Chip
struct SuggestionChip: View {
    let icon: String?
    let text: String
    let isPrimary: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.system(size: 12))
                }
                Text(text)
                    .font(.system(size: 13, weight: .medium))
            }
            .foregroundColor(isPrimary ? .brandOrange : .gray)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Color.white)
            .cornerRadius(20)
            .overlay(
                RoundedRectangle(cornerRadius: 20)
                    .stroke(isPrimary ? Color.brandOrange.opacity(0.3) : Color.gray.opacity(0.2), lineWidth: 1)
            )
        }
    }
}

// MARK: - AIMessage Extension
extension AIMessage {
    var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: timestamp)
    }
}


