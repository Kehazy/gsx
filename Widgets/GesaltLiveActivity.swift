import ActivityKit
import SwiftUI
import WidgetKit

/// Live Activity système : c'est ELLE qui apparaît dans la vraie Dynamic Island
/// et sur l'écran verrouillé quand GESALT X passe en arrière-plan.
struct GesaltLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: GesaltActivityAttributes.self) { context in
            LockScreenActivityView(state: context.state)
                .activityBackgroundTint(Color.black.opacity(0.72))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            let state = context.state
            let tint = state.kind.tint
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    ActivityIcon(kind: state.kind, size: 44)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if state.kind != .music {
                        ActivityTimeText(state: state)
                            .font(.system(size: 30, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(tint)
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: 130, alignment: .trailing)
                            .padding(.trailing, 4)
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 1) {
                        Text(state.title)
                            .font(.system(size: 15, weight: .semibold))
                            .lineLimit(1)
                        Text(state.subtitle)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ActivityProgress(state: state)
                        .padding(.horizontal, 8)
                        .padding(.top, 6)
                }
            } compactLeading: {
                Image(systemName: state.kind.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(tint)
            } compactTrailing: {
                if state.kind == .music {
                    Image(systemName: state.isPaused ? "pause.fill" : "waveform")
                        .foregroundStyle(tint)
                } else {
                    ActivityTimeText(state: state)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(tint)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 48)
                }
            } minimal: {
                Image(systemName: state.kind.symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
            }
            .keylineTint(tint)
        }
    }
}

// MARK: - Vues

private struct ActivityIcon: View {
    let kind: GXActivityKind
    var size: CGFloat

    var body: some View {
        Image(systemName: kind.symbol)
            .font(.system(size: size * 0.42, weight: .semibold))
            .foregroundStyle(kind.tint)
            .frame(width: size, height: size)
            .background(kind.tint.opacity(0.2), in: Circle())
    }
}

/// Temps qui défile tout seul (le système l'anime sans mise à jour de l'app).
private struct ActivityTimeText: View {
    let state: GesaltActivityAttributes.ContentState

    var body: some View {
        if let frozen = state.pausedValue {
            Text(GXFormat.clock(frozen, roundUp: state.kind == .timer))
        } else {
            switch state.kind {
            case .timer:
                Text(timerInterval: state.safeRange, countsDown: true)
            case .stopwatch, .music:
                Text(state.start, style: .timer)
            }
        }
    }
}

private struct ActivityProgress: View {
    let state: GesaltActivityAttributes.ContentState

    var body: some View {
        switch state.kind {
        case .stopwatch:
            EmptyView()
        case .timer, .music:
            if let frozen = state.pausedValue, state.total > 0 {
                let value = state.kind == .timer ? state.total - frozen : frozen
                ProgressView(value: min(max(value, 0), state.total), total: state.total)
                    .tint(state.kind.tint)
            } else if state.total > 0 {
                ProgressView(timerInterval: state.safeRange, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .tint(state.kind.tint)
            }
        }
    }
}

private struct LockScreenActivityView: View {
    let state: GesaltActivityAttributes.ContentState

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 12) {
                ActivityIcon(kind: state.kind, size: 42)
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.title)
                        .font(.system(size: 16, weight: .semibold))
                        .lineLimit(1)
                    Text(state.subtitle)
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.65))
                        .lineLimit(1)
                }
                Spacer()
                if state.kind != .music {
                    ActivityTimeText(state: state)
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(state.kind.tint)
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: 150, alignment: .trailing)
                }
            }
            if state.kind != .stopwatch {
                ActivityProgress(state: state)
            }
        }
        .foregroundStyle(.white)
        .padding(16)
    }
}
