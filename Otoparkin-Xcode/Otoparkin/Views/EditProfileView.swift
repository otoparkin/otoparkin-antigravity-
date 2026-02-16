import SwiftUI
import PhotosUI
import UIKit

struct EditProfileView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var authService: FirebaseAuthService
    
    let user: User
    
    @State private var fullName: String = ""
    @State private var email: String = ""
    @State private var phone: String = ""
    @State private var address: String = ""
    @State private var profileImage: UIImage?
    @State private var profileImageUrl: String?
    
    @State private var showImagePicker = false
    @State private var showImageSourcePicker = false
    @State private var imageSourceType: UIImagePickerController.SourceType = .photoLibrary
    @State private var showChangePassword = false
    
    @State private var showSuccess = false
    @State private var showError = false
    @State private var errorMessage = ""
    @State private var isSaving = false

    init(user: User) {
        self.user = user
        _fullName = State(initialValue: "\(user.firstName) \(user.lastName)")
        _email = State(initialValue: user.email)
        _phone = State(initialValue: user.phone)
        _address = State(initialValue: "")
        _profileImageUrl = State(initialValue: user.profileImageUrl)
    }

    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                headerView
                
                ScrollView {
                    VStack(spacing: 0) {
                        // Profile Photo Section
                        profilePhotoSection
                        
                        // Form Fields
                        formSection
                        
                        // Password Reset Button
                        passwordResetButton
                        
                        // Action Buttons
                        actionButtons
                    }
                }
            }
        }
        .confirmationDialog("Fotoğraf Seç", isPresented: $showImageSourcePicker, titleVisibility: .visible) {
            Button("Kamera") {
                imageSourceType = .camera
                showImagePicker = true
            }
            Button("Galeri") {
                imageSourceType = .photoLibrary
                showImagePicker = true
            }
            Button("İptal", role: .cancel) {}
        }
        .sheet(isPresented: $showImagePicker) {
            ImagePicker(image: $profileImage, sourceType: imageSourceType)
        }
        .sheet(isPresented: $showChangePassword) {
            ChangePasswordView(userId: user.id, userEmail: user.email)
        }
        .alert("Başarılı", isPresented: $showSuccess) {
            Button("Tamam") {
                dismiss()
            }
        } message: {
            Text("Profiliniz başarıyla güncellendi")
        }
        .alert("Hata", isPresented: $showError) {
            Button("Tamam", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
    }
    
    // MARK: - Header
    private var headerView: some View {
        ZStack {
            Color.white.opacity(0.9)
                .background(.ultraThinMaterial)

                    HStack {
                Button(action: { dismiss() }) {
                    Image(systemName: "arrow.left")
                        .font(.system(size: 20, weight: .medium))
                        .foregroundColor(.primary)
                        .frame(width: 40, height: 40)
                }
                
                Spacer()
                
                Text("Profili Düzenle")
                    .font(.system(size: 17, weight: .bold))
                    .tracking(-0.3)
                
                Spacer()
                
                Color.clear.frame(width: 40, height: 40)
            }
            .padding(.horizontal, 16)
        }
        .frame(height: 56)
        .overlay(
            Rectangle()
                .fill(Color.gray.opacity(0.1))
                .frame(height: 1),
            alignment: .bottom
        )
    }
    
    // MARK: - Profile Photo Section
    private var profilePhotoSection: some View {
        VStack(spacing: 12) {
            // Profile Photo with Edit Button
            ZStack(alignment: .bottomTrailing) {
                // Profile Image
                Button(action: { showImageSourcePicker = true }) {
                    ZStack {
                        if let image = profileImage {
                            Image(uiImage: image)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                                .frame(width: 112, height: 112)
                                .clipShape(Circle())
                        } else if let urlStr = profileImageUrl, let url = URL(string: urlStr) {
                            AsyncImage(url: url) { phase in
                                switch phase {
                                case .success(let image):
                                    image
                                        .resizable()
                                        .aspectRatio(contentMode: .fill)
                                        .frame(width: 112, height: 112)
                                        .clipShape(Circle())
                                case .failure(_), .empty:
                                    Circle()
                                        .fill(Color.brandOrange.opacity(0.15))
                                        .frame(width: 112, height: 112)
                                        .overlay(
                                            Text(user.initials)
                                                .font(.system(size: 40, weight: .bold))
                                                .foregroundColor(.brandOrange)
                                        )
                                @unknown default:
                                    EmptyView()
                                }
                            }
                        } else {
                            Circle()
                                .fill(Color.brandOrange.opacity(0.15))
                                .frame(width: 112, height: 112)
                                .overlay(
                                    Text(user.initials)
                                        .font(.system(size: 40, weight: .bold))
                                        .foregroundColor(.brandOrange)
                                )
                        }
                        
                        // Hover overlay
                        Circle()
                            .fill(Color.black.opacity(0.0))
                            .frame(width: 112, height: 112)
                    }
                }
                .overlay(
                    Circle()
                        .stroke(Color(hex: "f8f6f6"), lineWidth: 4)
                )
                .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 4)
                
                // Edit Button
                Button(action: { showImageSourcePicker = true }) {
                    ZStack {
                        Circle()
                            .fill(Color.white)
                            .frame(width: 36, height: 36)
                            .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                        
                        Image(systemName: "pencil")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.brandOrange)
                    }
                }
                .overlay(
                    Circle()
                        .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                )
            }
            
            // Change Photo Button
            Button(action: { showImageSourcePicker = true }) {
                Text("Profil Fotoğrafını Değiştir")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(.brandOrange)
            }
        }
        .padding(.vertical, 32)
    }
    
    // MARK: - Form Section
    private var formSection: some View {
        VStack(spacing: 20) {
            // Full Name
            ProfileTextField(
                label: "Ad Soyad",
                placeholder: "Adınız Soyadınız",
                text: $fullName,
                icon: "person.fill"
            )
            
            // Email
            ProfileTextField(
                label: "E-posta Adresi",
                placeholder: "ornek@email.com",
                text: $email,
                icon: "envelope.fill",
                keyboardType: .emailAddress
            )
            
            // Phone
            ProfileTextField(
                label: "Telefon Numarası",
                placeholder: "+90 555 123 45 67",
                text: $phone,
                icon: "phone.fill",
                keyboardType: .phonePad
            )
            
            // Address
            ProfileTextArea(
                label: "Adres",
                placeholder: "Adresinizi girin...",
                text: $address,
                icon: "house.fill"
            )
        }
        .padding(.horizontal, 24)
    }
    
    // MARK: - Password Reset Button
    private var passwordResetButton: some View {
        Button(action: { showChangePassword = true }) {
            HStack(spacing: 12) {
                // Icon
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(Color.white)
                        .frame(width: 44, height: 44)
                        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
                        )
                    
                    Image(systemName: "lock.rotation")
                        .font(.system(size: 18))
                        .foregroundColor(.brandOrange)
                }
                
                // Text
                VStack(alignment: .leading, spacing: 2) {
                    Text("Şifre Yenile")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(.primary)
                    
                    Text("Güvenliğiniz için şifrenizi güncelleyin")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.brandOrange.opacity(0.7))
            }
            .padding(16)
            .background(Color.brandOrange.opacity(0.05))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.brandOrange.opacity(0.15), lineWidth: 1)
            )
        }
        .buttonStyle(PlainButtonStyle())
        .padding(.horizontal, 24)
        .padding(.top, 24)
    }
    
    // MARK: - Action Buttons
    private var actionButtons: some View {
        VStack(spacing: 12) {
            // Save Button
            Button(action: saveProfile) {
                HStack(spacing: 8) {
                    if isSaving {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle(tint: .white))
                    } else {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.system(size: 18))
                        
                        Text("Kaydet")
                            .font(.system(size: 16, weight: .bold))
                    }
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(Color.brandOrange)
                .cornerRadius(16)
                .shadow(color: Color.brandOrange.opacity(0.3), radius: 12, x: 0, y: 6)
            }
            .disabled(isSaving)
            
            // Cancel Button
            Button(action: { dismiss() }) {
                Text("İptal")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.gray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.white)
                    .cornerRadius(16)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.gray.opacity(0.2), lineWidth: 1)
                    )
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 40)
        .padding(.bottom, 40)
    }
    
    // MARK: - Save Profile
    private func saveProfile() {
        // Validate
        let trimmedName = fullName.trimmingCharacters(in: .whitespaces)
        let nameParts = trimmedName.split(separator: " ")
        guard nameParts.count >= 2 else {
            errorMessage = "Lütfen ad ve soyadınızı girin"
            showError = true
            return
        }

        guard !email.isEmpty else {
            errorMessage = "E-posta adresi boş olamaz"
            showError = true
            return
        }

        isSaving = true
        
        Task {
            do {
                var uploadedUrl: String? = nil
                
                // 1. Eğer yeni bir resim seçildiyse yükle
                if let image = profileImage {
                    uploadedUrl = try await FirebaseStorageService.shared.uploadProfileImage(userId: user.id, image: image)
                }
                
                // 2. Profil bilgilerini güncelle
                let firstName = String(nameParts[0])
                let lastName = nameParts.dropFirst().joined(separator: " ")
                
                let result = await authService.updateUserProfile(
                    firstName: firstName,
                    lastName: lastName,
                    phone: phone,
                    profileImageUrl: uploadedUrl
                )
                
                await MainActor.run {
                    isSaving = false
                    
                    switch result {
                    case .success:
                        let generator = UINotificationFeedbackGenerator()
                        generator.notificationOccurred(.success)
                        showSuccess = true
                    case .failure(let error):
                        errorMessage = error.localizedDescription
                        showError = true
                    }
                }
            } catch {
                await MainActor.run {
                    isSaving = false
                    errorMessage = "Bir hata oluştu: \(error.localizedDescription)"
                    showError = true
                }
            }
        }
    }
}

