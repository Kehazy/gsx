import SwiftUI

/// Matériau translucide : Liquid Glass sur iOS 26 (si compilé avec Xcode 26),
/// sinon matériau `.ultraThinMaterial` avec liseré et ombre douce.
struct GlassBackground: ViewModifier {
    var cornerRadius: CGFloat

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
    }

    @ViewBuilder
    func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) {
            content.glassEffect(.regular, in: shape)
        } else {
            fallback(content)
        }
        #else
        fallback(content)
        #endif
    }

    private func fallback(_ content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: shape)
            .overlay(shape.strokeBorder(Color.white.opacity(0.16), lineWidth: 0.6))
            .shadow(color: .black.opacity(0.10), radius: 20, x: 0, y: 10)
    }
}

extension View {
    func gxGlass(cornerRadius: CGFloat = GX.Radius.card) -> some View {
        modifier(GlassBackground(cornerRadius: cornerRadius))
    }
}
