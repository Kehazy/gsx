import SwiftUI

/// Orbe GESALT S animé : rotation du dégradé, respiration, réaction à la voix.
struct GesaltOrb: View {
    var size: CGFloat
    /// Niveau sonore 0…1 (gonfle l'orbe quand on parle).
    var level: Double = 0
    var active: Bool = true

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: !active)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let pulse = 1 + 0.05 * sin(t * 2.4) + 0.22 * level
            ZStack {
                Circle()
                    .fill(AngularGradient(gradient: Gradient(colors: GXBrand.orbColors),
                                          center: .center,
                                          angle: .degrees(t * 90)))
                    .blur(radius: size * 0.1)
                Circle()
                    .fill(AngularGradient(gradient: Gradient(colors: Array(GXBrand.orbColors.reversed())),
                                          center: .center,
                                          angle: .degrees(-t * 60)))
                    .blur(radius: size * 0.18)
                    .opacity(0.55)
                    .scaleEffect(0.7)
                Circle()
                    .fill(RadialGradient(colors: [Color.white.opacity(0.9), Color.clear],
                                         center: UnitPoint(x: 0.35, y: 0.3),
                                         startRadius: 0, endRadius: size * 0.45))
                    .opacity(0.55)
            }
            .frame(width: size, height: size)
            .clipShape(Circle())
            .overlay(Circle().strokeBorder(Color.white.opacity(0.25), lineWidth: max(0.5, size * 0.02)))
            .scaleEffect(pulse)
            .shadow(color: GXBrand.violet.opacity(0.55), radius: size * 0.22 * (0.6 + level))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Bouton principal aux couleurs GESALT S.
struct GXBrandButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .semibold))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(GXBrand.gradient, in: Capsule())
            .shadow(color: GXBrand.violet.opacity(0.35), radius: 14, y: 6)
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(GX.Motion.snappy, value: configuration.isPressed)
    }
}
