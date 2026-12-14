import SwiftUI
import UIKit

/// Like GestureCatcher, but hosts scrollable SwiftUI content *underneath* the
/// tap recognizers, so the content can still scroll while one/two/three-finger
/// taps are detected (used by the functional Spotify disguise).
struct GestureContainer<Content: View>: UIViewControllerRepresentable {
    var onSingleTap: (() -> Void)? = nil
    var onRecord: (() -> Void)? = nil
    var onExit: (() -> Void)? = nil
    @ViewBuilder var content: Content

    func makeCoordinator() -> Coordinator { Coordinator(self) }

    func makeUIViewController(context: Context) -> UIViewController {
        let vc = UIViewController()
        vc.view.backgroundColor = .clear

        let host = UIHostingController(rootView: content)
        host.view.backgroundColor = .clear
        host.view.translatesAutoresizingMaskIntoConstraints = false
        vc.addChild(host)
        vc.view.addSubview(host.view)
        NSLayoutConstraint.activate([
            host.view.topAnchor.constraint(equalTo: vc.view.topAnchor),
            host.view.bottomAnchor.constraint(equalTo: vc.view.bottomAnchor),
            host.view.leadingAnchor.constraint(equalTo: vc.view.leadingAnchor),
            host.view.trailingAnchor.constraint(equalTo: vc.view.trailingAnchor)
        ])
        host.didMove(toParent: vc)
        context.coordinator.host = host

        func add(_ taps: Int, _ touches: Int, _ sel: Selector) {
            let g = UITapGestureRecognizer(target: context.coordinator, action: sel)
            g.numberOfTapsRequired = taps
            g.numberOfTouchesRequired = touches
            g.cancelsTouchesInView = false
            g.delaysTouchesBegan = false
            g.delegate = context.coordinator
            vc.view.addGestureRecognizer(g)
        }
        if onSingleTap != nil { add(1, 1, #selector(Coordinator.single)) }
        if onRecord != nil { add(2, 2, #selector(Coordinator.record)) }
        if onExit != nil { add(3, 3, #selector(Coordinator.exit)) }
        return vc
    }

    func updateUIViewController(_ uiViewController: UIViewController, context: Context) {
        context.coordinator.parent = self
        context.coordinator.host?.rootView = content
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: GestureContainer
        var host: UIHostingController<Content>?
        init(_ parent: GestureContainer) { self.parent = parent }

        @objc func single() { parent.onSingleTap?() }
        @objc func record() { parent.onRecord?() }
        @objc func exit() { parent.onExit?() }

        // Let taps coexist with the embedded scroll view's pan.
        func gestureRecognizer(_ g: UIGestureRecognizer,
                               shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
    }
}
