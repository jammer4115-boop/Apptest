import SwiftUI
import UIKit

/// A transparent full-screen view that reports every single tap immediately,
/// including rapid repeats (used for capture taps and quad-tap exit detection).
struct TapCatcher: UIViewRepresentable {
    var onTap: () -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onTap: onTap) }

    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        v.isMultipleTouchEnabled = false
        let tap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handle))
        tap.numberOfTapsRequired = 1
        tap.cancelsTouchesInView = false
        v.addGestureRecognizer(tap)
        return v
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.onTap = onTap
    }

    final class Coordinator: NSObject {
        var onTap: () -> Void
        init(onTap: @escaping () -> Void) { self.onTap = onTap }
        @objc func handle() { onTap() }
    }
}
