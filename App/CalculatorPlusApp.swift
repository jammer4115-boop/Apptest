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
            // Re-lock to the calculator whenever we leave the foreground, so a
            // relaunch (or power off / on) always lands on the disguise.
            if phase == .background {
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
            case .calculator:
                CalculatorView()
            case .home:
                HomeView()
            case .lockedCamera:
                LockedCameraView()
            }
        }
    }
}
