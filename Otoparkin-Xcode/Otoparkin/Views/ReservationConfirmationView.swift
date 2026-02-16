import SwiftUI

struct ReservationConfirmationView: View {
    let reservation: Reservation
    let onViewReservations: () -> Void
    let onGoHome: () -> Void
    
    // Animation states
    @State private var showCheck = false
    @State private var checkScale: CGFloat = 0
    @State private var outerRingScale: CGFloat = 0.5
    @State private var outerRingOpacity: Double = 0
    @State private var pulseScale: CGFloat = 1
    @State private var contentOpacity: Double = 0
    @State private var contentOffset: CGFloat = 30
    @State private var cardOpacity: Double = 0
    @State private var cardOffset: CGFloat = 50
    @State private var buttonsOpacity: Double = 0
    @State private var buttonsOffset: CGFloat = 30
    
    var body: some View {
        ZStack {
            // Background
            Color.white.ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Success Indicator Area
                VStack(spacing: 24) {
                    Spacer()
                    
                    // Animated Check Icon
                    ZStack {
                        // Pulse Ring (outermost)
                        Circle()
                            .fill(Color.brandOrange.opacity(0.1))
                            .frame(width: 150, height: 150)
                            .scaleEffect(pulseScale)
                            .opacity(2 - pulseScale)
                        
                        // Outer Ring
                        Circle()
                            .fill(Color.brandOrange.opacity(0.15))
                            .frame(width: 120, height: 120)
                            .scaleEffect(outerRingScale)
                            .opacity(outerRingOpacity)
                        
                        // Main Circle with Check
                        ZStack {
                            Circle()
                                .fill(Color.brandOrange)
                                .frame(width: 96, height: 96)
                                .shadow(color: Color.brandOrange.opacity(0.4), radius: 20, x: 0, y: 10)
                            
                            // Animated Checkmark
                            CheckmarkShape()
                                .trim(from: 0, to: showCheck ? 1 : 0)
                                .stroke(Color.white, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                                .frame(width: 40, height: 30)
                        }
                        .scaleEffect(checkScale)
                    }
                    .padding(.bottom, 16)
                    
                    // Headline
                    VStack(spacing: 12) {
                        Text("Rezervasyonunuz\nOnaylandı!")
                            .font(.system(size: 32, weight: .heavy))
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                        
                        Text("Otopark yeriniz başarıyla ayrıldı.\nGirişte rezervasyon kodunuzu göstermeyi unutmayın.")
                            .font(.system(size: 15))
                            .foregroundColor(.gray)
                            .multilineTextAlignment(.center)
                            .lineSpacing(4)
                    }
                    .opacity(contentOpacity)
                    .offset(y: contentOffset)
                    
                    Spacer()
                }
                .frame(maxHeight: .infinity)
                
                // Reservation Details Card
                VStack(spacing: 0) {
                    ReservationDetailsCard(reservation: reservation)
                        .padding(.horizontal, 16)
                        .padding(.bottom, 20)
                        .opacity(cardOpacity)
                        .offset(y: cardOffset)
                    
                    // Action Buttons
                    VStack(spacing: 12) {
                        // Primary Button - View Reservations
                        Button(action: onViewReservations) {
                            HStack(spacing: 10) {
                                Image(systemName: "ticket.fill")
                                    .font(.system(size: 18))
                                Text("Rezervasyonlarımı Gör")
                                    .font(.system(size: 16, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 56)
                            .background(Color.brandOrange)
                            .cornerRadius(28)
                            .shadow(color: Color.brandOrange.opacity(0.35), radius: 15, x: 0, y: 8)
                        }
                        
                        // Secondary Button - Go Home
                        Button(action: onGoHome) {
                            Text("Ana Sayfaya Dön")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(.gray)
                                .frame(maxWidth: .infinity)
                                .frame(height: 48)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                    .opacity(buttonsOpacity)
                    .offset(y: buttonsOffset)
                }
            }
        }
        .onAppear {
            startAnimations()
        }
    }
    
    private func startAnimations() {
        // Stage 1: Check circle scale in (0.0s - 0.5s)
        withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) {
            checkScale = 1
        }
        
        // Stage 2: Outer ring appears (0.2s - 0.6s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                outerRingScale = 1
                outerRingOpacity = 1
            }
        }
        
        // Stage 3: Checkmark draws (0.4s - 0.9s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
            withAnimation(.easeOut(duration: 0.5)) {
                showCheck = true
            }
        }
        
        // Stage 4: Start pulse animation (0.6s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            startPulseAnimation()
        }
        
