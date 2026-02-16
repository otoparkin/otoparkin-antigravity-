import SwiftUI

struct AppSettingsView: View {
    @Environment(\.dismiss) var dismiss
    @State private var notificationsEnabled = true
    @State private var locationEnabled = true
    @State private var darkModeEnabled = false
    @State private var biometricEnabled = false
    
    var body: some View {
        NavigationView {
            List {
                // Bildirim Ayarları
                Section {
                    Toggle(isOn: $notificationsEnabled) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.red.opacity(0.1))
                                    .frame(width: 32, height: 32)
                                Image(systemName: "bell.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.red)
                            }
                            Text("Bildirimler")
                                .font(.system(size: 15))
                        }
                    }
                    .tint(.brandOrange)
                    
                    Toggle(isOn: $locationEnabled) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.blue.opacity(0.1))
                                    .frame(width: 32, height: 32)
                                Image(systemName: "location.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.blue)
                            }
                            Text("Konum Servisleri")
                                .font(.system(size: 15))
                        }
                    }
                    .tint(.brandOrange)
                } header: {
                    Text("İzinler")
                }
                
                // Görünüm Ayarları
                Section {
                    Toggle(isOn: $darkModeEnabled) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.purple.opacity(0.1))
                                    .frame(width: 32, height: 32)
                                Image(systemName: "moon.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.purple)
                            }
                            Text("Karanlık Mod")
                                .font(.system(size: 15))
                        }
                    }
                    .tint(.brandOrange)
                } header: {
                    Text("Görünüm")
                }
                
                // Güvenlik
                Section {
                    Toggle(isOn: $biometricEnabled) {
                        HStack(spacing: 12) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.green.opacity(0.1))
                                    .frame(width: 32, height: 32)
                                Image(systemName: "faceid")
                                    .font(.system(size: 14))
                                    .foregroundColor(.green)
                            }
                            Text("Face ID / Touch ID")
                                .font(.system(size: 15))
                        }
                    }
                    .tint(.brandOrange)
                } header: {
                    Text("Güvenlik")
                }
                
                // Uygulama Bilgileri
                Section {
                    HStack {
                        Text("Versiyon")
                            .font(.system(size: 15))
                        Spacer()
                        Text("1.0.0")
                            .font(.system(size: 15))
                            .foregroundColor(.gray)
                    }
                    
                    HStack {
                        Text("Build")
                            .font(.system(size: 15))
                        Spacer()
                        Text("1")
                            .font(.system(size: 15))
                            .foregroundColor(.gray)
                    }
                } header: {
                    Text("Uygulama")
                }
                
                // Yasal
                Section {
                    NavigationLink(destination: KVKKView()) {
                        Text("Gizlilik Politikası")
                            .font(.system(size: 15))
                    }
                    
                    NavigationLink(destination: KVKKView()) {
                        Text("Kullanım Koşulları")
                            .font(.system(size: 15))
                    }
                } header: {
                    Text("Yasal")
                }
            }
            .navigationTitle("Uygulama Ayarları")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Kapat") {
                        dismiss()
                    }
                    .foregroundColor(.brandOrange)
                }
            }
        }
    }
}

