import SwiftUI

/// A convincing iOS lock-screen disguise. The wallpaper is static; the clock,
/// date, and battery (including charging) are live and synced to the phone.
/// There is no passcode field and no flashlight/camera buttons — the only way
/// out is the three-finger triple-tap handled by the parent.
struct FakeLockScreenView: View {
    var body: some View {
        ZStack(alignment: .top) {
            Image("LockWallpaper")
                .resizable()
                .scaledToFill()
                .ignoresSafeArea()

            LinearGradient(colors: [.black.opacity(0.35), .clear],
                           startPoint: .top, endPoint: .center)
                .frame(height: 240)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                LiveStatusBar(showIsland: true)

                clockBlock
                    .padding(.top, 30)

                Spacer()
            }
            .ignoresSafeArea(edges: .top)   // align the status bar with the real top
        }
        .onAppear { Battery.enableMonitoring() }
    }

    private var clockBlock: some View {
        TimelineView(.everyMinute) { ctx in
            VStack(spacing: 4) {
                Text(Clock.dateString(ctx.date))
                    .font(.system(size: 20, weight: .semibold))
                Text(Clock.timeString(ctx.date))
                    .font(.system(size: 96, weight: .heavy))
            }
            .foregroundColor(.white)
            .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
        }
    }
}
