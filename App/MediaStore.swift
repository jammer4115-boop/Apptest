import Foundation
import UIKit
import AVFoundation

/// Owns the in-app media bank (a folder in Documents). Nothing is written to
/// the system photo library unless the user explicitly exports it.
final class MediaStore: ObservableObject {
    static let shared = MediaStore()

    @Published private(set) var items: [MediaItem] = []

    let folder: URL

    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        folder = docs.appendingPathComponent("MediaBank", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        reload()
    }

    func newPhotoURL() -> URL {
        folder.appendingPathComponent("photo_\(stamp()).jpg")
    }

    func newVideoURL() -> URL {
        folder.appendingPathComponent("video_\(stamp()).mp4")
    }

    private func stamp() -> String {
        String(format: "%.0f", Date().timeIntervalSince1970 * 1000)
    }

    func savePhotoData(_ data: Data) {
        let url = newPhotoURL()
        try? data.write(to: url)
        reload()
    }

    func reload() {
        let urls = (try? FileManager.default.contentsOfDirectory(
            at: folder,
            includingPropertiesForKeys: [.creationDateKey],
            options: [.skipsHiddenFiles])) ?? []

        let mapped: [MediaItem] = urls.compactMap { url in
            let ext = url.pathExtension.lowercased()
            let kind: MediaKind
            if ext == "jpg" || ext == "jpeg" || ext == "png" { kind = .photo }
            else if ext == "mp4" || ext == "mov" { kind = .video }
            else { return nil }
            let date = (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date.distantPast
            return MediaItem(id: url.lastPathComponent, url: url, kind: kind, date: date)
        }

        DispatchQueue.main.async {
            self.items = mapped.sorted { $0.date > $1.date }
        }
    }

    func delete(_ item: MediaItem) {
        try? FileManager.default.removeItem(at: item.url)
        reload()
    }

    func delete(_ items: [MediaItem]) {
        for item in items { try? FileManager.default.removeItem(at: item.url) }
        reload()
    }

    // MARK: - Metadata helpers

    func fileSizeString(_ item: MediaItem) -> String {
        let bytes = (try? item.url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        let f = ByteCountFormatter()
        f.allowedUnits = [.useMB, .useGB]
        f.countStyle = .file
        return f.string(fromByteCount: Int64(bytes))
    }

    func durationSeconds(_ item: MediaItem) -> Double {
        guard item.kind == .video else { return 0 }
        return CMTimeGetSeconds(AVURLAsset(url: item.url).duration)
    }

    static func timeString(_ seconds: Double) -> String {
        guard seconds.isFinite, seconds > 0 else { return "0:00" }
        let s = Int(seconds.rounded())
        return String(format: "%d:%02d", s / 60, s % 60)
    }

    // MARK: - Thumbnails

    func thumbnail(for item: MediaItem, maxSize: CGFloat = 400) -> UIImage? {
        switch item.kind {
        case .photo:
            guard let img = UIImage(contentsOfFile: item.url.path) else { return nil }
            return img.downscaled(to: maxSize)
        case .video:
            let asset = AVURLAsset(url: item.url)
            let gen = AVAssetImageGenerator(asset: asset)
            gen.appliesPreferredTrackTransform = true
            gen.maximumSize = CGSize(width: maxSize, height: maxSize)
            if let cg = try? gen.copyCGImage(at: CMTime(seconds: 0.1, preferredTimescale: 600), actualTime: nil) {
                return UIImage(cgImage: cg)
            }
            return nil
        }
    }
}

extension UIImage {
    func downscaled(to maxSize: CGFloat) -> UIImage {
        let longside = max(size.width, size.height)
        guard longside > maxSize else { return self }
        let scale = maxSize / longside
        let newSize = CGSize(width: size.width * scale, height: size.height * scale)
        let r = UIGraphicsImageRenderer(size: newSize)
        return r.image { _ in draw(in: CGRect(origin: .zero, size: newSize)) }
    }
}
