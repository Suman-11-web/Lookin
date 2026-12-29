import Foundation
import Vision
import CoreVideo
import CoreGraphics

/// Strict multi-cue rolling-window liveness detector designed to block phone selfies,
/// printed photos, and screen replays while staying effortless for real humans.
/// - Deny cues: phone/tablet/paper bezel framing the face, or unnatural screen glare.
/// - Confirm cues (Heavy mode): genuine eye blink (close -> reopen cycle) OR true 3D
///   perspective head turn (yaw change coupled with non-rigid nose-vs-eye-midpoint parallax).
public final class LivenessEngine: @unchecked Sendable {
    private struct FrameSample {
        let timestamp: Date
        let ear: Float
        let yaw: Double
        let pitch: Double
        let noseEyeOffsetX: Float?
        let boxCenter: CGPoint
        let glare: Float
        let deviceFrame: Bool
    }

    private var window: [FrameSample] = []
    private let windowDuration: TimeInterval = 2.6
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

        // Check for phone/screen/paper bezel every 3rd frame
        let hasDeviceFrame: Bool
        if frameCounter % 3 == 1 {
            hasDeviceFrame = detectSpoofRectangle(pixelBuffer: pixelBuffer, faceBox: face.boundingBox)
        } else {
            hasDeviceFrame = window.last?.deviceFrame ?? false
        }

        let ear = computeEyeAspectRatio(leftEye: face.leftEyePoints, rightEye: face.rightEyePoints)

        // Nose horizontal offset relative to eye midpoint (changes on REAL 3D head turn, stays constant on flat 2D photo!)
        let noseEyeOffsetX: Float? = {
            guard let nose = face.noseCenter, let eyeMid = face.eyeMidpoint else { return nil }
            return Float(nose.x - eyeMid.x)
        }()

        let sample = FrameSample(
            timestamp: now,
            ear: ear,
            yaw: face.yawRadians,
            pitch: face.pitchRadians,
            noseEyeOffsetX: noseEyeOffsetX,
            boxCenter: CGPoint(x: face.boundingBox.midX, y: face.boundingBox.midY),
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

        // 1. DENY CUES (Phone/screen bezel & screen glare)
        let recentBezelFrames = window.suffix(6).filter { $0.deviceFrame }.count
        if recentBezelFrames >= 2 {
            telemetry.isLive = false
            telemetry.spoofReason = "Phone/screen bezel detected"
            return telemetry
        }

        let recentGlareFrames = window.suffix(5).filter { $0.glare > 0.26 }.count
        if recentGlareFrames >= 3 {
            telemetry.isLive = false
            telemetry.spoofReason = "Screen glare detected"
            return telemetry
        }

        // Light mode passes after 4 clean anti-spoof frames
        if strictness == .light {
            telemetry.isLive = window.count >= 4
            telemetry.confirmCue = telemetry.isLive ? "Anti-spoof clear" : nil
            return telemetry
        }

        // 2. CONFIRM CUES (Heavy mode — blocks flat 2D photos & phone selfies!)
        // Cue A: Genuine Blink Cycle (Eyes open -> dip >= 20% -> reopen back up)
        // A static photo can NEVER blink and reopen!
        let validEars = window.map(\.ear).filter { $0 > 0.02 }
        if validEars.count >= 5,
           let maxEAR = validEars.max(),
           let minEAR = validEars.min(),
           maxEAR > 0.16,
           let minIdx = validEars.firstIndex(of: minEAR) {
            let dipRatio = (maxEAR - minEAR) / maxEAR
            let openBefore = validEars[..<minIdx].max() ?? 0
            let openAfter = validEars[(minIdx + 1)...].max() ?? 0
            if dipRatio >= 0.20 && openBefore >= minEAR * 1.16 && openAfter >= minEAR * 1.14 {
                telemetry.blinkDetected = true
            }
        }

        // Cue B: True 3D Perspective Parallax (NOT flat hand tremor!)
        // Requires a real 3D head turn (yaw >= 0.11 rad ~6.3 deg) paired with real non-rigid
        // nose-tip shift relative to the eye midpoint (>= 0.032).
        let yaws = window.map(\.yaw)
        let yawSpan = (yaws.max() ?? 0) - (yaws.min() ?? 0)
        let noseOffsets = window.compactMap(\.noseEyeOffsetX)
        let noseParallaxSpan: Float = {
            guard noseOffsets.count >= 4 else { return 0 }
            return (noseOffsets.max() ?? 0) - (noseOffsets.min() ?? 0)
        }()

        telemetry.headMotionDelta = Float(yawSpan) + noseParallaxSpan

        if telemetry.blinkDetected {
            telemetry.isLive = true
            telemetry.confirmCue = "Natural blink confirmed"
        } else if yawSpan >= 0.10 && noseParallaxSpan >= 0.030 && window.count >= 5 {
            telemetry.isLive = true
            telemetry.confirmCue = "3D head parallax confirmed"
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
        req.minimumConfidence = 0.76
        req.minimumSize = 0.18
        req.maximumObservations = 4

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .up, options: [:])
        guard (try? handler.perform([req])) != nil,
              let rects = req.results else {
            return false
        }

        for rect in rects {
            let box = rect.boundingBox
            let containsFace = box.insetBy(dx: -0.04, dy: -0.04).contains(faceBox)
            let tightlyFramesFace = box.width < faceBox.width * 3.0 && box.height < faceBox.height * 3.0
            let notWholeFrame = box.width < 0.90 && box.height < 0.90
            if containsFace && tightlyFramesFace && notWholeFrame {
                return true
            }
        }
        return false
    }
}
