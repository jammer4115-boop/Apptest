import SwiftUI

struct HomeView: View {
    @EnvironmentObject var app: AppState
    @StateObject private var store = MediaStore.shared

    @State private var showSettings = false
    @State private var showBank = false

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()

            VStack(spacing: 22) {
                header

                modeSelector

                cameraSettingsCard

                Spacer(minLength: 8)

                startCard

                bottomTiles
            }
            .padding(.horizontal, 18)
            .padding(.top, 16)
            .padding(.bottom, 24)
        }
        .sheet(isPresented: $showSettings) { SettingsView().environmentObject(app) }
        .fullScreenCover(isPresented: $showBank) { PhotoBankView().environmentObject(app) }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 8) {
                Image(systemName: "lock.shield.fill")
                    .foregroundColor(.white.opacity(0.9))
                Text("App")
                    .font(.system(size: 26, weight: .bold))
                    .foregroundColor(.white)
            }
            Spacer()
            Button { showSettings = true } label: {
                Image(systemName: "gearshape.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.white.opacity(0.8))
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.08), in: Circle())
            }
        }
    }

    private var modeSelector: some View {
        Picker("Mode", selection: $app.mode) {
            ForEach(CaptureMode.allCases, id: \.self) { Text($0.title).tag($0) }
        }
        .pickerStyle(.segmented)
    }

    private var cameraSettingsCard: some View {
        VStack(spacing: 0) {
            settingRow("Camera") {
                Picker("", selection: $app.facing) {
                    ForEach(CameraFacing.allCases, id: \.self) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
            }
            divider
            settingRow("Resolution") {
                menuPicker(selection: $app.resolution, options: Resolution.allCases) { $0.title }
            }
            divider
            settingRow("Frame Rate") {
                menuPicker(selection: $app.frameRate, options: FrameRate.allCases) { $0.title }
            }
        }
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }

    private var startCard: some View {
        Button {
            app.route = .lockedCamera
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "camera.aperture")
                    .font(.system(size: 30, weight: .regular))
                    .foregroundColor(.white)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Start Camera")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundColor(.white)
                    Text("Launch discreet capture")
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.55))
                }
                Spacer()
                Image(systemName: "arrow.right")
                    .foregroundColor(.white.opacity(0.7))
            }
            .padding(20)
            .frame(maxWidth: .infinity)
            .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private var bottomTiles: some View {
        HStack(spacing: 14) {
            // Photo bank (bottom-left photo icon)
            Button { showBank = true } label: {
                tile(icon: "photo.on.rectangle", title: "Gallery",
                     subtitle: "\(store.items.count) item\(store.items.count == 1 ? "" : "s")")
            }
            Button { showSettings = true } label: {
                tile(icon: "gearshape", title: "Settings", subtitle: "Disguise & codes")
            }
        }
    }

    // MARK: - Small helpers

    private func tile(icon: String, title: String, subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 20))
                .foregroundColor(.white.opacity(0.85))
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(.white)
            Text(subtitle)
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.5))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 16))
    }

    private func settingRow<Content: View>(_ label: String, @ViewBuilder _ trailing: () -> Content) -> some View {
        HStack {
            Text(label).foregroundColor(.white).font(.system(size: 16))
            Spacer()
            trailing()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    private var divider: some View {
        Rectangle().fill(Color.white.opacity(0.08)).frame(height: 1).padding(.leading, 16)
    }

    private func menuPicker<T: Hashable>(selection: Binding<T>, options: [T], label: @escaping (T) -> String) -> some View {
        Menu {
            ForEach(options, id: \.self) { opt in
                Button { selection.wrappedValue = opt } label: {
                    if selection.wrappedValue == opt { Label(label(opt), systemImage: "checkmark") }
                    else { Text(label(opt)) }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Text(label(selection.wrappedValue)).foregroundColor(.white.opacity(0.9))
                Image(systemName: "chevron.up.chevron.down").font(.system(size: 11)).foregroundColor(.white.opacity(0.5))
            }
        }
    }
}
