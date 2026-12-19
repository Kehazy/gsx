import SwiftUI

// MARK: - Carte

struct GXCard<Content: View>: View {
    var title: String
    var symbol: String
    var tint: Color
    var badge: String? = nil
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.system(.headline, design: .default))
                Spacer(minLength: 8)
                if let badge {
                    GXBadge(text: badge)
                }
            }
            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .gxGlass(cornerRadius: GX.Radius.card)
    }
}

// MARK: - Badge « simulation » / « démo »

/// Signale clairement qu'un élément est simulé.
struct GXBadge: View {
    var text: String

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .bold))
            .tracking(0.6)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(.quaternary, in: Capsule())
    }
}

// MARK: - Styles de boutons

/// Enfoncement élastique commun à tous les boutons.
struct GXPressStyle: ButtonStyle {
    var scale: CGFloat = 0.94

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? scale : 1)
            .opacity(configuration.isPressed ? 0.85 : 1)
            .animation(GX.Motion.snappy, value: configuration.isPressed)
    }
}

/// Puce translucide teintée (préréglages du minuteur…).
struct GXChipStyle: ButtonStyle {
    var tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 15, weight: .semibold, design: .rounded))
            .foregroundStyle(tint)
            .padding(.horizontal, 14)
            .frame(height: 38)
            .frame(maxWidth: .infinity)
            .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: GX.Radius.chip, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(GX.Motion.snappy, value: configuration.isPressed)
    }
}

/// Bouton rond façon Horloge iOS.
struct GXCircleButton: View {
    var symbol: String
    var tint: Color
    var size: CGFloat = 52
    var accessibilityLabel: String
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap(.light)
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: size * 0.36, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: size, height: size)
                .background(tint.opacity(0.18), in: Circle())
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(GXPressStyle(scale: 0.9))
        .accessibilityLabel(accessibilityLabel)
    }
}

// MARK: - Pochette générée (lecteur de démonstration)

struct DemoArtwork: View {
    var colors: [Color]
    var size: CGFloat
    var cornerRadius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .overlay(
                Image(systemName: "waveform")
                    .font(.system(size: size * 0.42, weight: .bold))
                    .foregroundStyle(.white.opacity(0.85))
            )
            .frame(width: size, height: size)
    }
}

// MARK: - Barres audio animées

struct Waveform: View {
    var isPlaying: Bool
    var color: Color
    var height: CGFloat = 16
    var barCount: Int = 4

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: !isPlaying)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .center, spacing: 2.5) {
                ForEach(0..<barCount, id: \.self) { i in
                    let speed = 2.2 + Double(i) * 0.45
                    let level = isPlaying ? 0.3 + 0.7 * abs(sin(t * speed + Double(i) * 1.3)) : 0.2
                    Capsule()
                        .fill(color)
                        .frame(width: 3, height: max(3, height * level))
                }
            }
            .frame(height: height)
        }
        .accessibilityHidden(true)
    }
}
