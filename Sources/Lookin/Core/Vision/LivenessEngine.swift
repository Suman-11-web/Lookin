import Foundation
import Vision
import CoreVideo
import CoreGraphics

/// Multi-cue rolling-window liveness detector.
/// - Deny cues (instant spoof rejection): high specular screen glare or a rectangular phone/tablet bezel framing the face.
/// - Confirm cues (real human proof): natural eye blink (EAR dip) or micro 3D head/nose parallax movement.
public final class LivenessEngine: @unchecked Sendable {
    private struct FrameSample {
        let timestamp: Date
        let ear: Float
        let yaw: Double
        let pitch: Double
        let nose: CGPoint?
        let glare: Float
        let deviceFrame: Bool
    }

    private var window: [FrameSample] = []
    private let windowDuration: TimeInterval = 2.2
    private var frameCounter: Int = 0

    public init() {}

    public func reset() {
        window.removeAll()
        frameCounter = 0
    }

    public func evaluate(
        pixelBuffer: CVPixelBuffer,
        face: DetectedFaceAnalysis,
        strictness: LivenessStrictness
    ) -> LivenessTelemetry {
        let now = Date()
        frameCounter += 1

        let (luminance, glareRatio) = measureLuminanceAndGlare(
            pixelBuffer: pixelBuffer,
            faceBox: face.boundingBox
        )

        // Run rectangle detection every 4th frame to keep CPU/GPU ultra-low
        let hasDeviceFrame: Bool
        if frameCounter % 4 == 1 {
            hasDeviceFrame = detectSpoofRectangle(pixelBuffer: pixelBuffer, faceBox: face.boundingBox)
        } else {
            hasDeviceFrame = window.last?.deviceFrame ?? false
        }

        let ear = computeEyeAspectRatio(leftEye: face.leftEyePoints, rightEye: face.rightEyePoints)

        let sample = FrameSample(
            timestamp: now,
            ear: ear,
            yaw: face.yawRadians,
            pitch: face.pitchRadians,
            nose: face.noseCenter,
            glare: glareRatio,
            deviceFrame: hasDeviceFrame
        )
        window.append(sample)
        window.removeAll { now.timeIntervalSince($0.timestamp) > windowDuration }

        var telemetry = LivenessTelemetry()
        telemetry.glareRatio = glareRatio
        telemetry.hasDeviceFrame = hasDeviceFrame
        telemetry.eyeAspectRatio = ear
        telemetry.ambientLuminance = luminance
        telemetry.framesEvaluated = window.count

        if strictness == .off {
            telemetry.isLive = true
            telemetry.confirmCue = "Liveness Disabled"
            return telemetry
        }

        // 1. Evaluate Deny Cues (Spoof detection)
        let recentGlareFrames = window.suffix(4).filter { $0.glare > 0.28 }.count
        if recentGlareFrames >= 3 {
            telemetry.isLive = false
            telemetry.spoofReason = "Screen glare detected"
            return telemetry
        }

        let recentBezelFrames = window.suffix(5).filter { $0.deviceFrame }.count
        if recentBezelFrames >= 2 {
            telemetry.isLive = false
            telemetry.spoofReason = "Phone/screen bezel framing face"
            return telemetry
        }

        // Light mode passes as soon as deny cues are clean over at least 3 frames
        if strictness == .light {
            telemetry.isLive = window.count >= 3
            telemetry.confirmCue = telemetry.isLive ? "Anti-spoof clear" : nil
            return telemetry
        }

        // 2. Evaluate Confirm Cues (Heavy mode: blink OR micro head/nose parallax)
        let ears = window.map(\.ear).filter { $0 > 0.01 }
        if let maxEAR = ears.max(), let minEAR = ears.min(), maxEAR > 0.18 {
            let dipRatio = (maxEAR - minEAR) / maxEAR
            if dipRatio >= 0.24 {
                telemetry.blinkDetected = true
            }
        }

        let yaws = window.map(\.yaw)
        let pitches = window.map(\.pitch)
        let yawSpan = (yaws.max() ?? 0) - (yaws.min() ?? 0)
        let pitchSpan = (pitches.max() ?? 0) - (pitches.min() ?? 0)

        var noseSpan: Float = 0
        let noses = window.compactMap(\.nose)
        if noses.count >= 3 {
            let xs = noses.map { Float($0.x) }
            let ys = noses.map { Float($0.y) }
            noseSpan = hypot((xs.max() ?? 0) - (xs.min() ?? 0), (ys.max() ?? 0) - (ys.min() ?? 0))
        }

        let motionScore = Float(yawSpan + pitchSpan) + noseSpan * 2.5
        telemetry.headMotionDelta = motionScore

        if telemetry.blinkDetected {
            telemetry.isLive = true
            telemetry.confirmCue = "Natural blink confirmed"
        } else if motionScore >= 0.045 && window.count >= 5 {
            telemetry.isLive = true
            telemetry.confirmCue = "3D micro-motion confirmed"
        } else {
            telemetry.isLive = false
        }

        return telemetry
    }

