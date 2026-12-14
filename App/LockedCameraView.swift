import SwiftUI
import UIKit

struct LockedCameraView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var camera = CameraManager()

    @State private var showPrompt = false
    @State private var ready = false
    @State private var wasBackgrounded = false
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            if app.disguise == .spotify {
                // Scrollable disguise: taps + scroll coexist via GestureContainer.
                GestureContainer(onSingleTap: handleCapture,
                                 onRecord: app.twoFingerRecordEnabled ? handleRecordToggle : nil,
                                 onExit: exitLocked) {
                    SpotifyDisguiseView()
                }
                .ignoresSafeArea()
            } else {
                disguiseBackground
                GestureCatcher(onSingleTap: handleCapture,
                               onRecord: app.twoFingerRecordEnabled ? handleRecordToggle : nil,
                               onExit: exitLocked)
                    .ignoresSafeArea()
            }

            if showPrompt {
                promptCard.transition(.opacity)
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
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .background:
                // Full exit: stop & save. Control Center / partial swipes are
                // .inactive and are ignored, so recording survives those.
                camera.endLockedSession()
                if app.autoRecordOnOpen { wasBackgrounded = true }
                else { app.route = .entry }
            case .active:
                if wasBackgrounded { wasBackgrounded = false; armCamera() }
            default:
                break
            }
        }
    }

    @ViewBuilder private var disguiseBackground: some View {
        switch app.disguise {
        case .cover: DisguiseImageView()
        case .lockScreen: FakeLockScreenView()
        case .black: Color.black.ignoresSafeArea()
        case .spotify: Color.black.ignoresSafeArea()   // handled by the branch above
        }
    }

    private var promptCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "hand.tap.fill").font(.system(size: 26))
            Text("Tap with three fingers, three times, to exit")
                .font(.system(size: 15, weight: .semibold))
                .multilineTextAlignment(.center)
            Text(modeHint).font(.system(size: 12)).opacity(0.7)
        }
        .foregroundColor(.white)
        .padding(20)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
        .padding(40)
    }

    private var deniedCard: some View {
        VStack(spacing: 8) {
            Text("Camera access is off").font(.system(size: 15, weight: .semibold))
            Text("Three-finger triple-tap to exit, then enable Camera in iOS Settings.")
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
        case .sentry: return "Taking a photo every 0.5s"
        }
    }

    // MARK: - Lifecycle

    private func enter() {
        Haptics.prepare()
        UIApplication.shared.isIdleTimerDisabled = true

        if !app.hasSeenLockHint {
            showPrompt = true
            app.hasSeenLockHint = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.5) {
                withAnimation(.easeOut(duration: 0.6)) { showPrompt = false }
            }
        }

        camera.requestAccess { granted in
            guard granted else { return }
            armCamera()
        }
    }

    private func armCamera() {
        camera.configure(facing: app.facing,
                         resolution: app.resolution,
                         frameRate: app.frameRate,
                         mode: app.mode,
                         lens: app.backLens,
                         sentryInterval: app.sentryInterval,
                         frontWide: app.frontWideView)
        camera.beginLockedSession()
        ready = true
    }

    private func leave() {
        UIApplication.shared.isIdleTimerDisabled = false
        camera.endLockedSession()
    }

    // MARK: - Capture

    private func handleCapture() {
        guard ready else { return }
        switch app.mode {
        case .photo:
            camera.capturePhoto()
            Haptics.tap()                 // subtle haptic only in photo mode
        case .video:
            guard app.videoTapPhotoEnabled else { break }   // optional in-video photos
            camera.grabInVideoStill()
            if app.videoTapHaptic { Haptics.tap() }          // optional haptic in video mode
        case .security, .sentry:
            break                          // taps do nothing; capture is automatic
        }
    }

    private func handleRecordToggle() {
        Haptics.tap()                       // always confirm the gesture
        guard ready, app.mode == .photo || app.mode == .video else { return }
        camera.toggleManualRecording()
    }

    private func exitLocked() {
        camera.endLockedSession()
        withAnimation { app.route = .home }
    }
}
