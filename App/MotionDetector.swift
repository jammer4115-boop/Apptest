import Foundation
import CoreVideo

/// Lightweight motion detector using luminance frame-differencing on a
/// down-sampled grid. Works on the YUV (420) luma plane produced by the
/// capture video data output.
final class MotionDetector {
    private var previous: [UInt8]?
    private let grid = 24          // 24x24 sample grid
    var threshold: Double = 10.0   // average per-sample luma delta that counts as motion
    private var changedFractionNeeded = 0.02

    func reset() { previous = nil }

    /// Returns true if motion is detected in this frame.
    func process(_ pixelBuffer: CVPixelBuffer) -> Bool {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        guard width > 0, height > 0 else { return false }

        // Luma plane (plane 0) for biplanar YUV; fall back to base address.
        let isPlanar = CVPixelBufferIsPlanar(pixelBuffer)
        guard let base = isPlanar
            ? CVPixelBufferGetBaseAddressOfPlane(pixelBuffer, 0)
            : CVPixelBufferGetBaseAddress(pixelBuffer) else { return false }

        let rowBytes = isPlanar
            ? CVPixelBufferGetBytesPerRowOfPlane(pixelBuffer, 0)
            : CVPixelBufferGetBytesPerRow(pixelBuffer)
        let ptr = base.assumingMemoryBound(to: UInt8.self)

        var samples = [UInt8](repeating: 0, count: grid * grid)
        for gy in 0..<grid {
            let y = (gy * height) / grid
            let rowStart = y * rowBytes
            for gx in 0..<grid {
                let x = (gx * width) / grid
                // For planar YUV luma, 1 byte per pixel. For BGRA fall back to
                // the blue byte as a rough proxy (sampling stride 4).
                let idx = isPlanar ? rowStart + x : rowStart + x * 4
                samples[gy * grid + gx] = ptr[idx]
            }
        }

        defer { previous = samples }
        guard let prev = previous else { return false }

        var changed = 0
        var totalDelta = 0.0
        for i in 0..<samples.count {
            let delta = abs(Int(samples[i]) - Int(prev[i]))
            totalDelta += Double(delta)
            if Double(delta) > threshold { changed += 1 }
        }
        let fraction = Double(changed) / Double(samples.count)
        let avg = totalDelta / Double(samples.count)
        return fraction > changedFractionNeeded && avg > 1.5
    }
}
