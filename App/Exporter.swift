import Foundation
import Photos
import AVFoundation
import UIKit

enum Exporter {

    /// Save the original item to the system photo library.
    static func addToPhotos(_ item: MediaItem, completion: @escaping (Bool) -> Void) {
        performAdd { request in
            switch item.kind {
            case .photo:
                request.creationRequestForAsset(from: UIImage(contentsOfFile: item.url.path) ?? UIImage())
            case .video:
                request.creationRequestForAssetFromVideo(atFileURL: item.url)
            }
        } completion: { completion($0) }
    }

    /// Compress, then add to the photo library.
    static func compressAndAdd(_ item: MediaItem, level: CompressionLevel, completion: @escaping (Bool) -> Void) {
        switch item.kind {
        case .photo:
            guard let img = UIImage(contentsOfFile: item.url.path),
                  let data = img.jpegData(compressionQuality: level.jpegQuality),
                  let small = UIImage(data: data) else { completion(false); return }
            performAdd { $0.creationRequestForAsset(from: small) } completion: { completion($0) }

        case .video:
            compressVideo(item.url, level: level) { outURL in
                guard let outURL else { completion(false); return }
                performAdd { $0.creationRequestForAssetFromVideo(atFileURL: outURL) } completion: { ok in
                    try? FileManager.default.removeItem(at: outURL)
                    completion(ok)
                }
            }
        }
    }

    /// Save an arbitrary video file (e.g. a freshly compressed one) to Photos.
    static func addVideoFile(_ url: URL, completion: @escaping (Bool) -> Void) {
        performAdd { $0.creationRequestForAssetFromVideo(atFileURL: url) } completion: { completion($0) }
    }

    // MARK: - Internals

    private static func performAdd(_ changes: @escaping (PHAssetCreationRequest.Type) -> Void,
                                   completion: @escaping (Bool) -> Void) {
        PHPhotoLibrary.requestAuthorization(for: .addOnly) { status in
            guard status == .authorized || status == .limited else {
                DispatchQueue.main.async { completion(false) }
                return
            }
            PHPhotoLibrary.shared().performChanges {
                changes(PHAssetCreationRequest.self)
            } completionHandler: { ok, _ in
                DispatchQueue.main.async { completion(ok) }
            }
        }
    }

    private static func compressVideo(_ url: URL, level: CompressionLevel, completion: @escaping (URL?) -> Void) {
        let asset = AVURLAsset(url: url)
        guard let export = AVAssetExportSession(asset: asset, presetName: level.exportPreset) else {
            completion(nil); return
        }
        let out = FileManager.default.temporaryDirectory
            .appendingPathComponent("cmp_\(UUID().uuidString).mp4")
        export.outputURL = out
        export.outputFileType = .mp4
        export.shouldOptimizeForNetworkUse = true
        export.exportAsynchronously {
            DispatchQueue.main.async {
                completion(export.status == .completed ? out : nil)
            }
        }
    }
}
