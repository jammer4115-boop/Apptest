import Foundation
import AVFoundation
import UIKit
import CoreImage

final class CameraManager: NSObject, ObservableObject {

    @Published var isRecording = false
    @Published var permissionDenied = false

    let session = AVCaptureSession()

    private let sessionQueue = DispatchQueue(label: "cam.session")
    private let dataQueue = DispatchQueue(label: "cam.data")      // serial: video + audio callbacks + writer
    private let ciContext = CIContext()

    private var videoInput: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?
    private let photoOutput = AVCapturePhotoOutput()
    private let videoDataOutput = AVCaptureVideoDataOutput()
    private let audioDataOutput = AVCaptureAudioDataOutput()

    private var currentFacing: CameraFacing = .back
    private var mode: CaptureMode = .photo
    private var backLens: BackLens = .wide
    private var frontWide = false
    private var sentryTimer: Timer?
    private var sentryInterval: Double = 2.0
    private var sentryGrab = false
    private var sentrySettle = 0

    override init() {
        super.init()
        // Resume the session after an interruption (e.g. Control Center, a
        // partial swipe) so recording survives until a full app exit.
        NotificationCenter.default.addObserver(
            self, selector: #selector(interruptionEnded),
            name: AVCaptureSession.interruptionEndedNotification, object: session)
    }

    @objc private func interruptionEnded(_ note: Notification) {
        sessionQueue.async {
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    // Writer state — touched only on dataQueue
    private var writer: AVAssetWriter?
    private var writerVideo: AVAssetWriterInput?
    private var writerAudio: AVAssetWriterInput?
    private var writerStarted = false
    private var writerStartTime = CMTime.zero
    private var recording = false
    private var currentVideoURL: URL?
    private var wantsStill = false

    // Security-cam state — touched only on dataQueue
    private let motion = MotionDetector()
    private var lastMotionTime = Date.distantPast
    private let noMotionTimeout: TimeInterval = 3.0

    // MARK: - Permissions

    func requestAccess(_ completion: @escaping (Bool) -> Void) {
        AVCaptureDevice.requestAccess(for: .video) { vid in
            AVCaptureDevice.requestAccess(for: .audio) { _ in
                DispatchQueue.main.async {
                    self.permissionDenied = !vid
                    completion(vid)
                }
            }
        }
    }

    // MARK: - Configuration

    func configure(facing: CameraFacing, resolution: Resolution, frameRate: FrameRate,
                   mode: CaptureMode, lens: BackLens, sentryInterval: Double, frontWide: Bool) {
        // Set synchronously so beginLockedSession / callbacks see the right values.
        self.mode = mode
        self.currentFacing = facing
        self.backLens = lens
        self.frontWide = frontWide
        self.sentryInterval = sentryInterval
        sessionQueue.async {
            self.session.beginConfiguration()

            // Preset
            if self.session.canSetSessionPreset(resolution.preset) {
                self.session.sessionPreset = resolution.preset
            } else {
                self.session.sessionPreset = .high
            }

            // Camera input
            if let existing = self.videoInput {
                self.session.removeInput(existing)
            }
            if let device = self.camera(for: facing),
               let input = try? AVCaptureDeviceInput(device: device),
               self.session.canAddInput(input) {
                self.session.addInput(input)
                self.videoInput = input
                self.applyFrameRate(frameRate, to: device)
            }

            if facing == .front, frontWide, let device = self.videoInput?.device {
                self.applyFrontWide(to: device)
            }

            // Audio input
            if self.audioInput == nil,
               let mic = AVCaptureDevice.default(for: .audio),
               let ain = try? AVCaptureDeviceInput(device: mic),
               self.session.canAddInput(ain) {
                self.session.addInput(ain)
                self.audioInput = ain
            }

            // Photo output
            if self.session.canAddOutput(self.photoOutput), !self.session.outputs.contains(self.photoOutput) {
                self.session.addOutput(self.photoOutput)
            }

            // Video data output
            if !self.session.outputs.contains(self.videoDataOutput) {
                self.videoDataOutput.videoSettings =
                    [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_420YpCbCr8BiPlanarFullRange]
                self.videoDataOutput.alwaysDiscardsLateVideoFrames = true
                self.videoDataOutput.setSampleBufferDelegate(self, queue: self.dataQueue)
                if self.session.canAddOutput(self.videoDataOutput) {
                    self.session.addOutput(self.videoDataOutput)
                }
            }

            // Audio data output
            if !self.session.outputs.contains(self.audioDataOutput) {
                self.audioDataOutput.setSampleBufferDelegate(self, queue: self.dataQueue)
                if self.session.canAddOutput(self.audioDataOutput) {
                    self.session.addOutput(self.audioDataOutput)
                }
            }

            // Upright photos
            if let c = self.photoOutput.connection(with: .video), c.isVideoRotationAngleSupported(90) {
                c.videoRotationAngle = 90
            }

            self.session.commitConfiguration()
        }
    }

    private func camera(for facing: CameraFacing) -> AVCaptureDevice? {
        if facing == .back, backLens == .ultraWide,
           let uw = AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back) {
            return uw
        }
        return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: facing.devicePosition)
            ?? AVCaptureDevice.default(for: .video)
    }

