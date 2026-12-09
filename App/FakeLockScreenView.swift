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

            // Slight darkening at the very top for status-bar legibility
            LinearGradient(colors: [.black.opacity(0.35), .clear],
                           startPoint: .top, endPoint: .center)
                .frame(height: 220)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                statusRow
                    .padding(.top, 14)

                clockBlock
                    .padding(.top, 34)

                Spacer()
            }
        }
        .onAppear { Battery.enableMonitoring() }
    }

    private var statusRow: some View {
        ZStack {
            LiveStatusBar()
            // Dynamic Island with a lock glyph
            Capsule()
                .fill(Color.black)
                .frame(width: 126, height: 36)
                .overlay(
                    Image(systemName: "lock.fill")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                )
        }
    }

    private var clockBlock: some View {
        TimelineView(.everyMinute) { ctx in
            VStack(spacing: 2) {
                Text(Clock.dateString(ctx.date))
                    .font(.system(size: 18, weight: .semibold))
                Text(Clock.timeString(ctx.date))
                    .font(.system(size: 86, weight: .heavy))
            }
            .foregroundColor(.white)
            .shadow(color: .black.opacity(0.35), radius: 8, y: 2)
        }
    }
}
