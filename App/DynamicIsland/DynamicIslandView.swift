import SwiftUI

/// Reproduction in-app de la Dynamic Island.
/// Elle se superpose à l'emplacement de l'île matérielle quand l'iPhone en a une,
/// pour que l'expansion semble naître de la vraie île. Elle ne remplace pas
/// l'île système : celle-ci reçoit les Live Activities (voir LiveActivityService).
struct DynamicIslandView: View {
    @Environment(IslandController.self) private var island
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var namespace
    @State private var dragOffset: CGFloat = 0

    let availableWidth: CGFloat

    private var expandedWidth: CGFloat {
        min(availableWidth - 22, 380)
    }

    var body: some View {
        let content = island.content
        let presentation = island.presentation
        let size = IslandLayout.size(for: content, presentation: presentation, expandedWidth: expandedWidth)
        let radius = IslandLayout.cornerRadius(for: size, presentation: presentation)
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let stretch = rubberStretch

        ZStack {
            if let content, let presentation {
                IslandContentView(content: content, presentation: presentation, namespace: namespace)
                    .id(IslandLayout.key(content, presentation))
                    .transition(.gxIslandContent)
            }
        }
        .frame(width: size.width, height: size.height)
        .background(Color.black, in: shape)
        .clipShape(shape)
        .shadow(color: .black.opacity(presentation == .expanded ? 0.35 : 0), radius: 26, x: 0, y: 14)
        .overlay {
            // Halo GESALT S autour de l'île quand l'assistant est actif.
            if content == .assistant {
                IslandGlow(cornerRadius: radius)
                    .transition(.opacity)
            }
        }
        .contentShape(shape)
        .scaleEffect(x: stretch.x, y: stretch.y, anchor: .top)
        .onTapGesture { island.tap() }
        .onLongPressGesture(minimumDuration: 0.4) {
            // Maintenir l'île appuyée : appeler GESALT S (même quand elle est vide).
            island.startAssistant()
        }
        .gesture(dragGesture)
        .overlay(alignment: .trailing) {
            if let secondary = island.secondary {
                MinimalBubble(kind: secondary)
                    .offset(x: IslandLayout.bubbleSize + IslandLayout.bubbleSpacing)
                    .transition(.scale(scale: 0.2, anchor: .leading).combined(with: .opacity))
            }
        }
        // Presque invisible mais touchable quand l'île est vide :
        // un appui long à l'emplacement de l'île appelle GESALT S.
        .opacity(content == nil ? 0.001 : 1)
        .animation(reduceMotion ? GX.Motion.reduced : GX.Motion.island, value: IslandLayout.key(content, presentation))
        .animation(GX.Motion.island, value: size.height)
        .animation(GX.Motion.island, value: island.secondary)
        .animation(GX.Motion.rubber, value: dragOffset)
        .environment(\.colorScheme, .dark)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Dynamic Island de GESALT S")
    }

    // MARK: Gestes

    /// Tirer vers le bas étend l'île, pousser vers le haut la referme.
    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { value in
                dragOffset = value.translation.height
            }
            .onEnded { value in
                let dy = value.translation.height
                if dy > 24 {
                    island.expand()
                } else if dy < -16 {
                    island.collapse()
                }
                dragOffset = 0
            }
    }

    /// Étirement élastique avec résistance croissante, ancré en haut.
    private var rubberStretch: (x: CGFloat, y: CGFloat) {
        guard island.content != nil else { return (1, 1) }
        let d = dragOffset
        let resisted = d >= 0 ? pow(d, 0.72) : -pow(-d, 0.72)
        let y = 1 + max(-0.08, min(0.14, resisted / 220))
        let x = 1 + (y - 1) * 0.35
        return (x, y)
    }
}

// MARK: - Bulle secondaire (deux activités en même temps)

private struct MinimalBubble: View {
    @Environment(IslandController.self) private var island
    let kind: GXActivityKind

    var body: some View {
        Button {
            island.focus(kind)
        } label: {
            ZStack {
                Circle().fill(Color.black)
                switch kind {
                case .music:
                    DemoArtwork(colors: island.music.track.colors, size: 23, cornerRadius: 6)
                case .timer:
                    TimerRing(lineWidth: 2.6)
                        .frame(width: 22, height: 22)
                case .stopwatch:
                    Image(systemName: "stopwatch.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(GXActivityKind.stopwatch.tint)
                case .presence:
                    GesaltOrb(size: 22)
                }
            }
            .frame(width: IslandLayout.bubbleSize, height: IslandLayout.bubbleSize)
        }
        .buttonStyle(GXPressStyle(scale: 0.88))
        .accessibilityLabel("Afficher \(label)")
    }

    private var label: String {
        switch kind {
        case .music: return "la musique"
        case .timer: return "le minuteur"
        case .stopwatch: return "le chronomètre"
        case .presence: return "GESALT S"
        }
    }
}

// MARK: - Halo de l'assistant

private struct IslandGlow: View {
    let cornerRadius: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let angle = Angle.degrees(context.date.timeIntervalSinceReferenceDate * 140)
            let gradient = AngularGradient(gradient: Gradient(colors: GXBrand.orbColors), center: .center, angle: angle)
            ZStack {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(gradient, lineWidth: 6)
                    .blur(radius: 9)
                    .opacity(0.8)
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(gradient, lineWidth: 2)
            }
        }
        .allowsHitTesting(false)
    }
}
