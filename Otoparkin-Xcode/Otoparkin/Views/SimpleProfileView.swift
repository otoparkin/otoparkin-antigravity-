import SwiftUI

struct SimpleProfileView: View {
    @EnvironmentObject var authService: FirebaseAuthService
    @State private var showEditProfile = false
    @State private var showVehicles = false
    @State private var showSettings = false
    
    var body: some View {
        NavigationView {
            List {
                Section {
                    HStack(spacing: 15) {
                        Image(systemName: "person.circle.fill")
                            .resizable()
                            .frame(width: 60, height: 60)
                            .foregroundColor(.brandOrange)
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text(authService.currentUser?.fullName ?? "Misafir Kullanıcı")
                                .font(.headline)
                            Text(authService.currentUser?.email ?? "")
                                .font(.subheadline)
                                .foregroundColor(.gray)
                        }
                    }
                    .padding(.vertical, 10)
                }
                
                Section {
                    NavigationLink(destination: Text("Araçlarım")) {
                        Label("Araçlarım", systemImage: "car.fill")
                    }
                    NavigationLink(destination: Text("Ödeme Yöntemlerim")) {
                        Label("Ödeme Yöntemlerim", systemImage: "creditcard.fill")
                    }
                    NavigationLink(destination: Text("Rezervasyon Geçmişi")) {
                        Label("Rezervasyon Geçmişi", systemImage: "clock.fill")
                    }
                }
                
                Section {
                    Button(action: {
                        authService.signOut()
                    }) {
                        Label("Çıkış Yap", systemImage: "arrow.right.square")
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Profil")
        }
    }
}
