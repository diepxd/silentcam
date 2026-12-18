import AVFoundation
import Combine
import Photos
import UIKit

/// AVFoundation 캡처 파이프라인.
/// 시스템 셔터음 채널을 거치지 않으므로 한국 정발 기기에서도 촬영음이 전혀 나지 않는다.
final class CameraController: NSObject, ObservableObject {

    let session = AVCaptureSession()

    @Published var isFrontCamera = false
    @Published var flashMode: AVCaptureDevice.FlashMode = .off
    @Published var isRecording = false
    @Published var recordDuration: TimeInterval = 0
    @Published var cameraReady = false
    @Published var errorMessage: String?

    private let photoOutput = AVCapturePhotoOutput()
    private let movieOutput = AVCaptureMovieFileOutput()
    private let sessionQueue = DispatchQueue(label: "com.silentcam.session")
    private var videoDeviceInput: AVCaptureDeviceInput?
    private var activeVideoDevice: AVCaptureDevice?
    private var recordTimer: Timer?

    override init() {
        super.init()
        sessionQueue.async { [weak self] in
            self?.configureSession()
        }
    }

    // MARK: - Session lifecycle

    private func configureSession() {
        try? AVAudioSession.sharedInstance().setCategory(.playAndRecord,
                                                         mode: .videoRecording,
                                                         options: [.mixWithOthers])

        session.beginConfiguration()
        session.sessionPreset = .photo

        if let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
           let input = try? AVCaptureDeviceInput(device: device),
           session.canAddInput(input) {
            session.addInput(input)
            videoDeviceInput = input
            activeVideoDevice = device
        }

        if let audio = AVCaptureDevice.default(for: .audio),
           let input = try? AVCaptureDeviceInput(device: audio),
           session.canAddInput(input) {
            session.addInput(input)
        }

        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            photoOutput.maxPhotoQualityPrioritization = .quality
        }

        if session.canAddOutput(movieOutput) {
            session.addOutput(movieOutput)
        }

        session.commitConfiguration()

        DispatchQueue.main.async { [weak self] in
            self?.cameraReady = true
        }
    }

    func startSession() {
        sessionQueue.async { [weak self] in
            guard let self = self, !self.session.isRunning else { return }
            self.session.startRunning()
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self = self, self.session.isRunning else { return }
            self.session.stopRunning()
        }
    }

    /// 권한 허용 직후에는 세션을 재시작해야 프레임이 들어온다.
    func restartSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            if self.session.isRunning { self.session.stopRunning() }
            self.session.startRunning()
        }
    }

    // MARK: - Capture controls

    func switchCamera() {
        guard !isRecording else { return }
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            let newPosition: AVCaptureDevice.Position = self.isFrontCamera ? .back : .front
            guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: newPosition),
                  let input = try? AVCaptureDeviceInput(device: device) else { return }

            self.session.beginConfiguration()
            if let old = self.videoDeviceInput {
                self.session.removeInput(old)
            }
            if self.session.canAddInput(input) {
                self.session.addInput(input)
                self.videoDeviceInput = input
                self.activeVideoDevice = device
            }
            self.session.commitConfiguration()

            DispatchQueue.main.async {
                self.isFrontCamera = (newPosition == .front)
            }
        }
    }

    func cycleFlashMode() {
        switch flashMode {
        case .off: flashMode = .on
        case .on: flashMode = .auto
        default: flashMode = .off
        }
        applyTorch()
    }

    private func applyTorch() {
        guard isRecording, let device = activeVideoDevice, device.hasTorch else { return }
        try? device.lockForConfiguration()
        device.torchMode = (flashMode == .off) ? .off : .on
        device.unlockForConfiguration()
    }

    func setZoom(_ factor: CGFloat) {
        guard let device = activeVideoDevice else { return }
        let clamped = min(max(factor, 1.0), device.activeFormat.videoMaxZoomFactor)
        try? device.lockForConfiguration()
        device.videoZoomFactor = clamped
        device.unlockForConfiguration()
    }

    func focus(at normalizedPoint: CGPoint) {
        guard let device = activeVideoDevice else { return }
        let point = CGPoint(x: min(max(normalizedPoint.x, 0), 1),
                            y: min(max(1 - normalizedPoint.y, 0), 1))
        try? device.lockForConfiguration()
        if device.isFocusPointOfInterestSupported {
            device.focusPointOfInterest = point
            device.focusMode = .continuousAutoFocus
        }
        if device.isExposurePointOfInterestSupported {
            device.exposurePointOfInterest = point
            device.exposureMode = .continuousAutoExposure
        }
        device.unlockForConfiguration()
    }

    func capturePhoto() {
        guard cameraReady, !isRecording else { return }
        let settings = AVCapturePhotoSettings()
        if photoOutput.supportedFlashModes.contains(flashMode) {
            settings.flashMode = flashMode
        }
        if let connection = photoOutput.connection(with: .video) {
            connection.videoOrientation = currentVideoOrientation()
        }
        photoOutput.capturePhoto(with: settings, delegate: self)
    }

    func toggleRecording() {
        guard cameraReady else { return }
        if isRecording {
            movieOutput.stopRecording()
        } else {
            let url = FileManager.default.temporaryDirectory
                .appendingPathComponent(UUID().uuidString)
                .appendingPathExtension("mov")
            if let connection = movieOutput.connection(with: .video) {
                connection.videoOrientation = currentVideoOrientation()
            }
            movieOutput.startRecording(to: url, recordingDelegate: self)
        }
    }

    private func currentVideoOrientation() -> AVCaptureVideoOrientation {
        switch UIDevice.current.orientation {
        case .landscapeLeft: return .landscapeRight
        case .landscapeRight: return .landscapeLeft
        case .portraitUpsideDown: return .portraitUpsideDown
        default: return .portrait
        }
    }
}

