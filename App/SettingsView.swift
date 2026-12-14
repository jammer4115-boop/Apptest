import SwiftUI
import PhotosUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var pickerItem: PhotosPickerItem?

    private let sentryOptions: [(Double, String)] = [
        (0.5, "2 per second"), (1, "1 per second"), (2, "Every 2 seconds"),
        (5, "Every 5 seconds"), (10, "Every 10 seconds"),
        (30, "Every 30 seconds"), (60, "Every 60 seconds")
    ]

    var body: some View {
        NavigationStack {
            Form {
                cameraSection
                appIconSection
                frontScreenSection
                captureDisguiseSection
                videoModeSection
                recordingSection
                gallerySection
                unlockSection
                howModesWork
                controls
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
            .onChange(of: pickerItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self) {
                        await MainActor.run { app.setCustomCover(data) }
                    }
                }
            }
        }
    }

    // MARK: - Camera

    private var cameraSection: some View {
        Section("Camera") {
            Picker("Mode", selection: $app.mode) {
                ForEach(CaptureMode.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Text(modeDescription(app.mode)).font(.footnote).foregroundStyle(.secondary)

            if app.mode == .sentry {
                Picker("Sentry frequency", selection: $app.sentryInterval) {
                    ForEach(sentryOptions, id: \.0) { Text($0.1).tag($0.0) }
                }
            }

            Picker("Camera", selection: $app.facing) {
                ForEach(CameraFacing.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            if app.facing == .back {
                Picker("Lens", selection: $app.backLens) {
                    ForEach(BackLens.allCases, id: \.self) { Text($0.title).tag($0) }
                }
            } else {
                Toggle("Front wide view", isOn: $app.frontWideView)
                Text("Uses the widest view the single front lens supports (there's no front ultra-wide lens). Works for photo and video.")
                    .font(.footnote).foregroundStyle(.secondary)
            }
            Picker("Resolution", selection: $app.resolution) {
                ForEach(Resolution.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Picker("Frame Rate", selection: $app.frameRate) {
                ForEach(FrameRate.allCases, id: \.self) { Text($0.title).tag($0) }
            }
        }
    }

    private func modeDescription(_ m: CaptureMode) -> String {
        switch m {
        case .photo: return "Tap the screen to take a photo."
        case .video: return "Records continuously; tap for an in-video still."
        case .security: return "Records only while motion is detected."
        case .sentry: return "Snaps a single photo each interval, powering the camera on only for that moment."
        }
    }

    // MARK: - App icon

    private var appIconSection: some View {
        Section("App Icon") {
            Picker("Icon", selection: $app.appIcon) {
                ForEach(AppIconChoice.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Text("iOS shows a system alert when the icon changes — that's expected.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    // MARK: - Front screen (entry)

    private var frontScreenSection: some View {
        Section("Front Screen (what opens first)") {
            Picker("Entry", selection: $app.entryMode) {
                ForEach(EntryMode.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            Text(entryHint).font(.footnote).foregroundStyle(.secondary)
            if app.entryMode == .photo {
                coverControls   // the Photo entry uses the same image as the cover disguise
            }
        }
    }

    private var entryHint: String {
        switch app.entryMode {
        case .calculator: return "Opens as a calculator. Type your code then “=” to enter."
        case .photo: return "Opens as a photo (default: the Spotify screenshot). Three-finger triple-tap to enter."
        case .settings: return "Opens as a replica Settings screen (scroll only). Tap the microphone 10 times to enter."
        case .black: return "Opens as a plain black screen. Three-finger triple-tap to enter."
        case .spotify: return "Opens as a scrollable Spotify playlist. Three-finger triple-tap to enter."
        }
    }

    // MARK: - Capture disguise

    private var captureDisguiseSection: some View {
        Section("Capture Disguise") {
            Picker("Disguise", selection: $app.disguise) {
                ForEach(DisguiseType.allCases, id: \.self) { Text($0.title).tag($0) }
            }
            switch app.disguise {
            case .cover:
                coverControls
                Text("Shown over the screen while capturing, and as the Photo front screen. Static.")
                    .font(.footnote).foregroundStyle(.secondary)
            case .lockScreen:
                Text("A false iOS lock screen with a live clock, date and battery (shows charging when plugged in). No passcode works — exit with a three-finger triple-tap.")
                    .font(.footnote).foregroundStyle(.secondary)
            case .spotify:
                Text("A scrollable Spotify playlist with live clock and battery. You can scroll a little; nothing else works. Exit with a three-finger triple-tap.")
                    .font(.footnote).foregroundStyle(.secondary)
            case .black:
                Text("A plain black screen.").font(.footnote).foregroundStyle(.secondary)
            }
        }
    }

    // Shared image controls (cover disguise + photo entry share one image)
    @ViewBuilder private var coverControls: some View {
        coverPreview
        PhotosPicker(selection: $pickerItem, matching: .images) {
            Label("Choose Photo", systemImage: "photo")
        }
        if !app.recentCovers.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(app.recentCoverImages(), id: \.name) { item in
                        Button { app.selectCover(item.name) } label: {
                            Image(uiImage: item.image).resizable().scaledToFill()
                                .frame(width: 54, height: 54).clipped().cornerRadius(8)
                                .overlay(RoundedRectangle(cornerRadius: 8)
                                    .stroke(app.currentCover == item.name ? Color.accentColor : .clear, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.vertical, 4)
            }
        }
        if app.hasCustomCover {
            Button(role: .destructive) { app.clearCustomCover() } label: {
                Label("Reset to Default (Spotify)", systemImage: "arrow.uturn.backward")
            }
        }
    }

    @ViewBuilder private var coverPreview: some View {
        let img = app.customCoverImage()
        Group {
            if let img {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Image("CoverImage").resizable().scaledToFill()
            }
        }
        .frame(height: 160).frame(maxWidth: .infinity).clipped().cornerRadius(10)
        .listRowInsets(EdgeInsets())
    }

    // MARK: - Video / Recording / Gallery / Unlock

    private var videoModeSection: some View {
        Section("Video Mode") {
            Toggle("Allow in-video photos", isOn: $app.videoTapPhotoEnabled)
            Toggle("Haptic on in-video photo", isOn: $app.videoTapHaptic)
                .disabled(!app.videoTapPhotoEnabled)
            Text("When on, a single tap during video recording grabs a still.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var recordingSection: some View {
        Section("Recording") {
            Toggle("Auto-record on open", isOn: $app.autoRecordOnOpen)
            Toggle("Two-finger double-tap to record", isOn: $app.twoFingerRecordEnabled)
            Text("Auto-record opens straight into recording behind the disguise. Two-finger double-tap starts/stops recording (with a haptic). Recording survives Control Center and partial swipes — it ends only on a full swipe-out.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    private var gallerySection: some View {
        Section("Gallery") {
            Toggle("Require passcode", isOn: $app.requireGalleryPasscode)
            if app.requireGalleryPasscode { codeRow("Gallery code", text: $app.bankPasscode) }
        }
    }

    private var unlockSection: some View {
        Section("Unlock Code") {
            codeRow("Calculator code", text: $app.appPasscode)
            Text("Only used when the front screen is the Calculator.")
                .font(.footnote).foregroundStyle(.secondary)
        }
    }

    // MARK: - How modes work + controls

    private var howModesWork: some View {
        Section("How the modes work") {
            control("Security mode",
                    "It watches the live camera and compares each frame to the last one on a small grid of sample points. When enough of the picture changes (movement), it starts recording; when the scene stays still for about 3 seconds it stops and saves the clip. The camera stays on the whole time, so the green dot stays on.")
            control("Sentry mode",
                    "The camera stays OFF between shots. Each interval it powers the camera on, lets exposure settle for a frame or two, grabs one still, then powers the camera back off — so the green dot only blinks on briefly per shot. Set the interval under Camera.")
        }
    }

    private var controls: some View {
        Section("Controls") {
            control("Open the app",
                    "Calculator: code then “=”. Photo / Black / Spotify: three-finger triple-tap. Settings replica: mic ×10.")
            control("Take a shot",
                    "Photo mode: one-finger tap (with haptic). Video mode: tap for an in-video still. Security / Sentry: automatic.")
            control("Quick record",
                    "Two-finger double-tap in the disguise to start/stop recording (with a haptic).")
            control("Exit capture",
                    "Three fingers, three taps. (The iOS Home swipe can't be fully blocked by an app — for a hard lockdown use Guided Access.)")
            control("Green dot & flash",
                    "iOS always shows the green camera dot while the camera is on — no app can hide it. The flash is never used.")
        }
    }

    private func control(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(body).font(.footnote).foregroundStyle(.secondary)
        }
    }

    private func codeRow(_ title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
            Spacer()
            TextField("1738", text: Binding(
                get: { text.wrappedValue },
                set: { v in text.wrappedValue = String(v.filter { $0.isNumber }.prefix(4)) }
            ))
            .keyboardType(.numberPad)
            .multilineTextAlignment(.trailing)
            .frame(width: 70)
        }
    }
}