        // Stage 5: Content fades in (0.5s - 1.0s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                contentOpacity = 1
                contentOffset = 0
            }
        }
        
        // Stage 6: Card slides up (0.7s - 1.2s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.8)) {
                cardOpacity = 1
                cardOffset = 0
            }
        }
        
        // Stage 7: Buttons appear (0.9s - 1.4s)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) {
                buttonsOpacity = 1
                buttonsOffset = 0
            }
        }
        
        // Haptic feedback
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            let generator = UINotificationFeedbackGenerator()
            generator.notificationOccurred(.success)
        }
    }
    
    private func startPulseAnimation() {
        withAnimation(.easeInOut(duration: 1.5).repeatForever(autoreverses: false)) {
            pulseScale = 1.8
        }
    }
}

// MARK: - Checkmark Shape
struct CheckmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let startPoint = CGPoint(x: rect.width * 0.1, y: rect.height * 0.5)
        let midPoint = CGPoint(x: rect.width * 0.4, y: rect.height * 0.85)
        let endPoint = CGPoint(x: rect.width * 0.9, y: rect.height * 0.15)
        
        path.move(to: startPoint)
        path.addLine(to: midPoint)
        path.addLine(to: endPoint)
        
        return path
    }
}

// MARK: - Reservation Details Card
struct ReservationDetailsCard: View {
    let reservation: Reservation
    
    var body: some View {
        VStack(spacing: 0) {
            // Parking Info Header
            HStack(spacing: 14) {
                // Parking Image
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.brandOrange.opacity(0.1))
                    .frame(width: 56, height: 56)
                    .overlay(
                        Image(systemName: "parkingsign.circle.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.brandOrange)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(reservation.parkingLotName)
                        .font(.system(size: 17, weight: .bold))
                    
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 11))
                            .foregroundColor(.brandOrange)
                        Text(reservation.parkingLotAddress)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.brandOrange)
                            .lineLimit(1)
                    }
                }
                
                Spacer()
            }
            .padding(.bottom, 16)
            
            // Divider with dashed style
            Rectangle()
                .fill(Color.gray.opacity(0.2))
                .frame(height: 1)
                .overlay(
                    HStack(spacing: 6) {
                        ForEach(0..<20, id: \.self) { _ in
                            Circle()
                                .fill(Color(hex: "f8f6f6"))
                                .frame(width: 8, height: 8)
                        }
                    }
                )
                .padding(.bottom, 16)
            
            // Details Grid
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    // Reservation Number
                    VStack(alignment: .leading, spacing: 4) {
                        Text("REZERVASYON NO")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.gray)
                            .tracking(1)
                        Text("#REZ-\(String(reservation.id.prefix(4)).uppercased())")
                            .font(.system(size: 15, weight: .bold, design: .monospaced))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    // Vehicle Plate
                    VStack(alignment: .leading, spacing: 4) {
                        Text("PLAKA")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.gray)
                            .tracking(1)
                        Text(reservation.vehiclePlate ?? "-")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                
                // Date & Time
                VStack(alignment: .leading, spacing: 4) {
                    Text("TARİH & SAAT")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.gray)
                        .tracking(1)
                    
                    HStack(spacing: 6) {
                        Image(systemName: "calendar")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                        Text("\(reservation.formattedStartDate) - \(reservation.formattedEndTime)")
                            .font(.system(size: 15, weight: .bold))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                
                // Duration & Price
                HStack(spacing: 16) {
                    // Duration
                    VStack(alignment: .leading, spacing: 4) {
                        Text("SÜRE")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.gray)
                            .tracking(1)
                        Text("\(reservation.totalHours) saat")
                            .font(.system(size: 15, weight: .bold))
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    
                    // Total Price
                    VStack(alignment: .leading, spacing: 4) {
                        Text("TOPLAM TUTAR")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.gray)
                            .tracking(1)
                        Text("₺\(String(format: "%.2f", reservation.totalPrice))")
                            .font(.system(size: 15, weight: .bold))
                            .foregroundColor(.brandOrange)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        .padding(20)
        .background(Color(hex: "f8f6f6"))
        .cornerRadius(20)
        .overlay(
            RoundedRectangle(cornerRadius: 20)
                .stroke(Color.gray.opacity(0.1), lineWidth: 1)
        )
    }
}

// MARK: - Preview
#if DEBUG
struct ReservationConfirmationView_Previews: PreviewProvider {
    static var previews: some View {
        let sampleReservation = Reservation(
            id: "ABC123",
            userId: "user1",
            parkingLotId: "park1",
            parkingLotName: "Merkez Otoparkı",
            parkingLotAddress: "Kat 2, A-14",
            startDate: Date(),
            endDate: Date().addingTimeInterval(7200),
            pricePerHour: 25,
            vehiclePlate: "34 ABC 123",
            status: .upcoming,
            createdAt: Date()
        )
        
        ReservationConfirmationView(
            reservation: sampleReservation,
            onViewReservations: {},
            onGoHome: {}
        )
    }
}
#endif
