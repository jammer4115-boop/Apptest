import SwiftUI

struct CalculatorView: View {
    @EnvironmentObject var app: AppState

    @State private var display = "0"
    @State private var currentEntry = ""      // raw digits typed for the current number
    @State private var stored: Double? = nil
    @State private var pendingOp: String? = nil
    @State private var typingNew = true

    private let spacing: CGFloat = 12

    // iOS calculator palette
    private let funcColor = Color(red: 0.65, green: 0.65, blue: 0.67)
    private let opColor = Color(red: 1.0, green: 0.58, blue: 0.0)
    private let digitColor = Color(red: 0.2, green: 0.2, blue: 0.21)

    var body: some View {
        GeometryReader { geo in
            let cols = 4
            let totalSpacing = spacing * CGFloat(cols + 1)
            let btn = (geo.size.width - totalSpacing) / CGFloat(cols)

            VStack(spacing: spacing) {
                Spacer(minLength: 0)

                // Display
                HStack {
                    Spacer()
                    Text(display)
                        .font(.system(size: min(96, btn * 1.2), weight: .light))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                }
                .padding(.horizontal, spacing + 4)
                .padding(.bottom, spacing)

                // Rows
                row(["AC", "+/−", "%", "÷"], btn)
                row(["7", "8", "9", "×"], btn)
                row(["4", "5", "6", "−"], btn)
                row(["1", "2", "3", "+"], btn)
                lastRow(btn)
            }
            .padding(.horizontal, spacing)
            .padding(.bottom, spacing + 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .background(Color.black.ignoresSafeArea())
    }

    private func row(_ keys: [String], _ btn: CGFloat) -> some View {
        HStack(spacing: spacing) {
            ForEach(keys, id: \.self) { key in
                button(key, width: btn, height: btn)
            }
        }
    }

    private func lastRow(_ btn: CGFloat) -> some View {
        HStack(spacing: spacing) {
            button("0", width: btn * 2 + spacing, height: btn, wide: true)
            button(".", width: btn, height: btn)
            button("=", width: btn, height: btn)
        }
    }

    private func button(_ key: String, width: CGFloat, height: CGFloat, wide: Bool = false) -> some View {
        let (bg, fg) = colors(for: key)
        return Button {
            tap(key)
        } label: {
            ZStack {
                RoundedRectangle(cornerRadius: height / 2)
                    .fill(bg)
                HStack {
                    if wide { Spacer().frame(width: height * 0.35) }
                    Text(key)
                        .font(.system(size: height * 0.42, weight: .regular))
                        .foregroundColor(fg)
                    if wide { Spacer() }
                }
                .padding(.horizontal, wide ? height * 0.35 : 0)
                .frame(maxWidth: wide ? .infinity : nil, alignment: wide ? .leading : .center)
            }
        }
        .frame(width: width, height: height)
    }

    private func colors(for key: String) -> (Color, Color) {
        if ["÷", "×", "−", "+", "="].contains(key) {
            return (opColor, .white)
        } else if ["AC", "+/−", "%"].contains(key) {
            return (funcColor, .black)
        } else {
            return (digitColor, .white)
        }
    }

    // MARK: - Logic

    private func tap(_ key: String) {
        switch key {
        case "0", "1", "2", "3", "4", "5", "6", "7", "8", "9":
            digit(key)
        case ".":
            decimal()
        case "AC":
            clearAll()
        case "+/−":
            toggleSign()
        case "%":
            percent()
        case "+", "−", "×", "÷":
            setOp(key)
        case "=":
            equals()
        default:
            break
        }
    }

    private func digit(_ d: String) {
        if typingNew {
            currentEntry = (d == "0") ? "0" : d
            typingNew = false
        } else {
            if currentEntry == "0" { currentEntry = d }
            else if currentEntry.count < 12 { currentEntry += d }
        }
        display = currentEntry
    }

    private func decimal() {
        if typingNew { currentEntry = "0"; typingNew = false }
        if !currentEntry.contains(".") { currentEntry += "." }
        display = currentEntry
    }

    private func clearAll() {
        display = "0"; currentEntry = ""; stored = nil; pendingOp = nil; typingNew = true
    }

    private func toggleSign() {
        guard let v = Double(display) else { return }
        let n = -v
        display = format(n)
        currentEntry = display
    }

    private func percent() {
        guard let v = Double(display) else { return }
        let n = v / 100
        display = format(n)
        currentEntry = display
    }

    private func setOp(_ op: String) {
        if let s = stored, let cur = Double(display), pendingOp != nil, !typingNew {
            let r = apply(s, cur, pendingOp!)
            stored = r
            display = format(r)
        } else {
            stored = Double(display)
        }
        pendingOp = op
        typingNew = true
    }

    private func equals() {
        // Hidden unlock: typing the passcode and pressing "=" opens the app.
        if currentEntry == app.appPasscode {
            clearAll()
            withAnimation { app.route = .home }
            return
        }
        guard let op = pendingOp, let s = stored, let cur = Double(display) else { return }
        let r = apply(s, cur, op)
        display = format(r)
        currentEntry = display
        stored = nil
        pendingOp = nil
        typingNew = true
    }

    private func apply(_ a: Double, _ b: Double, _ op: String) -> Double {
        switch op {
        case "+": return a + b
        case "−": return a - b
        case "×": return a * b
        case "÷": return b == 0 ? 0 : a / b
        default: return b
        }
    }

    private func format(_ v: Double) -> String {
        if v.truncatingRemainder(dividingBy: 1) == 0 && abs(v) < 1e12 {
            return String(Int(v))
        }
        return String(format: "%g", v)
    }
}