    /// The front lens has no ultra-wide hardware; this selects its widest-FOV
    /// format, the widest view the single front camera can physically give.
    private func applyFrontWide(to device: AVCaptureDevice) {
        let candidates = device.formats.filter {
            CMVideoFormatDescriptionGetDimensions($0.formatDescription).height >= 720
        }
        let pool = candidates.isEmpty ? device.formats : candidates
        guard let widest = pool.max(by: { $0.videoFieldOfView < $1.videoFieldOfView }) else { return }
        do {
            try device.lockForConfiguration()
            session.sessionPreset = .inputPriority
            device.activeFormat = widest
            device.unlockForConfiguration()
        } catch { }
    }

    private func applyFrameRate(_ fps: FrameRate, to device: AVCaptureDevice) {
        guard let range = device.activeFormat.videoSupportedFrameRateRanges.first else { return }
        let target = min(Double(fps.rawValue), range.maxFrameRate)
        do {
            try device.lockForConfiguration()
            let dur = CMTime(value: 1, timescale: CMTimeScale(target))
            device.activeVideoMinFrameDuration = dur
            device.activeVideoMaxFrameDuration = dur
            device.unlockForConfiguration()
        } catch { }
    }

    // MARK: - Session lifecycle

    func start() {
        sessionQueue.async {
            if !self.session.isRunning { self.session.startRunning() }
        }
    }

    func stop() {
        sessionQueue.async {
            if self.session.isRunning { self.session.stopRunning() }
        }
    }

    // MARK: - Entering / leaving locked mode

    /// Called when the disguise is shown. Starts recording for Video mode;
    /// Security mode waits for motion; Photo mode just keeps the session hot.
    func beginLockedSession() {
        if mode == .sentry {
            startSentryBlips()        // camera stays OFF between shots
            return
        }
        start()
        dataQueue.async {
            self.motion.reset()
            self.lastMotionTime = Date.distantPast
        }
        if mode == .video { startRecording() }
    }

    /// Called on exit. Finishes any recording/sentry and stops the session.
    func endLockedSession() {
        stopSentry()
        stopRecording { [weak self] in
            self?.stop()
        }
    }

    // MARK: - Sentry (power the camera on only for a single frame each interval)

    private func startSentryBlips() {
        DispatchQueue.main.async {
            self.sentryTimer?.invalidate()
            self.blipCapture()                       // first shot right away
            let interval = max(0.5, self.sentryInterval)
            self.sentryTimer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
                self?.blipCapture()
            }
        }
    }

    private func blipCapture() {
        sessionQueue.async {
            if !self.session.isRunning { self.session.startRunning() }
        }
        dataQueue.async {
            self.sentryGrab = true
            self.sentrySettle = 2                     // let exposure settle a frame or two
        }
    }

    private func stopSentry() {
        DispatchQueue.main.async {
            self.sentryTimer?.invalidate()
            self.sentryTimer = nil
        }
        dataQueue.async { self.sentryGrab = false }
    }

    /// Two-finger double-tap: start recording, or stop & save if already recording.
    func toggleManualRecording() {
        dataQueue.async {
            if self.recording { self.stopRecording() }
            else { self.startRecording() }
        }
    }

    // MARK: - Tap actions

    /// Photo mode: full-resolution still (with subtle haptic, triggered by the view).
    func capturePhoto() {
        sessionQueue.async {
            guard self.session.isRunning else { return }
            let settings = AVCapturePhotoSettings()
            settings.flashMode = .off   // no flash, ever
            self.photoOutput.capturePhoto(with: settings, delegate: self)
        }
    }

    /// Video mode: grab the current frame as a still (no haptic).
    func grabInVideoStill() {
        dataQueue.async { self.wantsStill = true }
    }

    // MARK: - Recording (AVAssetWriter)

    func startRecording() {
        dataQueue.async {
            guard !self.recording else { return }
            self.currentVideoURL = MediaStore.shared.newVideoURL()
            self.writer = nil
            self.writerVideo = nil
            self.writerAudio = nil
            self.writerStarted = false
            self.recording = true
            DispatchQueue.main.async { self.isRecording = true }
        }
    }

    /// Built on the first video frame, using the frame's real dimensions so the
    /// writer input always matches the incoming buffers.
    private func makeWriter(for sampleBuffer: CMSampleBuffer) {
        guard let url = currentVideoURL,
              let fmt = CMSampleBufferGetFormatDescription(sampleBuffer),
              let w = try? AVAssetWriter(outputURL: url, fileType: .mp4) else {
            recording = false
            return
        }
        let dims = CMVideoFormatDescriptionGetDimensions(fmt)

        let vSettings: [String: Any] = [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: Int(dims.width),
            AVVideoHeightKey: Int(dims.height)
        ]
        let vInput = AVAssetWriterInput(mediaType: .video, outputSettings: vSettings)
        vInput.expectsMediaDataInRealTime = true
        vInput.transform = portraitTransform()
        if w.canAdd(vInput) { w.add(vInput) }

        let aSettings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVNumberOfChannelsKey: 1,
            AVSampleRateKey: 44100,
            AVEncoderBitRateKey: 64000
        ]
        let aInput = AVAssetWriterInput(mediaType: .audio, outputSettings: aSettings)
        aInput.expectsMediaDataInRealTime = true
        if w.canAdd(aInput) { w.add(aInput) }

        w.startWriting()
        writer = w
        writerVideo = vInput
        writerAudio = aInput
        writerStarted = false
    }

    func stopRecording(completion: (() -> Void)? = nil) {
        dataQueue.async {
            guard self.recording, let w = self.writer else {
                DispatchQueue.main.async { completion?() }
                return
            }
            self.recording = false
            self.writerVideo?.markAsFinished()
            self.writerAudio?.markAsFinished()
            w.finishWriting {
                self.writer = nil
                self.writerVideo = nil
                self.writerAudio = nil
                self.writerStarted = false
                MediaStore.shared.reload()
                DispatchQueue.main.async {
                    self.isRecording = false
                    completion?()
                }
            }
        }
    }

    private func portraitTransform() -> CGAffineTransform {
        // Buffers arrive in the sensor's native (landscape) orientation; rotate
        // for portrait display, mirroring for the front camera.
        if currentFacing == .front {
            return CGAffineTransform(rotationAngle: .pi / 2).scaledBy(x: 1, y: -1)
        }
        return CGAffineTransform(rotationAngle: .pi / 2)
    }
}

