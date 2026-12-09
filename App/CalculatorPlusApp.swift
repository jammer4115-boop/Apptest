import SwiftUI

@main
struct CalculatorPlusApp: App {
    @StateObject private var app = AppState()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(app)
                .preferredColorScheme(.dark)
                .statusBarHidden(true)
        }
        .onChange(of: scenePhase) { _, phase in
            // Re-lock to the front disguise when fully backgrounded. While in
            // locked camera the capture view manages its own background handling
            // (so Control Center / partial swipes don't drop recording).
            if phase == .background, app.route != .lockedCamera {
                app.relock()
            }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var app: AppState

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            switch app.route {
            case .entry:
                EntryGateView()
            case .home:
                HomeView()
            case .lockedCamera:
                LockedCameraView()
            }
        }
        .onAppear { Battery.enableMonitoring() }
    }
}
