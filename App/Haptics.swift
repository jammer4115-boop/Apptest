import UIKit

enum Haptics {
    private static let generator = UIImpactFeedbackGenerator(style: .light)

    static func prepare() {
        generator.prepare()
    }

    /// Very subtle tap feedback (used only in Photo mode).
    static func subtleTap() {
        generator.impactOccurred(intensity: 0.4)
        generator.prepare()
    }
}
