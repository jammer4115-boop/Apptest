import SwiftUI
import UIKit

enum Clock {
    static var uses24Hour: Bool {
        let fmt = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .current) ?? "h"
        return !fmt.contains("a")
    }

    /// Lock-screen style time, e.g. "10:02" (no AM/PM).
    static func timeString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = uses24Hour ? "H:mm" : "h:mm"
        return f.string(from: date)
    }

    /// Status-bar style time, e.g. "10:02".
    static func statusTime(_ date: Date) -> String { timeString(date) }

    static func dateString(_ date: Date) -> String {
        let f = DateFormatter()
        f.dateFormat = "EEEE, MMMM d"
        return f.string(from: date)
    }
}

enum Battery {
    static var level: Double {
        let l = Double(UIDevice.current.batteryLevel)
        return l < 0 ? 1.0 : l
    }
    static var charging: Bool {
        let s = UIDevice.current.batteryState
        return s == .charging || s == .full
    }
    static func enableMonitoring() {
        UIDevice.current.isBatteryMonitoringEnabled = true
    }
}

/// iOS-style status-bar battery glyph with a live level and charging state.
struct BatteryIcon: View {
    let level: Double
    let charging: Bool

    private var clamped: Double { min(max(level, 0), 1) }
    private var fillColor: Color {
        if charging { return .green }
        return clamped <= 0.2 ? .red : .white
    }

    var body: some View {
        HStack(spacing: 4) {
            Text("\(Int(clamped * 100))")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(.white)
            HStack(spacing: 1) {
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .stroke(Color.white.opacity(0.65), lineWidth: 1)
                        .frame(width: 24, height: 12)
                    RoundedRectangle(cornerRadius: 1.5)
                        .fill(fillColor)
                        .frame(width: max(2, 21 * clamped), height: 9)
                        .padding(.leading, 1.5)
                    if charging {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.black)
                            .frame(width: 24, height: 12)
                    }
                }
                RoundedRectangle(cornerRadius: 1)
                    .fill(Color.white.opacity(0.65))
                    .frame(width: 1.5, height: 4)
            }
        }
    }
}

/// Live status bar: time on the left, signal/Wi-Fi/battery on the right.
/// Re-renders every second so the clock and battery stay current.
struct LiveStatusBar: View {
    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { ctx in
            HStack {
                Text(Clock.statusTime(ctx.date))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                Spacer()
                HStack(spacing: 6) {
                    Image(systemName: "cellularbars").font(.system(size: 15))
                    Image(systemName: "wifi").font(.system(size: 15))
                    BatteryIcon(level: Battery.level, charging: Battery.charging)
                }
                .foregroundColor(.white)
            }
            .padding(.horizontal, 24)
        }
    }
}
