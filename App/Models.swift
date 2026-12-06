import Foundation
import AVFoundation

// MARK: - Camera configuration enums

enum CameraFacing: String, CaseIterable, Codable {
    case back, front

    var title: String { self == .back ? "Back" : "Front" }

    var devicePosition: AVCaptureDevice.Position {
        self == .back ? .back : .front
    }
}

enum Resolution: String, CaseIterable, Codable {
    case p720, p1080, uhd4k

    var title: String {
        switch self {
        case .p720: return "720p"
        case .p1080: return "1080p"
        case .uhd4k: return "4K"
        }
    }

    var preset: AVCaptureSession.Preset {
        switch self {
        case .p720: return .hd1280x720
        case .p1080: return .hd1920x1080
        case .uhd4k: return .hd4K3840x2160
        }
    }

    // Approx pixel dimensions (portrait) used for AVAssetWriter.
    var portraitSize: CGSize {
        switch self {
        case .p720: return CGSize(width: 720, height: 1280)
        case .p1080: return CGSize(width: 1080, height: 1920)
        case .uhd4k: return CGSize(width: 2160, height: 3840)
        }
    }
}

enum FrameRate: Int, CaseIterable, Codable {
    case fps30 = 30
    case fps60 = 60

    var title: String { "\(rawValue) fps" }
}

enum CaptureMode: String, CaseIterable, Codable {
    case photo, video, security

    var title: String {
        switch self {
        case .photo: return "Photo"
        case .video: return "Video"
        case .security: return "Security Cam"
        }
    }
}

enum DisguiseType: String, CaseIterable, Codable {
    case black, cover

    var title: String {
        switch self {
        case .black: return "Black Screen"
        case .cover: return "Cover Image"
        }
    }
}

enum EntryMode: String, CaseIterable, Codable {
    case calculator, photo

    var title: String { self == .calculator ? "Calculator" : "Photo" }
}

enum AppIconChoice: String, CaseIterable, Codable {
    case calculator, iosCalculator, spotify

    var title: String {
        switch self {
        case .calculator: return "Calculator"
        case .iosCalculator: return "Calculator (iOS)"
        case .spotify: return "Spotify"
        }
    }

    /// nil = the primary app icon.
    var alternateName: String? {
        switch self {
        case .calculator: return nil
        case .iosCalculator: return "AppIconiOSCalc"
        case .spotify: return "AppIconSpotify"
        }
    }
}

enum CompressionLevel: String, CaseIterable, Codable {
    case low, medium

    var title: String { self == .low ? "Low" : "Medium" }

    // JPEG quality for still images.
    var jpegQuality: CGFloat { self == .low ? 0.3 : 0.6 }

    // Export preset for video.
    var exportPreset: String {
        self == .low ? AVAssetExportPresetLowQuality : AVAssetExportPresetMediumQuality
    }
}

// MARK: - Media item

enum MediaKind { case photo, video }

struct MediaItem: Identifiable, Hashable {
    let id: String          // filename
    let url: URL
    let kind: MediaKind
    let date: Date

    static func == (lhs: MediaItem, rhs: MediaItem) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
