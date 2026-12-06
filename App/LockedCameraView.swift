import SwiftUI
import UIKit

struct LockedCameraView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var camera = CameraManager()

    @State private var tapTimes: [Date] = []
    @State private var showPrompt = true
    @State private var ready = false

    private let quadWindow: TimeInterval = 1.2

    var body: some View {
        ZStack {
            // Static disguise
            if app.disguise == .cover {
                Image("CoverImage")
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
            } else {
                Color.black.ignoresSafeArea()
            }

            // Tap layer
            TapCatcher(onTap: handleTap)
                .ignoresSafeArea()

            // Intro prompt
            if showPrompt {
                promptCard
                    .transition(.opacity)
            }

            if camera.permissionDenied {
                deniedCard
            }
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)      // hide the home indicator
        .defersSystemGestures(on: .bottom)       // require a second swipe to go Home
        .onAppear(perform: enter)
        .onDisappear(perform: leave)
    }

    private var promptCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "hand.tap.fill").font(.system(size: 26))
            Text("Quadruple-tap anywhere to exit")
                .font(.system(size: 15, weight: .semibold))
            Text(modeHint)
                .font(.system(size: 12))
                .opacity(0.7)
        }
        .foregroundColor(.white)
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding(40)
    }

    private var deniedCard: some View {
        VStack(spacing: 8) {
            Text("Camera access is off")
                .font(.system(size: 15, weight: .semibold))
            Text("Quadruple-tap to exit, then enable Camera in iOS Settings.")
                .font(.system(size: 12)).multilineTextAlignment(.center)
        }
        .foregroundColor(.white)
        .padding(18)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
        .padding(40)
    }

    private var modeHint: String {
        switch app.mode {
        case .photo: return "Tap to take a photo"
        case .video: return "Recording — tap for an in-video photo"
        case .security: return "Recording starts when motion is detected"
        }
    }

    // MARK: - Lifecycle

    private func enter() {
        Haptics.prepare()
        UIApplication.shared.isIdleTimerDisabled = true
        camera.requestAccess { granted in
            guard granted else { return }
            camera.configure(facing: app.facing,
                             resolution: app.resolution,
                             frameRate: app.frameRate,
                             mode: app.mode)
            camera.beginLockedSession()
            ready = true
        }
        // Auto-fade the prompt.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            withAnimation(.easeOut(duration: 0.6)) { showPrompt = false }
        }
    }

    private func leave() {
        UIApplication.shared.isIdleTimerDisabled = false
        camera.endLockedSession()
    }

    // MARK: - Taps

    private func handleTap() {
        let now = Date()
        tapTimes.append(now)
        tapTimes = tapTimes.filter { now.timeIntervalSince($0) <= quadWindow }

        if tapTimes.count >= 4 {
            tapTimes.removeAll()
            exitLocked()
            return
        }

        if showPrompt {
            withAnimation(.easeOut(duration: 0.4)) { showPrompt = false }
        }

        guard ready else { return }
        switch app.mode {
        case .photo:
            camera.capturePhoto()
            Haptics.subtleTap()          // subtle haptic only in photo mode
        case .video:
            camera.grabInVideoStill()     // no haptic in video mode
        case .security:
            break                         // taps do nothing in security mode
        }
    }

    private func exitLocked() {
        camera.endLockedSession()
        withAnimation { app.route = .home }
    }
}
