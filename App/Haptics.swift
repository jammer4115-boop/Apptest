import UIKit

enum Haptics {
    private static let generator = UIImpactFeedbackGenerator(style: .medium)

    static func prepare() {
        generator.prepare()
    }

    /// Subtle tap feedback (used only in Photo mode).
    static func tap() {
        generator.impactOccurred(intensity: 0.7)
        generator.prepare()
    }
}
