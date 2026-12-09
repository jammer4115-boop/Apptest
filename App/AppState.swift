import SwiftUI
import UIKit

/// Where the app currently is once the front disguise has been passed.
enum Route {
    case entry           // front disguise (calculator OR photo) — the cold-launch screen
    case home            // main security screen
    case lockedCamera    // discreet capture is active
}

final class AppState: ObservableObject {
    // Navigation
    @Published var route: Route = .entry

    // Camera settings (persisted)
    @Published var facing: CameraFacing { didSet { save(facing.rawValue, "facing") } }
    @Published var resolution: Resolution { didSet { save(resolution.rawValue, "resolution") } }
    @Published var frameRate: FrameRate { didSet { save(String(frameRate.rawValue), "frameRate") } }
    @Published var mode: CaptureMode { didSet { save(mode.rawValue, "mode") } }
    @Published var disguise: DisguiseType { didSet { save(disguise.rawValue, "disguise") } }

    // Front disguise + behaviour
    @Published var entryMode: EntryMode { didSet { save(entryMode.rawValue, "entryMode") } }
    @Published var requireGalleryPasscode: Bool { didSet { d.set(requireGalleryPasscode, forKey: "reqGalleryPass") } }
    @Published var hasCustomCover: Bool { didSet { d.set(hasCustomCover, forKey: "hasCustomCover") } }
    @Published var hasSeenLockHint: Bool { didSet { d.set(hasSeenLockHint, forKey: "hasSeenLockHint") } }

    // Video-mode tap behaviour
    @Published var videoTapPhotoEnabled: Bool { didSet { d.set(videoTapPhotoEnabled, forKey: "videoTapPhoto") } }
    @Published var videoTapHaptic: Bool { didSet { d.set(videoTapHaptic, forKey: "videoTapHaptic") } }

    // Recording behaviour + lens
    @Published var autoRecordOnOpen: Bool { didSet { d.set(autoRecordOnOpen, forKey: "autoRecord") } }
    @Published var twoFingerRecordEnabled: Bool { didSet { d.set(twoFingerRecordEnabled, forKey: "twoFingerRec") } }
    @Published var backLens: BackLens { didSet { save(backLens.rawValue, "backLens") } }

    @Published var appIcon: AppIconChoice { didSet { save(appIcon.rawValue, "appIcon"); applyIcon() } }

    // Passcodes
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
        entryMode = EntryMode(rawValue: dd.string(forKey: "entryMode") ?? "") ?? .calculator
        requireGalleryPasscode = dd.object(forKey: "reqGalleryPass") as? Bool ?? true
        hasCustomCover = dd.bool(forKey: "hasCustomCover")
        hasSeenLockHint = dd.bool(forKey: "hasSeenLockHint")
        videoTapPhotoEnabled = dd.object(forKey: "videoTapPhoto") as? Bool ?? true
        videoTapHaptic = dd.bool(forKey: "videoTapHaptic")
        autoRecordOnOpen = dd.bool(forKey: "autoRecord")
        twoFingerRecordEnabled = dd.object(forKey: "twoFingerRec") as? Bool ?? true
        backLens = BackLens(rawValue: dd.string(forKey: "backLens") ?? "") ?? .wide
        appIcon = AppIconChoice(rawValue: dd.string(forKey: "appIcon") ?? "") ?? .calculator
        appPasscode = dd.string(forKey: "appPasscode") ?? "1738"
        bankPasscode = dd.string(forKey: "bankPasscode") ?? "1738"

        // Cold launch goes straight into recording when auto-record is on.
        route = autoRecordOnOpen ? .lockedCamera : .entry
    }

    private func save(_ value: String, _ key: String) { d.set(value, forKey: key) }

    func relock() { route = autoRecordOnOpen ? .lockedCamera : .entry }

    // MARK: - App icon

    func applyIcon() {
        guard UIApplication.shared.supportsAlternateIcons else { return }
        let name = appIcon.alternateName
        guard UIApplication.shared.alternateIconName != name else { return }
        UIApplication.shared.setAlternateIconName(name) { _ in }
    }

    // MARK: - Custom disguise/entry image

    var customCoverURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return docs.appendingPathComponent("custom_cover.jpg")
    }

    func customCoverImage() -> UIImage? {
        hasCustomCover ? UIImage(contentsOfFile: customCoverURL.path) : nil
    }

    func setCustomCover(_ data: Data) {
        try? data.write(to: customCoverURL)
        hasCustomCover = true
    }

    func clearCustomCover() {
        try? FileManager.default.removeItem(at: customCoverURL)
        hasCustomCover = false
    }
}
