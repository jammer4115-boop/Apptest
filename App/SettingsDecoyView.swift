import SwiftUI

/// A static replica of the iOS Settings app used as a front disguise. Rows are
/// inert (you can scroll but not open anything). The status-bar time and
/// battery are live. Tap the microphone in the search bar 10 times to open.
struct SettingsDecoyView: View {
    @EnvironmentObject var app: AppState
    @State private var micTaps = 0
    @State private var lastTap = Date.distantPast

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                LiveStatusBar()

                Text("Settings")
                    .font(.system(size: 30, weight: .bold))
                    .foregroundColor(.white)
                    .padding(.bottom, 10)

                ScrollView(showsIndicators: true) {
                    VStack(spacing: 22) {
                        ForEach(Array(Self.sections.enumerated()), id: \.offset) { _, section in
                            group(section)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.bottom, 100)
                }
            }

            .ignoresSafeArea(edges: .top)

            searchBar
        }
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
        .onAppear { Battery.enableMonitoring() }
    }

    // MARK: - Search bar with the hidden unlock

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundColor(.gray)
            Text("Search").foregroundColor(.gray)
            Spacer()
            Button(action: mic) {
                Image(systemName: "mic.fill")
                    .foregroundColor(.gray)
                    .frame(width: 40, height: 40)
                    .contentShape(Rectangle())
            }
        }
        .font(.system(size: 17))
        .padding(.leading, 14)
        .padding(.vertical, 6)
        .background(Color(white: 0.14), in: Capsule())
        .padding(.horizontal, 16)
        .padding(.bottom, 10)
    }

    private func mic() {
        let now = Date()
        if now.timeIntervalSince(lastTap) > 2 { micTaps = 0 }
        lastTap = now
        micTaps += 1
        if micTaps >= 10 {
            micTaps = 0
            withAnimation { app.route = .home }
        }
    }

    // MARK: - Row rendering

    private func group(_ rows: [Row]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { i, row in
                rowView(row)
                if i < rows.count - 1 {
                    Rectangle().fill(Color.white.opacity(0.08))
                        .frame(height: 0.5).padding(.leading, 56)
                }
            }
        }
        .background(Color(white: 0.11))
        .cornerRadius(12)
    }

    private func rowView(_ r: Row) -> some View {
        HStack(spacing: 12) {
            iconTile(r)
            Text(r.title).font(.system(size: 17)).foregroundColor(.white)
            Spacer()
            trailing(r.trailing)
        }
        .padding(.horizontal, 14)
        .frame(height: 46)
    }

    @ViewBuilder private func iconTile(_ r: Row) -> some View {
        RoundedRectangle(cornerRadius: 7)
            .fill(r.fill)
            .frame(width: 29, height: 29)
            .overlay(
                Image(systemName: r.icon)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundColor(.white)
            )
    }

    @ViewBuilder private func trailing(_ t: Trailing) -> some View {
        switch t {
        case .chevron:
            Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(.gray)
        case .value(let v):
            HStack(spacing: 6) {
                Text(v).foregroundColor(.gray).font(.system(size: 16))
                Image(systemName: "chevron.right").font(.system(size: 14, weight: .semibold)).foregroundColor(.gray)
            }
        case .toggle(let on):
            Capsule()
                .fill(on ? Color.green : Color(white: 0.3))
                .frame(width: 44, height: 26)
                .overlay(alignment: on ? .trailing : .leading) {
                    Circle().fill(.white).padding(2)
                }
        }
    }

    // MARK: - Data

    enum Trailing { case chevron, value(String), toggle(Bool) }

    struct Row {
        let icon: String
        let title: String
        let trailing: Trailing
        let colors: [Color]
        var fill: LinearGradient {
            LinearGradient(colors: colors.count == 1 ? [colors[0], colors[0]] : colors,
                           startPoint: .top, endPoint: .bottom)
        }
        init(_ icon: String, _ title: String, _ trailing: Trailing, _ colors: [Color]) {
            self.icon = icon; self.title = title; self.trailing = trailing; self.colors = colors
        }
    }

    static let sections: [[Row]] = [
        [
            Row("airplane", "Airplane Mode", .toggle(false), [.orange]),
            Row("wifi", "Wi-Fi", .value("Spud"), [.blue]),
            Row("dot.radiowaves.left.and.right", "Bluetooth", .value("Off"), [.blue]),
            Row("antenna.radiowaves.left.and.right", "Cellular", .chevron, [.green]),
            Row("personalhotspot", "Personal Hotspot", .value("Off"), [.green]),
            Row("battery.100", "Battery", .chevron, [.green]),
            Row("network", "VPN", .toggle(false), [.blue])
        ],
        [
            Row("gear", "General", .chevron, [Color(white: 0.5)]),
            Row("accessibility", "Accessibility", .chevron, [.blue]),
            Row("switch.2", "Action Button", .chevron, [.blue]),
            Row("sparkles", "Apple Intelligence & Siri", .chevron, [.purple, .pink, .orange]),
            Row("camera.fill", "Camera", .chevron, [Color(white: 0.5)])
        ],
        [
            Row("switch.2", "Control Center", .chevron, [Color(white: 0.5)]),
            Row("sun.max.fill", "Display & Brightness", .chevron, [.blue]),
            Row("apps.iphone", "Home Screen & App Library", .chevron, [.blue]),
            Row("magnifyingglass", "Search", .chevron, [Color(white: 0.5)]),
            Row("clock.fill", "StandBy", .chevron, [.black]),
            Row("photo.fill", "Wallpaper", .chevron, [.cyan])
        ],
        [
            Row("bell.badge.fill", "Notifications", .chevron, [.red]),
            Row("speaker.wave.3.fill", "Sounds & Haptics", .chevron, [.pink]),
            Row("moon.fill", "Focus", .chevron, [.indigo]),
            Row("hourglass", "Screen Time", .chevron, [.indigo])
        ],
        [
            Row("faceid", "Face ID & Passcode", .chevron, [.green]),
            Row("sos", "Emergency SOS", .chevron, [.red]),
            Row("hand.raised.fill", "Privacy & Security", .chevron, [.blue])
        ],
        [
            Row("gamecontroller.fill", "Game Center", .chevron, [.pink, .purple, .blue]),
            Row("icloud.fill", "iCloud", .chevron, [.blue]),
            Row("wallet.pass.fill", "Wallet & Apple Pay", .chevron, [.black])
        ],
        [
            Row("square.grid.2x2.fill", "Apps", .chevron, [.pink, .purple, .blue])
        ],
        [
            Row("hammer.fill", "Developer", .chevron, [Color(white: 0.5)])
        ]
    ]
}
