import SwiftUI
import UIKit

/// Transparent full-screen gesture layer.
/// - `onSingleTap`: one finger, one tap (used for capture).
/// - `onRecord`: two fingers, double tap (start/stop recording).
/// - `onExit`: three fingers tapped three times in a row (used to exit/unlock).
struct GestureCatcher: UIViewRepresentable {
    var onSingleTap: (() -> Void)? = nil
    var onRecord: (() -> Void)? = nil
    var onExit: (() -> Void)? = nil

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        v.isMultipleTouchEnabled = true

        if onSingleTap != nil {
            let single = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.single))
            single.numberOfTapsRequired = 1
            single.numberOfTouchesRequired = 1
            single.cancelsTouchesInView = false
            v.addGestureRecognizer(single)
        }

        if onRecord != nil {
            let rec = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.record))
            rec.numberOfTapsRequired = 2
            rec.numberOfTouchesRequired = 2
            rec.cancelsTouchesInView = false
            v.addGestureRecognizer(rec)
        }

        if onExit != nil {
            let exit = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.exit))
            exit.numberOfTapsRequired = 3
            exit.numberOfTouchesRequired = 3
            exit.cancelsTouchesInView = false
            v.addGestureRecognizer(exit)
        }
        return v
    }

    func updateUIView(_ uiView: UIView, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject {
        var parent: GestureCatcher
        init(_ parent: GestureCatcher) { self.parent = parent }
        @objc func single() { parent.onSingleTap?() }
        @objc func record() { parent.onRecord?() }
        @objc func exit() { parent.onExit?() }
    }
}
