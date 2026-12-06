import SwiftUI

/// Where the app currently is once the calculator gate has been passed.
enum Route {
    case calculator      // locked disguise front (always the cold-launch screen)
    case home            // main security screen
    case lockedCamera    // discreet capture is active
}

final class AppState: ObservableObject {
    // Navigation
    @Published var route: Route = .calculator

    // Settings (persisted)
    @Published var facing: CameraFacing { didSet { save(facing.rawValue, "facing") } }
    @Published var resolution: Resolution { didSet { save(resolution.rawValue, "resolution") } }
    @Published var frameRate: FrameRate { didSet { save(String(frameRate.rawValue), "frameRate") } }
    @Published var mode: CaptureMode { didSet { save(mode.rawValue, "mode") } }
    @Published var disguise: DisguiseType { didSet { save(disguise.rawValue, "disguise") } }

    // App passcode (the calculator unlock code) and photo-bank passcode.
    // Both default to 1738 and can be changed in Settings.
    @Published var appPasscode: String { didSet { save(appPasscode, "appPasscode") } }
    @Published var bankPasscode: String { didSet { save(bankPasscode, "bankPasscode") } }

    private let d = UserDefaults.standard

    init() {
        let dd = UserDefaults.standard
        facing = CameraFacing(rawValue: dd.string(forKey: "facing") ?? "") ?? .back
        resolution = Resolution(rawValue: dd.string(forKey: "resolution") ?? "") ?? .p1080
        frameRate = FrameRate(rawValue: Int(dd.string(forKey: "frameRate") ?? "") ?? 30) ?? .fps30
        mode = CaptureMode(rawValue: dd.string(forKey: "mode") ?? "") ?? .photo
        disguise = DisguiseType(rawValue: dd.string(forKey: "disguise") ?? "") ?? .black
        appPasscode = dd.string(forKey: "appPasscode") ?? "1738"
        bankPasscode = dd.string(forKey: "bankPasscode") ?? "1738"
    }

    private func save(_ value: String, _ key: String) {
        d.set(value, forKey: key)
    }

    /// Re-lock to the calculator. Called on cold launch and whenever the app
    /// is backgrounded, so reopening (including after a power cycle) always
    /// shows the calculator disguise.
    func relock() {
        route = .calculator
    }
}