// MARK: - Photo capture delegate

extension CameraManager: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        guard error == nil, let data = photo.fileDataRepresentation() else { return }
        MediaStore.shared.savePhotoData(data)
    }
}

// MARK: - Sample buffer delegate (video + audio)

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate, AVCaptureAudioDataOutputSampleBufferDelegate {

    func captureOutput(_ output: AVCaptureOutput,
                       didOutput sampleBuffer: CMSampleBuffer,
                       from connection: AVCaptureConnection) {

        if output == videoDataOutput {
            handleVideo(sampleBuffer)
        } else if output == audioDataOutput {
            handleAudio(sampleBuffer)
        }
    }

    private func handleVideo(_ sampleBuffer: CMSampleBuffer) {
        guard let pixel = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        // Sentry blip: grab one settled frame, then power the camera back down.
        if mode == .sentry {
            if sentryGrab {
                if sentrySettle > 0 { sentrySettle -= 1; return }
                sentryGrab = false
                saveStill(from: pixel)
                sessionQueue.async {
                    if self.session.isRunning { self.session.stopRunning() }
                }
            }
            return
        }

        // In-video still grab (Video mode tap)
        if wantsStill {
            wantsStill = false
            saveStill(from: pixel)
        }

        // Security-cam auto record
        if mode == .security {
            let moving = motion.process(pixel)
            if moving {
                lastMotionTime = Date()
                if !recording { startRecording() }
            } else if recording, Date().timeIntervalSince(lastMotionTime) > noMotionTimeout {
                stopRecording()
            }
        }

        // Append to writer (build it lazily on the first frame)
        guard recording else { return }
        if writer == nil { makeWriter(for: sampleBuffer) }
        guard let w = writer, let vIn = writerVideo else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        if !writerStarted {
            w.startSession(atSourceTime: pts)
            writerStartTime = pts
            writerStarted = true
        }
        if vIn.isReadyForMoreMediaData {
            vIn.append(sampleBuffer)
        }
    }

    private func handleAudio(_ sampleBuffer: CMSampleBuffer) {
        guard recording, writerStarted, let aIn = writerAudio, aIn.isReadyForMoreMediaData else { return }
        let pts = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        guard pts >= writerStartTime else { return }
        aIn.append(sampleBuffer)
    }

    private func saveStill(from pixel: CVPixelBuffer) {
        var ci = CIImage(cvPixelBuffer: pixel)
        ci = ci.oriented(currentFacing == .front ? .leftMirrored : .right)
        guard let cg = ciContext.createCGImage(ci, from: ci.extent) else { return }
        let img = UIImage(cgImage: cg)
        if let data = img.jpegData(compressionQuality: 0.9) {
            MediaStore.shared.savePhotoData(data)
        }
    }
}
