import SwiftUI

/// Jetons de design GESALT S : rayons, espacements, ressorts.
enum GX {
    enum Radius {
        static let card: CGFloat = 26
        static let tile: CGFloat = 18
        static let chip: CGFloat = 14
    }

    enum Spacing {
        static let screen: CGFloat = 20
        static let stack: CGFloat = 16
    }

    /// Ressorts calibrés pour imiter les animations système.
    enum Motion {
        /// Expansion / contraction de la Dynamic Island : légère surcourse élastique.
        static let island = Animation.spring(response: 0.5, dampingFraction: 0.74, blendDuration: 0)
        /// Interactions rapides (boutons, puces).
        static let snappy = Animation.spring(response: 0.3, dampingFraction: 0.82, blendDuration: 0)
        /// Apparitions douces (cartes, voiles).
        static let soft = Animation.spring(response: 0.55, dampingFraction: 0.9, blendDuration: 0)
        /// Retour élastique après un geste.
        static let rubber = Animation.spring(response: 0.35, dampingFraction: 0.6, blendDuration: 0)
        /// Version « mouvement réduit » (accessibilité).
        static let reduced = Animation.easeInOut(duration: 0.2)
    }
}

// MARK: - Transitions

/// Flou + échelle + opacité : la transition des contenus de l'île.
struct BlurScaleModifier: ViewModifier {
    let radius: CGFloat
    let scale: CGFloat
    let opacity: Double

    func body(content: Content) -> some View {
        content
            .blur(radius: radius)
            .scaleEffect(scale)
            .opacity(opacity)
    }
}

extension AnyTransition {
    static var gxBlurScale: AnyTransition {
        .modifier(
            active: BlurScaleModifier(radius: 10, scale: 0.86, opacity: 0),
            identity: BlurScaleModifier(radius: 0, scale: 1, opacity: 1)
        )
    }

    /// Le contenu entre un peu après la forme (comme sur iOS) et sort très vite.
    static var gxIslandContent: AnyTransition {
        .asymmetric(
            insertion: .gxBlurScale.animation(GX.Motion.island.delay(0.09)),
            removal: .gxBlurScale.animation(.easeOut(duration: 0.14))
        )
    }
}
