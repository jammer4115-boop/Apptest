import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Screen Disguise") {
                    Picker("Disguise", selection: $app.disguise) {
                        ForEach(DisguiseType.allCases, id: \.self) { Text($0.title).tag($0) }
                    }
                    if app.disguise == .cover {
                        Image("CoverImage")
                            .resizable()
                            .scaledToFill()
                            .frame(height: 160)
                            .clipped()
                            .cornerRadius(10)
                            .listRowInsets(EdgeInsets())
                    }
                    Text("Shown over the screen while capturing. Static — it never changes.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Section("Passcodes") {
                    codeRow("Unlock code (calculator)", text: $app.appPasscode)
                    codeRow("Gallery code", text: $app.bankPasscode)
                    Text("Enter the unlock code on the calculator, then press = to open the app.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Section("Important") {
                    label("Green camera dot",
                          "iOS always shows a green dot in the status bar while the camera is on. No app can hide it.")
                    label("Exiting capture",
                          "Quadruple-tap the screen to leave capture. The Home swipe can't be fully blocked by an app — for a true lockdown use iOS Guided Access (triple-click the side button).")
                    label("No flash",
                          "The flash/torch is never used, including at night.")
                }
            }
            .navigationTitle("Settings")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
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

    private func label(_ title: String, _ body: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline.weight(.semibold))
            Text(body).font(.footnote).foregroundStyle(.secondary)
        }
    }
}
