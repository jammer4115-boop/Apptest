import SwiftUI

/// iOS-style 4-digit passcode entry.
struct PasscodeView: View {
    let correct: String
    var onSuccess: () -> Void
    var onCancel: (() -> Void)? = nil

    @State private var entry = ""
    @State private var shake = false

    private let keys: [[String]] = [
        ["1", "2", "3"],
        ["4", "5", "6"],
        ["7", "8", "9"],
        ["", "0", "⌫"]
    ]

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 40) {
                Spacer()
                Text("Enter Passcode")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)

                HStack(spacing: 22) {
                    ForEach(0..<4, id: \.self) { i in
                        Circle()
                            .strokeBorder(Color.white, lineWidth: 1.5)
                            .background(Circle().fill(i < entry.count ? Color.white : Color.clear))
                            .frame(width: 16, height: 16)
                    }
                }
                .offset(x: shake ? -10 : 0)

                keypad
                Spacer()

                if let onCancel {
                    Button("Cancel") { onCancel() }
                        .foregroundColor(.white.opacity(0.8))
                        .padding(.bottom, 20)
                }
            }
        }
    }

    private var keypad: some View {
        VStack(spacing: 18) {
            ForEach(keys, id: \.self) { row in
                HStack(spacing: 26) {
                    ForEach(row, id: \.self) { key in
                        keyButton(key)
                    }
                }
            }
        }
    }

    private func keyButton(_ key: String) -> some View {
        Group {
            if key.isEmpty {
                Color.clear.frame(width: 76, height: 76)
            } else if key == "⌫" {
                Button { backspace() } label: {
                    Image(systemName: "delete.left")
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                        .frame(width: 76, height: 76)
                }
            } else {
                Button { press(key) } label: {
                    Text(key)
                        .font(.system(size: 34, weight: .light))
                        .foregroundColor(.white)
                        .frame(width: 76, height: 76)
                        .background(Circle().fill(Color.white.opacity(0.12)))
                }
            }
        }
    }

    private func press(_ d: String) {
        guard entry.count < 4 else { return }
        entry += d
        if entry.count == 4 { check() }
    }

    private func backspace() {
        if !entry.isEmpty { entry.removeLast() }
    }

    private func check() {
        if entry == correct {
            onSuccess()
        } else {
            withAnimation(.default.repeatCount(3, autoreverses: true).speed(6)) { shake = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                shake = false
                entry = ""
            }
        }
    }
}
