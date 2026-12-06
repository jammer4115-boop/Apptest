import SwiftUI
import PhotosUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            Form {
                // App icon
                Section("App Icon") {
                    Picker("Icon", selection: $app.appIcon) {
                        ForEach(AppIconChoice.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    Text("iOS shows a system alert when the icon changes — that's expected.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                // Front disguise
                Section("Front Screen (what opens first)") {
                    Picker("Entry", selection: $app.entryMode) {
                        ForEach(EntryMode.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    Text(app.entryMode == .calculator
                         ? "Opens as a calculator. Type your code then “=” to enter."
                         : "Opens as a photo. Tap with three fingers, three times, to enter.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                // Capture disguise + custom image
                Section("Capture Disguise") {
                    Picker("Disguise", selection: $app.disguise) {
                        ForEach(DisguiseType.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    coverPreview
                    PhotosPicker(selection: $pickerItem, matching: .images) {
                        Label("Choose Photo", systemImage: "photo")
                    }
                    if app.hasCustomCover {
                        Button(role: .destructive) { app.clearCustomCover() } label: {
                            Label("Reset to Default", systemImage: "arrow.uturn.backward")
                        }
                    }
                    Text("Used as the cover while capturing, and as the Photo front screen. Static — never changes.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                // Video mode
                Section("Video Mode") {
                    Toggle("Allow in-video photos", isOn: $app.videoTapPhotoEnabled)
                    Toggle("Haptic on in-video photo", isOn: $app.videoTapHaptic)
                        .disabled(!app.videoTapPhotoEnabled)
                    Text("When on, a single tap during video recording grabs a still. Turn off to disable tapping for photos while recording.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                // Gallery
                Section("Gallery") {
                    Toggle("Require passcode", isOn: $app.requireGalleryPasscode)
                    if app.requireGalleryPasscode {
                        codeRow("Gallery code", text: $app.bankPasscode)
                    }
                }

                // Passcodes
                Section("Unlock Code") {
                    codeRow("Calculator code", text: $app.appPasscode)
                    Text("Only used when the front screen is the Calculator.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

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

    @ViewBuilder private var coverPreview: some View {
        let img = app.customCoverImage()
        Group {
            if let img {
                Image(uiImage: img).resizable().scaledToFill()
            } else {
                Image("CoverImage").resizable().scaledToFill()
            }
        }
        .frame(height: 160)
        .frame(maxWidth: .infinity)
        .clipped()
        .cornerRadius(10)
        .listRowInsets(EdgeInsets())
    }

    private var controls: some View {
        Section("Controls") {
            control("Open the app",
                    "Calculator front: type the code then “=”. Photo front: three-finger triple-tap.")
            control("Start capturing",
                    "On the home screen pick Photo / Video / Security Cam, then Start Camera. The disguise appears and capture begins right away.")
            control("Take a shot",
                    "Photo mode: tap (one finger) for a photo, with a subtle haptic. Video mode: records the whole time; a tap grabs an in-video photo (no haptic). Security Cam: records automatically while motion is detected.")
            control("Exit capture",
                    "Tap with three fingers, three times. (The iOS Home swipe can't be fully blocked by an app — for a hard lockdown use Guided Access.)")
            control("Green dot & flash",
                    "iOS always shows the green camera dot while capturing — no app can hide it. The flash is never used.")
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