// MARK: - Photo capture

extension CameraController: AVCapturePhotoCaptureDelegate {
    func photoOutput(_ output: AVCapturePhotoOutput,
                     didFinishProcessingPhoto photo: AVCapturePhoto,
                     error: Error?) {
        if let error = error {
            DispatchQueue.main.async { [weak self] in self?.errorMessage = error.localizedDescription }
            return
        }
        guard let data = photo.fileDataRepresentation() else { return }
        PHPhotoLibrary.shared().performChanges {
            let request = PHAssetCreationRequest.forAsset()
            request.addResource(with: .photo, data: data, options: nil)
        } completionHandler: { [weak self] success, error in
            DispatchQueue.main.async {
                if !success {
                    self?.errorMessage = error?.localizedDescription ?? "사진 저장에 실패했습니다."
                }
            }
        }
    }
}

// MARK: - Video recording

extension CameraController: AVCaptureFileOutputRecordingDelegate {
    func fileOutput(_ output: AVCaptureFileOutput,
                    didStartRecordingTo fileURL: URL,
                    from connections: [AVCaptureConnection]) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.isRecording = true
            self.recordDuration = 0
            self.applyTorch()
            self.recordTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
                self.recordDuration += 0.5
            }
        }
    }

    func fileOutput(_ output: AVCaptureFileOutput,
                    didFinishRecordingTo outputFileURL: URL,
                    from connections: [AVCaptureConnection],
                    error: Error?) {
        DispatchQueue.main.async { [weak self] in
            self?.isRecording = false
            self?.recordTimer?.invalidate()
            self?.recordTimer = nil
        }
        if let error = error {
            DispatchQueue.main.async { [weak self] in self?.errorMessage = error.localizedDescription }
            return
        }
        PHPhotoLibrary.shared().performChanges {
            PHAssetChangeRequest.creationRequestForAssetFromVideo(atFileURL: outputFileURL)
        } completionHandler: { [weak self] success, error in
            try? FileManager.default.removeItem(at: outputFileURL)
            if !success {
                DispatchQueue.main.async {
                    self?.errorMessage = error?.localizedDescription ?? "동영상 저장에 실패했습니다."
                }
            }
        }
    }
}
