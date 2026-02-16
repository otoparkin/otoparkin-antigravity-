import SwiftUI
import UIKit
import MapKit

// MARK: - Rounded Corner
public struct RoundedCorner: Shape {
    public var radius: CGFloat = .infinity
    public var corners: UIRectCorner = .allCorners

    public init(radius: CGFloat = .infinity, corners: UIRectCorner = .allCorners) {
        self.radius = radius
        self.corners = corners
    }

    public func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}

public extension View {
    func roundedCorner(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

// MARK: - Cached Async Image
public struct CachedAsyncImage<Content: View, Placeholder: View>: View {
    private let url: URL?
    private let scale: CGFloat
    private let transaction: Transaction
    private let content: (Image) -> Content
    private let placeholder: () -> Placeholder
    
    public init(
        url: URL?,
        scale: CGFloat = 1.0,
        transaction: Transaction = Transaction(),
        @ViewBuilder content: @escaping (Image) -> Content,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.scale = scale
        self.transaction = transaction
        self.content = content
        self.placeholder = placeholder
    }
    
    public var body: some View {
        if let url = url {
            AsyncImage(url: url, scale: scale, transaction: transaction) { phase in
                switch phase {
                case .success(let image):
                    content(image)
                case .failure:
                    placeholder()
                case .empty:
                    placeholder()
                @unknown default:
                    placeholder()
                }
            }
        } else {
            placeholder()
        }
    }
}

// MARK: - Favorites Manager
public class FavoritesManager: ObservableObject {
    public static let shared = FavoritesManager()
    private let key = "favorite_parking_ids"
    
    @Published public var favorites: [String] = []
    
    private init() {
        self.favorites = UserDefaults.standard.stringArray(forKey: key) ?? []
    }
    
    public func getFavorites() -> [String] {
        return favorites
    }
    
    public func isFavorite(_ parkingId: String) -> Bool {
        return favorites.contains(parkingId)
    }
    
    public func toggleFavorite(_ parkingId: String) -> Bool {
        if favorites.contains(parkingId) {
            favorites.removeAll { $0 == parkingId }
            UserDefaults.standard.set(favorites, forKey: key)
            return false
        } else {
            favorites.append(parkingId)
            UserDefaults.standard.set(favorites, forKey: key)
            return true
        }
    }
}

// MARK: - Shake Effect
public struct ShakeEffect: GeometryEffect {
    public var trigger: CGFloat
    public var animatableData: CGFloat {
        get { trigger }
        set { trigger = newValue }
    }
    
    public init(trigger: CGFloat) {
        self.trigger = trigger
    }
    
    public func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 10 * sin(trigger * .pi * 2), y: 0))
    }
}

public extension View {
    func shake(trigger: Int) -> some View {
        modifier(ShakeEffect(trigger: CGFloat(trigger)))
    }
}

// MARK: - Bounce Button Style
public struct BounceButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

public extension View {
    func bounceButtonStyle() -> some View {
        buttonStyle(BounceButtonStyle())
    }
}

// MARK: - Transitions
public extension AnyTransition {
    static var smoothFade: AnyTransition {
        .asymmetric(
            insertion: .opacity.combined(with: .move(edge: .bottom)).animation(.easeInOut(duration: 0.3)),
            removal: .opacity.animation(.easeInOut(duration: 0.2))
        )
    }
}

// MARK: - Common Components (StitchPriceRow, FeatureItem, ReviewRow)

struct StitchPriceRow: View {
    let label: String
    let price: String
    var isLast: Bool = false
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(label)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                Spacer()
                Text(price)
                    .font(.system(size: 14, weight: .bold))
            }
            .padding(.vertical, 12)
            
            if !isLast {
                Divider().opacity(0.5)
            }
        }
    }
}

struct FeatureItem: View {
    let icon: String
    let label: String
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundColor(.brandOrange)
                .frame(width: 44, height: 44)
                .background(Color.brandOrange.opacity(0.1))
                .clipShape(Circle())
            
            Text(label)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(.primary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }
}

struct ReviewRow: View {
    let review: Review
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(review.userName)
                    .font(.system(size: 14, weight: .bold))
                Spacer()
                HStack(spacing: 2) {
                    ForEach(0..<5) { index in
                        Image(systemName: index < review.rating ? "star.fill" : "star")
                            .font(.system(size: 10))
                            .foregroundColor(.brandOrange)
                    }
                }
            }
            
            Text(review.comment)
                .font(.system(size: 13))
                .foregroundColor(.secondary)
            
            Text(review.createdAt.formatted(date: .abbreviated, time: .omitted))
                .font(.system(size: 11))
                .foregroundColor(.gray)
        }
        .padding(.vertical, 4)
    }
}
