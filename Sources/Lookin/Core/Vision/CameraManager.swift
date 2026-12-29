import Foundation
import AVFoundation
import CoreImage

public struct CameraDeviceInfo: Identifiable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let isBuiltIn: Bool
}

/// Captures HD webcam frames strictly in memory (never written to disk) with zero-backlog frame dropping.
public final class CameraManager: NSObject, @unchecked Sendable {
    public let session = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let captureQueue = DispatchQueue(label: "com.lookin.camera.capture", qos: .userInteractive)
    private let processingLock = NSLock()
    private var isProcessingFrame = false

    private var onFrame: (@Sendable (CVPixelBuffer) -> Void)?
    private var isConfigured = false
    private var activeDeviceID: String?

    public override init() {
        super.init()
    }

    public static func availableCameras() -> [CameraDeviceInfo] {
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera, .external],
            mediaType: .video,
            position: .unspecified
        )
        return discovery.devices.map { dev in
            CameraDeviceInfo(
                id: dev.uniqueID,
                name: dev.localizedName,
                isBuiltIn: dev.deviceType == .builtInWideAngleCamera
            )
        }
    }

    public static func authorizationStatus() -> AVAuthorizationStatus {
        AVCaptureDevice.authorizationStatus(for: .video)
    }

    public static func requestPermission() async -> Bool {
        let status = authorizationStatus()
        switch status {
        case .authorized:
            return true
        case .notDetermined:
            return await AVCaptureDevice.requestAccess(for: .video)
        default:
            return false
        }
    }

    public func start(preferredDeviceID: String? = nil, onFrame: @escaping @Sendable (CVPixelBuffer) -> Void) {
        captureQueue.async { [weak self] in
            guard let self else { return }
            self.onFrame = onFrame
            if !self.isConfigured || self.activeDeviceID != preferredDeviceID {
                self.configureSession(preferredDeviceID: preferredDeviceID)
            }
            if !self.session.isRunning {
                self.session.startRunning()
            }
        }
    }

    public func stop() {
        captureQueue.async { [weak self] in
            guard let self else { return }
            self.onFrame = nil
            if self.session.isRunning {
                self.session.stopRunning()
            }
        }
    }

    private func configureSession(preferredDeviceID: String?) {
        session.beginConfiguration()
        // Use crisp 720p HD when supported for sharper eye/skin/moiré fidelity, fallback to VGA
        if session.canSetSessionPreset(.hd1280x720) {
            session.sessionPreset = .hd1280x720
        } else {
            session.sessionPreset = .vga640x480
        }

        for input in session.inputs {
            session.removeInput(input)
        }
        for output in session.outputs {
            session.removeOutput(output)
        }

        let device: AVCaptureDevice?
        if let preferredID = preferredDeviceID,
           let matched = AVCaptureDevice(uniqueID: preferredID) {
            device = matched
        } else {
            device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
                ?? AVCaptureDevice.default(for: .video)
        }

        guard let camera = device,
              let input = try? AVCaptureDeviceInput(device: camera),
              session.canAddInput(input) else {
            session.commitConfiguration()
            return
        }

        session.addInput(input)
        activeDeviceID = camera.uniqueID

        videoOutput.alwaysDiscardsLateVideoFrames = true
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        videoOutput.setSampleBufferDelegate(self, queue: captureQueue)

        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
        }

        isConfigured = true
        session.commitConfiguration()
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {
    public func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        processingLock.lock()
        if isProcessingFrame {
            processingLock.unlock()
            return
        }
        isProcessingFrame = true
        processingLock.unlock()

        defer {
            processingLock.lock()
            isProcessingFrame = false
            processingLock.unlock()
        }

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onFrame?(pixelBuffer)
    }
}