    // MARK: - Helper Computations

    private func computeEyeAspectRatio(leftEye: [CGPoint], rightEye: [CGPoint]) -> Float {
        func singleEAR(_ pts: [CGPoint]) -> Float? {
            guard pts.count >= 6 else { return nil }
            let xs = pts.map(\.x)
            let ys = pts.map(\.y)
            guard let minX = xs.min(), let maxX = xs.max(),
                  let minY = ys.min(), let maxY = ys.max() else { return nil }
            let width = Float(maxX - minX)
            let height = Float(maxY - minY)
            guard width > 1e-4 else { return nil }
            return height / width
        }

        let l = singleEAR(leftEye)
        let r = singleEAR(rightEye)
        switch (l, r) {
        case let (lv?, rv?): return (lv + rv) * 0.5
        case let (lv?, nil): return lv
        case let (nil, rv?): return rv
        default: return 0
        }
    }

    private func measureLuminanceAndGlare(
        pixelBuffer: CVPixelBuffer,
        faceBox: CGRect
    ) -> (ambientLuminance: Float, glareRatio: Float) {
        CVPixelBufferLockBaseAddress(pixelBuffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(pixelBuffer, .readOnly) }

        guard let baseAddress = CVPixelBufferGetBaseAddress(pixelBuffer) else {
            return (0.5, 0)
        }

        let width = CVPixelBufferGetWidth(pixelBuffer)
        let height = CVPixelBufferGetHeight(pixelBuffer)
        let bytesPerRow = CVPixelBufferGetBytesPerRow(pixelBuffer)
        let buffer = baseAddress.assumingMemoryBound(to: UInt8.self)

        // Vision coordinates have origin at bottom-left; CVPixelBuffer is top-left
        let startX = max(0, Int(faceBox.origin.x * CGFloat(width)))
        let endX = min(width - 1, Int((faceBox.origin.x + faceBox.width) * CGFloat(width)))
        let startY = max(0, Int((1.0 - faceBox.origin.y - faceBox.height) * CGFloat(height)))
        let endY = min(height - 1, Int((1.0 - faceBox.origin.y) * CGFloat(height)))

        var totalLuma: Float = 0
        var specularCount: Int = 0
        var sampleCount: Int = 0

        let step = 4
        var y = startY
        while y < endY {
            var x = startX
            while x < endX {
                let offset = y * bytesPerRow + x * 4
                let b = Float(buffer[offset]) / 255.0
                let g = Float(buffer[offset + 1]) / 255.0
                let r = Float(buffer[offset + 2]) / 255.0
                let luma = 0.2126 * r + 0.7152 * g + 0.0722 * b
                totalLuma += luma
                if r > 0.96 && g > 0.96 && b > 0.96 {
                    specularCount += 1
                }
                sampleCount += 1
                x += step
            }
            y += step
        }

        guard sampleCount > 0 else { return (0.5, 0) }
        return (totalLuma / Float(sampleCount), Float(specularCount) / Float(sampleCount))
    }

    private func detectSpoofRectangle(pixelBuffer: CVPixelBuffer, faceBox: CGRect) -> Bool {
        let req = VNDetectRectanglesRequest()
        req.minimumConfidence = 0.82
        req.minimumSize = 0.25
        req.maximumObservations = 3

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        guard (try? handler.perform([req])) != nil,
              let rects = req.results else {
            return false
        }

        // If a sharp high-confidence rectangle tightly encloses the face (like a phone screen or printed photo)
        for rect in rects {
            let box = rect.boundingBox
            let containsFace = box.insetBy(dx: -0.05, dy: -0.05).contains(faceBox)
            let notWholeFrame = box.width < 0.92 && box.height < 0.92
            if containsFace && notWholeFrame {
                return true
            }
        }
        return false
    }
}