// MARK: - Profile Text Field
struct ProfileTextField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let icon: String
    var keyboardType: UIKeyboardType = .default
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.gray.opacity(0.8))
                .padding(.leading, 4)
            
            HStack(spacing: 12) {
                TextField(placeholder, text: $text)
                    .font(.system(size: 16))
                    .keyboardType(keyboardType)
                    .autocapitalization(keyboardType == .emailAddress ? .none : .words)
                    .focused($isFocused)
                
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.gray.opacity(0.5))
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isFocused ? Color.white : Color.gray.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isFocused ? Color.brandOrange : Color.gray.opacity(0.15), lineWidth: isFocused ? 2 : 1)
            )
            .shadow(color: isFocused ? Color.brandOrange.opacity(0.1) : .clear, radius: 8, x: 0, y: 4)
            .animation(.easeInOut(duration: 0.2), value: isFocused)
        }
    }
}

// MARK: - Profile Text Area
struct ProfileTextArea: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    let icon: String
    
    @FocusState private var isFocused: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundColor(.gray.opacity(0.8))
                .padding(.leading, 4)
            
            ZStack(alignment: .topTrailing) {
                ZStack(alignment: .topLeading) {
                    if text.isEmpty {
                        Text(placeholder)
                            .font(.system(size: 16))
                            .foregroundColor(.gray.opacity(0.4))
                            .padding(.top, 4)
                    }
                    
                    TextEditor(text: $text)
                        .font(.system(size: 16))
                        .frame(minHeight: 80)
                        .focused($isFocused)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                }
                
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundColor(.gray.opacity(0.5))
                    .padding(.top, 4)
            }
            .padding(16)
            .background(
                RoundedRectangle(cornerRadius: 16)
                    .fill(isFocused ? Color.white : Color.gray.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(isFocused ? Color.brandOrange : Color.gray.opacity(0.15), lineWidth: isFocused ? 2 : 1)
            )
            .shadow(color: isFocused ? Color.brandOrange.opacity(0.1) : .clear, radius: 8, x: 0, y: 4)
            .animation(.easeInOut(duration: 0.2), value: isFocused)
        }
    }
}
