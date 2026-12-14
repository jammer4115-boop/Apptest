import Foundation
import AVFoundation

enum VideoCompressLevel {
    case high, medium

    var title: String { self == .high ? "High" : "Medium" }
    var factor: Double { self == .high ? 0.6 : 0.35 }      // fraction of source bitrate kept
    var savingsLabel: String { self == .high ? "saves ~40%" : "saves ~65%" }
}

/// Re-encodes a video at a lower bitrate (and optionally 30 fps) while keeping
/// the original resolution, then hands back the output file URL.
enum VideoCompressor {

    static func compress(_ input: URL,
                         level: VideoCompressLevel,
                         reduceTo30: Bool,
                         completion: @escaping (URL?) -> Void) {
        let asset = AVURLAsset(url: input)
        guard let videoTrack = asset.tracks(withMediaType: .video).first,
              let reader = try? AVAssetReader(asset: asset) else {
            return done(nil, completion)
        }

        // Reader outputs (decompressed video, passthrough audio)
        let videoOut = AVAssetReaderTrackOutput(
            track: videoTrack,
            outputSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange])
        videoOut.alwaysCopiesSampleData = false
        guard reader.canAdd(videoOut) else { return done(nil, completion) }
        reader.add(videoOut)

        let audioTrack = asset.tracks(withMediaType: .audio).first
        var audioOut: AVAssetReaderTrackOutput?
        if let audioTrack {
            let a = AVAssetReaderTrackOutput(track: audioTrack, outputSettings: nil)
            a.alwaysCopiesSampleData = false
            if reader.canAdd(a) { reader.add(a); audioOut = a }
        }

        // Writer
        let out = FileManager.default.temporaryDirectory
            .appendingPathComponent("compressed_\(UUID().uuidString).mp4")
        guard let writer = try? AVAssetWriter(outputURL: out, fileType: .mp4) else {
            return done(nil, completion)
        }

        let natural = videoTrack.naturalSize
        let width = Int(abs(natural.width).rounded())
        let height = Int(abs(natural.height).rounded())
        let sourceRate = Double(videoTrack.estimatedDataRate)
        let targetBitrate = max(400_000, Int(sourceRate * level.factor))

        var compression: [String: Any] = [AVVideoAverageBitRateKey: targetBitrate,
                                           AVVideoMaxKeyFrameIntervalKey: 60]
        if reduceTo30 { compression[AVVideoExpectedSourceFrameRateKey] = 30 }

        let videoIn = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width,
            AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: compression
        ])
        videoIn.expectsMediaDataInRealTime = false
        videoIn.transform = videoTrack.preferredTransform
        guard writer.canAdd(videoIn) else { return done(nil, completion) }
        writer.add(videoIn)

        var audioIn: AVAssetWriterInput?
        if audioOut != nil {
            let a = AVAssetWriterInput(mediaType: .audio, outputSettings: nil)   // passthrough
            a.expectsMediaDataInRealTime = false
            if writer.canAdd(a) { writer.add(a); audioIn = a }
        }

        guard reader.startReading(), writer.startWriting() else {
            return done(nil, completion)
        }
        writer.startSession(atSourceTime: .zero)

        let group = DispatchGroup()
        let minFrameGap = CMTime(value: 1, timescale: 30)
        var lastKept = CMTime.negativeInfinity

        group.enter()
        videoIn.requestMediaDataWhenReady(on: DispatchQueue(label: "vc.video")) {
            while videoIn.isReadyForMoreMediaData {
                guard let sb = videoOut.copyNextSampleBuffer() else {
                    videoIn.markAsFinished(); group.leave(); return
                }
                if reduceTo30 {
                    let pts = CMSampleBufferGetPresentationTimeStamp(sb)
                    if lastKept != .negativeInfinity,
                       CMTimeSubtract(pts, lastKept) < minFrameGap { continue }
                    lastKept = pts
                }
                videoIn.append(sb)
            }
        }

        if let audioIn, let audioOut {
            group.enter()
            audioIn.requestMediaDataWhenReady(on: DispatchQueue(label: "vc.audio")) {
                while audioIn.isReadyForMoreMediaData {
                    guard let sb = audioOut.copyNextSampleBuffer() else {
                        audioIn.markAsFinished(); group.leave(); return
                    }
                    audioIn.append(sb)
                }
            }
        }

        group.notify(queue: .main) {
            writer.finishWriting {
                done(writer.status == .completed ? out : nil, completion)
            }
        }
    }

    private static func done(_ url: URL?, _ completion: @escaping (URL?) -> Void) {
        DispatchQueue.main.async { completion(url) }
    }
}
