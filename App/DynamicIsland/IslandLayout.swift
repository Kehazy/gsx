import SwiftUI

/// Dimensions de l'île, calquées sur l'île matérielle (126 × 37 pt).
enum IslandLayout {
    static let idle = CGSize(width: 126, height: 37)
    static let compactWidth: CGFloat = 252
    static let bubbleSize: CGFloat = 37
    static let bubbleSpacing: CGFloat = 7

    static func size(for content: IslandController.Content?,
                     presentation: IslandController.Presentation?,
                     expandedWidth: CGFloat) -> CGSize {
        guard let content, let presentation else { return idle }
        switch presentation {
        case .compact:
            return CGSize(width: compactWidth, height: 37)
        case .intermediate:
            if case .assistant = content {
                return CGSize(width: expandedWidth, height: 100)
            }
            return CGSize(width: expandedWidth, height: 84)
        case .expanded:
            switch content {
            case .activity(.music): return CGSize(width: expandedWidth, height: 212)
            case .activeCall: return CGSize(width: expandedWidth, height: 150)
            default: return CGSize(width: expandedWidth, height: 146)
            }
        }
    }

    static func cornerRadius(for size: CGSize, presentation: IslandController.Presentation?) -> CGFloat {
        presentation == .expanded ? 46 : size.height / 2
    }

    static func key(_ content: IslandController.Content?, _ presentation: IslandController.Presentation?) -> String {
        guard let content, let presentation else { return "idle" }
        return "\(content.key)-\(presentation)"
    }
}
