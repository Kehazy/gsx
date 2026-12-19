import SwiftUI

/// Identité visuelle GESALT S : dégradé cyan → violet → magenta.
enum GXBrand {
    static let cyan = Color(red: 0.25, green: 0.85, blue: 1.0)
    static let violet = Color(red: 0.56, green: 0.36, blue: 1.0)
    static let magenta = Color(red: 1.0, green: 0.32, blue: 0.76)

    static let orbColors: [Color] = [cyan, violet, magenta, cyan]

    static var gradient: LinearGradient {
        LinearGradient(colors: [cyan, violet, magenta], startPoint: .leading, endPoint: .trailing)
    }
}

/// Orbe GESALT S fixe (utilisable dans la Live Activity, où les animations
/// personnalisées ne sont pas autorisées).
struct StaticGesaltOrb: View {
    var size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(AngularGradient(gradient: Gradient(colors: GXBrand.orbColors), center: .center, angle: .degrees(30)))
            Circle()
                .fill(RadialGradient(colors: [Color.white.opacity(0.85), Color.clear],
                                     center: UnitPoint(x: 0.35, y: 0.3),
                                     startRadius: 0, endRadius: size * 0.5))
                .opacity(0.55)
            Circle()
                .strokeBorder(Color.white.opacity(0.3), lineWidth: max(0.5, size * 0.03))
        }
        .frame(width: size, height: size)
    }
}
