import SwiftUI
import MapKit

struct NavigationRouteView: View {
    let parkingLot: ParkingLot
    @EnvironmentObject var locationManager: LocationManager
    @StateObject private var routeViewModel = RouteViewModel()
    @Environment(\.dismiss) var dismiss
    @State private var isNavigating = false
    @State private var showRouteOptions = false
    @State private var selectedRouteIndex = 0
    @State private var isCentered = true
    @State private var recenterTrigger = false
    @State private var zoomIn = false
    @State private var zoomOut = false
    @State private var isMuted = false
    
    var body: some View {
        ZStack(alignment: .top) {
            // Tam ekran harita
            NavigationMapView(
                parkingLot: parkingLot,
                locationManager: locationManager,
                routeViewModel: routeViewModel,
                isNavigating: isNavigating,
                selectedRouteIndex: selectedRouteIndex,
                isCentered: $isCentered,
                recenterTrigger: $recenterTrigger,
                zoomIn: $zoomIn,
                zoomOut: $zoomOut
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // ÜST KISIM - Yön Talimatı Banner
                if isNavigating, let step = routeViewModel.currentStep {
                    DirectionBannerView(
                        instruction: step.instructions,
                        distance: formatDistance(step.distance),
                        maneuverType: getManeuverType(from: step.instructions),
                        nextInstruction: routeViewModel.nextStepInstruction
                    )
                    .frame(maxWidth: .infinity)
                    .transition(.move(edge: .top).combined(with: .opacity))
                } else if !isNavigating {
                    // Üst bar
                    HStack {
                        Button(action: { dismiss() }) {
                            ZStack {
                                Circle()
                                    .fill(Color.white)
                                    .frame(width: 44, height: 44)
                                    .shadow(color: .black.opacity(0.15), radius: 4, x: 0, y: 2)
                                
                                Image(systemName: "xmark")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.primary)
                            }
                        }
                        .padding(.leading, 16)
                        .padding(.top, 50)
                        
                        Spacer()
                        
                        // Trafik bilgisi badge
                        if routeViewModel.hasTrafficInfo {
                            TrafficBadge(trafficLevel: routeViewModel.trafficLevel)
                                .padding(.top, 50)
                                .padding(.trailing, 16)
                        }
                    }
                }
                
                Spacer()
                
                // SAĞ TARAF - Kontrol Butonları
                HStack {
                    Spacer()
                    
                    VStack(spacing: 10) {
                        // ORTALA BUTONU
                        if !isCentered && isNavigating {
                            Button(action: {
                                recenterTrigger.toggle()
                                isCentered = true
                            }) {
                                ZStack {
                                    Circle()
                                        .fill(Color.white)
                                        .frame(width: 44, height: 44)
                                        .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                                    
                                    Image(systemName: "location.north.fill")
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundColor(.blue)
                                }
                            }
                            .transition(.scale.combined(with: .opacity))
                        }
                        
                        // Zoom In
                        Button(action: {
                            zoomIn.toggle()
                        }) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white)
                                    .frame(width: 36, height: 36)
                                    .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 2)
                                
                                Image(systemName: "plus")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.primary)
                            }
                        }
                        
                        // Zoom Out
                        Button(action: {
                            zoomOut.toggle()
                        }) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white)
                                    .frame(width: 36, height: 36)
                                    .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 2)
                                
                                Image(systemName: "minus")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundColor(.primary)
                            }
                        }
                        
                        // Ses açma/kapama
                        if isNavigating {
                            Button(action: {
                                isMuted.toggle()
                            }) {
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.white)
                                        .frame(width: 36, height: 36)
                                        .shadow(color: .black.opacity(0.15), radius: 3, x: 0, y: 2)
                                    
                                    Image(systemName: isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundColor(isMuted ? .gray : .primary)
                                }
                            }
                        }
                    }
                    .padding(.trailing, 12)
                    .padding(.bottom, isNavigating ? 180 : 280)
                }
                .animation(.spring(response: 0.3), value: isCentered)
                
                // ALT KISIM
                if isNavigating {
                    NavigationActiveBottomBar(
                        parkingLot: parkingLot,
                        travelTime: routeViewModel.formattedTravelTime,
                        distance: routeViewModel.formattedDistance,
                        trafficLevel: routeViewModel.trafficLevel,
                        onStop: {
                            withAnimation(.spring()) {
                                isNavigating = false
                                routeViewModel.stopNavigation()
                            }
                        }
                    )
                    .transition(.move(edge: .bottom))
                } else {
                    VStack(spacing: 0) {
                        // Rota Seçenekleri
                        if routeViewModel.alternateRoutes.count > 1 {
                            RouteOptionsView(
                                routes: routeViewModel.alternateRoutes,
                                selectedIndex: $selectedRouteIndex,
                                onSelect: { index in
                                    selectedRouteIndex = index
                                    routeViewModel.selectRoute(at: index)
                                }
                            )
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                        }
                        
                        // Başlat kartı
                        NavigationStartCard(
                            parkingLot: parkingLot,
                            route: routeViewModel.route,
                            isCalculating: routeViewModel.isCalculating,
                            hasLocation: locationManager.location != nil,
                            travelTime: routeViewModel.formattedTravelTime,
                            distance: routeViewModel.formattedDistance,
                            trafficLevel: routeViewModel.trafficLevel,
                            onStart: {
                                withAnimation(.spring()) {
                                    isNavigating = true
                                    isCentered = true
                                    routeViewModel.startNavigation()
                                }
                            },
                            onRetry: {
                                if let userLocation = locationManager.location {
                                    routeViewModel.calculateRoute(
                                        from: userLocation.coordinate,
                                        to: parkingLot.coordinate
                                    )
                                }
                            }
                        )
                    }
                    .transition(.move(edge: .bottom))
                }
            }
        }
        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: isNavigating)
        .animation(.spring(response: 0.3, dampingFraction: 0.8), value: showRouteOptions)
        .onAppear {
            if !locationManager.isAuthorized {
                locationManager.requestLocationPermission()
            }
            
            if let userLocation = locationManager.location {
                routeViewModel.calculateRoute(
                    from: userLocation.coordinate,
                    to: parkingLot.coordinate
                )
            }
        }
        .onChange(of: locationManager.location) { newLocation in
            if let location = newLocation {
                if routeViewModel.route == nil && !routeViewModel.isCalculating {
                    routeViewModel.calculateRoute(
                        from: location.coordinate,
                        to: parkingLot.coordinate
                    )
                }
                
                if isNavigating {
                    routeViewModel.updateCurrentStep(userLocation: location.coordinate)
                }
            }
        }
    }
    
    func formatDistance(_ meters: CLLocationDistance) -> String {
        if meters < 1000 {
            return "\(Int(meters)) m"
        } else {
            return String(format: "%.1f km", meters / 1000)
        }
    }
    
    func getManeuverType(from instruction: String) -> ManeuverType {
        let lower = instruction.lowercased()
        if lower.contains("sağ") || lower.contains("right") {
            if lower.contains("keskin") || lower.contains("sharp") {
                return .sharpRight
            }
            return .turnRight
        } else if lower.contains("sol") || lower.contains("left") {
            if lower.contains("keskin") || lower.contains("sharp") {
                return .sharpLeft
            }
            return .turnLeft
        } else if lower.contains("u dönüşü") || lower.contains("u-turn") {
            return .uTurn
        } else if lower.contains("varış") || lower.contains("destination") || lower.contains("arrive") {
            return .arrive
        } else if lower.contains("düz") || lower.contains("straight") || lower.contains("devam") {
            return .straight
        } else if lower.contains("çık") || lower.contains("exit") || lower.contains("ramp") {
            return .exitRight
        } else if lower.contains("katıl") || lower.contains("merge") {
            return .merge
        }
        return .straight
    }
}
