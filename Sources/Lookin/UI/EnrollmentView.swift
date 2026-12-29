import SwiftUI
import AVFoundation

// MARK: - Enrollment Stage & ViewModel

enum EnrollmentStage: Equatable {
    case intro
    case scanning
    case complete
}

@MainActor
final class EnrollmentViewModel: ObservableObject {
    @Published var stage: EnrollmentStage = .intro
    @Published var identityName: String = "My Face"
    @Published var capturedSamples: [EnrollmentPose: FaceEmbeddingSample] = [:]
    @Published var poseCaptureTimes: [EnrollmentPose: Date] = [:]
    @Published var liveQuality: Float = 0
    @Published var faceDetected: Bool = false
    @Published var liveYaw: Double = 0
    @Published var livePitch: Double = 0
    @Published var smoothedYaw: Double = 0
    @Published var smoothedPitch: Double = 0
    @Published var headlineText: String = "Position your face in the frame"
    @Published var subtitleText: String = "Look straight at the camera to begin"
    @Published var errorMessage: String? = nil
    @Published var completedAt: Date? = nil
    @Published var lastPulseAt: Date = .distantPast

    let poses = EnrollmentPose.allCases
    let camera = CameraManager()
    private let engine = FaceEmbeddingEngine()
    private var lastCaptureTime: Date = .distantPast

    /// The 8 directional outer poses mapped clockwise starting at 12 o'clock (Up).
    static let ringPoses: [EnrollmentPose] = [
        .up, .upRight, .right, .downRight, .down, .downLeft, .left, .upLeft
    ]

    var isCenterCaptured: Bool {
        capturedSamples[.center] != nil
    }

    var isComplete: Bool {
        capturedSamples.count == poses.count
    }

    var progressFraction: Double {
        Double(capturedSamples.count) / Double(poses.count)
    }

    var nextSuggestedPose: EnrollmentPose? {
        if capturedSamples[.center] == nil { return .center }
        return Self.ringPoses.first { capturedSamples[$0] == nil }
    }

    func beginScanning() {
        errorMessage = nil
        capturedSamples = [:]
        poseCaptureTimes = [:]
        completedAt = nil
        faceDetected = false
        liveQuality = 0
        headlineText = "Position your face in the frame"
        subtitleText = "Look straight at the camera to begin"
        stage = .scanning
        startCamera()
    }

    func resetAndRescan() {
        stopCamera()
        beginScanning()
    }

    func startCamera() {
        Task { [weak self] in
            guard let self else { return }
            let granted = await CameraManager.requestPermission()
            guard granted else {
                self.errorMessage = "Camera permission is required to set up Face ID."
                return
            }
            let preferredCam = SettingsStore.shared.settings.preferredCameraID
            self.camera.start(preferredDeviceID: preferredCam) { [weak self] pixelBuffer in
                guard let self else { return }
                let analysis = self.engine.analyze(pixelBuffer: pixelBuffer, includeQuality: true)
                Task { @MainActor [weak self] in
                    guard let self else { return }
                    guard self.stage == .scanning else { return }
                    if let analysis {
                        self.handleFrame(analysis)
                    } else {
                        self.faceDetected = false
                        self.liveQuality = 0
                        self.headlineText = "Position your face within the frame"
                        self.subtitleText = "Move closer and face your Mac camera"
                    }
                }
            }
        }
    }

    func stopCamera() {
        camera.stop()
    }

    private func handleFrame(_ analysis: DetectedFaceAnalysis) {
        guard !isComplete else { return }
        faceDetected = true
        liveQuality = analysis.captureQuality
        liveYaw = analysis.yawRadians
        livePitch = analysis.pitchRadians

        // Smooth head-tracking cursor for buttery 60fps ring highlight
        smoothedYaw = smoothedYaw * 0.65 + analysis.yawRadians * 0.35
        smoothedPitch = smoothedPitch * 0.65 + analysis.pitchRadians * 0.35

        if analysis.captureQuality < 0.24 {
            headlineText = "Move to better lighting"
            subtitleText = "Hold steady so Lookin can read your face clearly"
            return
        }

        let now = Date()
        let cooldownPassed = now.timeIntervalSince(lastCaptureTime) > 0.34

        // Step 1: Lock center pose first so user is framed cleanly
        if !isCenterCaptured {
            let yawDiff = abs(analysis.yawRadians - EnrollmentPose.center.targetYaw)
            let pitchDiff = abs(analysis.pitchRadians - EnrollmentPose.center.targetPitch)
            if yawDiff < 0.22 && pitchDiff < 0.22 && cooldownPassed {
                recordSample(for: .center, analysis: analysis, at: now)
                headlineText = "Move your head slowly to complete the circle"
                subtitleText = "1 of 9 angles captured"
            } else {
                headlineText = "Position your face in the frame"
                subtitleText = "Look straight at the camera"
            }
            return
        }

        // Step 2: Free-flow 360° iPhone-style capture — any remaining directional sector
        // lights up immediately as the user rolls their head smoothly in a circle.
        let remaining = Self.ringPoses.filter { capturedSamples[$0] == nil }
        if cooldownPassed {
            var bestPose: EnrollmentPose? = nil
            var bestDist: Double = .greatestFiniteMagnitude

            for pose in remaining {
                let dy = abs(analysis.yawRadians - pose.targetYaw)
                let dp = abs(analysis.pitchRadians - pose.targetPitch)
                if dy < 0.25 && dp < 0.24 {
                    let dist = hypot(dy, dp)
                    if dist < bestDist {
                        bestDist = dist
                        bestPose = pose
                    }
                }
            }

            if let matched = bestPose {
                recordSample(for: matched, analysis: analysis, at: now)
            }
        }

        if isComplete {
            completedAt = now
            headlineText = "Face ID Is Now Set Up"
            subtitleText = "Encrypted on-device with AES-256-GCM. No photos were saved."
            camera.stop()
            NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                stage = .complete
            }
        } else {
            headlineText = "Move your head slowly to complete the circle"
            if let next = nextSuggestedPose {
                subtitleText = "\(capturedSamples.count) of \(poses.count) captured · Try: \(next.rawValue)"
            } else {
                subtitleText = "\(capturedSamples.count) of \(poses.count) captured"
            }
        }
    }

    private func recordSample(for pose: EnrollmentPose, analysis: DetectedFaceAnalysis, at now: Date) {
        let sample = FaceEmbeddingSample(
            pose: pose,
            vector: analysis.embedding,
            captureQuality: analysis.captureQuality
        )
        capturedSamples[pose] = sample
        poseCaptureTimes[pose] = now
        lastCaptureTime = now
        lastPulseAt = now
        NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
    }

    func saveIdentity() -> Bool {
        let trimmed = identityName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmed.isEmpty ? "My Face" : trimmed
        let orderedSamples = poses.compactMap { capturedSamples[$0] }
        guard !orderedSamples.isEmpty else { return false }
        let identity = FaceIdentity(name: finalName, isEnabled: true, samples: orderedSamples)
        do {
            try VaultManager.shared.addIdentity(identity)
            LookinCoordinator.shared.updateStatusBanner()
            camera.stop()
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}

// MARK: - Official Apple-Style Face ID Setup Sheet

/// Focused, iPhone-inspired Face ID enrollment experience with a 64-tick radial
/// luminous progress ring, live 360° head-tracking glow, and encrypted on-device save.
public struct EnrollmentView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var vm = EnrollmentViewModel()

    private let appleBlue = Color(red: 0.04, green: 0.52, blue: 1.00)     // #0A84FF
    private let appleGreen = Color(red: 0.40, green: 0.91, blue: 0.47)    // #66E878
    private let appleMintCore = Color(red: 0.72, green: 1.00, blue: 0.75) // #B8FFBF

    public init() {}

    public var body: some View {
        ZStack {
            // Pure Apple OLED black canvas with subtle ambient depth
            Color.black.ignoresSafeArea()

            // Soft radial emerald ambient aura that grows with scan progress
            RadialGradient(
                colors: [
                    appleGreen.opacity(ambientGlowOpacity),
                    appleGreen.opacity(ambientGlowOpacity * 0.25),
                    Color.clear
                ],
                center: UnitPoint(x: 0.5, y: 0.43),
                startRadius: 20,
                endRadius: 240
            )
            .ignoresSafeArea()
            .animation(.easeInOut(duration: 0.5), value: vm.capturedSamples.count)

            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, 22)
                    .padding(.top, 18)

                Spacer(minLength: 10)

                // Center Hero Stage
                ZStack {
                    switch vm.stage {
                    case .intro:
                        introHeroRing
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    case .scanning:
                        scanningHeroRing
                            .transition(.opacity.combined(with: .scale(scale: 0.96)))
                    case .complete:
                        completeHeroRing
                            .transition(.opacity.combined(with: .scale(scale: 0.94)))
                    }
                }
                .frame(width: 320, height: 320)

                Spacer(minLength: 16)

                // Focused Apple Typography & Controls
                bottomSection
                    .padding(.horizontal, 34)
                    .padding(.bottom, 28)
            }
        }
        .frame(width: 460, height: 590)
        .preferredColorScheme(.dark)
        .onDisappear {
            vm.stopCamera()
        }
    }

    private var ambientGlowOpacity: Double {
        switch vm.stage {
        case .intro: return 0.05
        case .scanning: return 0.06 + vm.progressFraction * 0.14
        case .complete: return 0.22
        }
    }

    // MARK: - Top Bar

    private var topBar: some View {
        HStack {
            Button("Cancel") {
                vm.stopCamera()
                dismiss()
            }
            .buttonStyle(.plain)
            .font(.system(size: 15, weight: .regular))
            .foregroundStyle(appleBlue)

            Spacer()

            if vm.stage == .scanning {
                HStack(spacing: 6) {
                    Circle()
                        .fill(vm.faceDetected ? appleGreen : Color.white.opacity(0.35))
                        .frame(width: 6, height: 6)
                    Text("\(Int(vm.progressFraction * 100))%")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Color.white.opacity(0.75))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                )
            } else {
                HStack(spacing: 5) {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10.5, weight: .semibold))
                    Text("On-Device")
                        .font(.system(size: 11.5, weight: .medium))
                }
                .foregroundStyle(Color.white.opacity(0.45))
            }
        }
    }

    // MARK: - Stage 1: Intro Hero Ring (Official Apple Reference-Inspired)

    private var introHeroRing: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            ZStack {
                // 60 radial ticks with a smooth silver-to-emerald breathing sweep
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let tickCount = 60
                    let innerR: CGFloat = 116
                    let baseLen: CGFloat = 13
                    let sweepAngle = (t * 0.85).truncatingRemainder(dividingBy: .pi * 2)

                    for i in 0..<tickCount {
                        let angle = (Double(i) / Double(tickCount)) * .pi * 2 - .pi / 2
                        let rawDelta = abs(atan2(sin(angle - sweepAngle), cos(angle - sweepAngle)))
                        let wave = max(0.0, 1.0 - rawDelta / 0.85)
                        let smoothWave = wave * wave * (3 - 2 * wave)

                        let tickLen = baseLen + CGFloat(smoothWave) * 5.0
                        let p1 = CGPoint(
                            x: center.x + CGFloat(cos(angle)) * innerR,
                            y: center.y + CGFloat(sin(angle)) * innerR
                        )
                        let p2 = CGPoint(
                            x: center.x + CGFloat(cos(angle)) * (innerR + tickLen),
                            y: center.y + CGFloat(sin(angle)) * (innerR + tickLen)
                        )

                        var path = Path()
                        path.move(to: p1)
                        path.addLine(to: p2)

                        let strokeStyle = StrokeStyle(lineWidth: 2.6, lineCap: .round)
                        if smoothWave > 0.15 {
                            context.stroke(
                                path,
                                with: .color(appleGreen.opacity(0.25 + smoothWave * 0.55)),
                                style: strokeStyle
                            )
                        } else {
                            context.stroke(
                                path,
                                with: .color(Color.white.opacity(0.28 + smoothWave * 0.25)),
                                style: strokeStyle
                            )
                        }
                    }
                }
                .frame(width: 290, height: 290)

                // Soft inner ambient circle + precision Apple Face ID glyph
                Circle()
                    .fill(Color.white.opacity(0.03))
                    .frame(width: 196, height: 196)
                    .overlay(
                        Circle()
                            .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
                    )

                AppleFaceEmblemView(
                    color: Color.white.opacity(0.88),
                    accentGlow: appleGreen.opacity(0.25 + 0.12 * sin(t * 2.2))
                )
                .frame(width: 88, height: 88)
            }
        }
    }

    // MARK: - Stage 2: Live Circular Camera + 64-Tick Luminous Progress Ring

    private var scanningHeroRing: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let now = timeline.date
            let t = now.timeIntervalSinceReferenceDate
            let pulseAge = now.timeIntervalSince(vm.lastPulseAt)
            let snapFlash = pulseAge < 0.45 ? (1.0 - pulseAge / 0.45) : 0.0

            ZStack {
                // Continuous soft emerald glow ring behind the 64 ticks
                Circle()
                    .trim(from: 0, to: max(0.001, vm.progressFraction))
                    .stroke(
                        AngularGradient(
                            colors: [
                                appleGreen.opacity(0.45),
                                appleGreen.opacity(0.95),
                                appleMintCore.opacity(0.95),
                                appleGreen.opacity(0.55)
                            ],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 10, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 274, height: 274)
                    .blur(radius: 12)
                    .opacity(vm.progressFraction > 0 ? 0.65 : 0.0)
                    .animation(.easeOut(duration: 0.35), value: vm.progressFraction)

                // 64-Tick Official Apple Radial Progress Ring
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let tickCount = 64
                    let innerR: CGFloat = 123
                    let baseLen: CGFloat = 11.5
                    let activeLen: CGFloat = 19.5

                    // Live head direction angle on the circle (0 = 12 o'clock / Up)
                    let headMag = hypot(vm.smoothedYaw, vm.smoothedPitch)
                    let hasHeadTilt = vm.faceDetected && headMag > 0.055
                    let headClockAngle = atan2(vm.smoothedYaw, vm.smoothedPitch) // 0 = top, +pi/2 = right

                    for i in 0..<tickCount {
                        // Clock angle: 0 at 12 o'clock, increasing clockwise
                        let clockFraction = Double(i) / Double(tickCount)
                        let clockAngle = clockFraction * .pi * 2
                        let canvasAngle = clockAngle - .pi / 2

                        // Determine which of the 8 directional sectors this tick belongs to
                        // Sector 0 (.up) is centered at 0°, spanning [-22.5°, +22.5°]
                        let shifted = (clockFraction + 1.0 / 16.0).truncatingRemainder(dividingBy: 1.0)
                        let sectorIdx = Int(shifted * 8.0) % 8
                        let sectorPose = EnrollmentViewModel.ringPoses[sectorIdx]
                        let isSectorCaptured = vm.capturedSamples[sectorPose] != nil

                        // Calculate spring pop animation for freshly captured sector
                        var captureAge: Double = 99
                        if let capturedAt = vm.poseCaptureTimes[sectorPose] {
                            captureAge = max(0, now.timeIntervalSince(capturedAt))
                        }
                        let popEase = isSectorCaptured ? min(1.0, captureAge / 0.24) : 0.0
                        let overshoot = isSectorCaptured && captureAge < 0.32
                            ? sin((captureAge / 0.32) * .pi) * 3.2
                            : 0.0

                        // Live head-tracking proximity to this tick
                        var cursorBoost: Double = 0
                        if hasHeadTilt && vm.isCenterCaptured {
                            let delta = abs(atan2(sin(clockAngle - headClockAngle), cos(clockAngle - headClockAngle)))
                            if delta < 0.48 {
                                let norm = 1.0 - delta / 0.48
                                cursorBoost = norm * norm * (3 - 2 * norm)
                            }
                        }

                        // Center-lock breathing pulse before first pose is captured
                        let preCenterBreath = (!vm.isCenterCaptured && vm.faceDetected)
                            ? (0.5 + 0.5 * sin(t * 3.4 - Double(i) * 0.1))
                            : 0.0

                        let tickLen: CGFloat
                        let lineWidth: CGFloat
                        if isSectorCaptured {
                            tickLen = baseLen + CGFloat(popEase) * (activeLen - baseLen) + CGFloat(overshoot)
                            lineWidth = 3.1
                        } else if cursorBoost > 0.05 {
                            tickLen = baseLen + CGFloat(cursorBoost) * 4.5
                            lineWidth = 2.6 + CGFloat(cursorBoost) * 0.4
                        } else {
                            tickLen = baseLen + CGFloat(preCenterBreath) * 1.6
                            lineWidth = 2.4
                        }

                        let p1 = CGPoint(
                            x: center.x + CGFloat(cos(canvasAngle)) * innerR,
                            y: center.y + CGFloat(sin(canvasAngle)) * innerR
                        )
                        let p2 = CGPoint(
                            x: center.x + CGFloat(cos(canvasAngle)) * (innerR + tickLen),
                            y: center.y + CGFloat(sin(canvasAngle)) * (innerR + tickLen)
                        )

                        var tickPath = Path()
                        tickPath.move(to: p1)
                        tickPath.addLine(to: p2)

                        if isSectorCaptured {
                            // Soft phosphor glow pass
                            context.stroke(
                                tickPath,
                                with: .color(appleGreen.opacity(0.32)),
                                style: StrokeStyle(lineWidth: lineWidth + 3.4, lineCap: .round)
                            )
                            // Crisp Apple Face ID green tick
                            let coreColor = captureAge < 0.35 ? appleMintCore : appleGreen
                            context.stroke(
                                tickPath,
                                with: .color(coreColor),
                                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                            )
                        } else if cursorBoost > 0.12 {
                            // Live head-tracking highlight on uncaptured sector
                            context.stroke(
                                tickPath,
                                with: .color(Color.white.opacity(0.32 + cursorBoost * 0.62)),
                                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                            )
                        } else {
                            // Refined resting tick
                            let baseAlpha = vm.isCenterCaptured ? 0.24 : (0.20 + preCenterBreath * 0.18)
                            context.stroke(
                                tickPath,
                                with: .color(Color.white.opacity(baseAlpha)),
                                style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                            )
                        }
                    }
                }
                .frame(width: 312, height: 312)

                // Live Circular Camera Viewport
                ZStack {
                    CameraPreviewView(session: vm.camera.session)
                        .frame(width: 226, height: 226)
                        .clipShape(Circle())

                    // Subtle feathered radial vignette for optical depth
                    Circle()
                        .strokeBorder(
                            RadialGradient(
                                colors: [Color.clear, Color.black.opacity(0.45)],
                                center: .center,
                                startRadius: 88,
                                endRadius: 114
                            ),
                            lineWidth: 24
                        )
                        .frame(width: 226, height: 226)
                        .allowsHitTesting(false)

                    // Precision inner bezel ring + green snap flash on each captured angle
                    Circle()
                        .strokeBorder(
                            snapFlash > 0.02
                                ? appleGreen.opacity(0.35 + snapFlash * 0.65)
                                : (vm.faceDetected ? Color.white.opacity(0.18) : Color.white.opacity(0.10)),
                            lineWidth: snapFlash > 0.02 ? 2.5 : 1.25
                        )
                        .frame(width: 226, height: 226)

                    // Subtle framing guide when waiting for face detection
                    if !vm.faceDetected {
                        Circle()
                            .stroke(
                                Color.white.opacity(0.28 + 0.16 * sin(t * 3.0)),
                                style: StrokeStyle(lineWidth: 1.5, dash: [6, 6])
                            )
                            .frame(width: 158, height: 158)
                    }
                }
            }
        }
    }

    // MARK: - Stage 3: Complete Hero Ring + Animated Checkmark

    private var completeHeroRing: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { timeline in
            let now = timeline.date
            let elapsed = vm.completedAt.map { max(0, now.timeIntervalSince($0)) } ?? 1.0
            let checkProgress = min(1.0, max(0.0, (elapsed - 0.10) / 0.36))
            let rippleProgress = min(1.0, elapsed / 0.65)
            let breath = 0.5 + 0.5 * sin(now.timeIntervalSinceReferenceDate * 2.4)

            ZStack {
                // Celebratory luminous emerald halo
                Circle()
                    .stroke(appleGreen.opacity(0.48 + breath * 0.15), lineWidth: 14)
                    .frame(width: 266, height: 266)
                    .blur(radius: 16)

                // Expanding ripple wave
                if rippleProgress < 1.0 {
                    Circle()
                        .stroke(appleGreen.opacity((1.0 - rippleProgress) * 0.55), lineWidth: 2.5)
                        .frame(
                            width: 140 + CGFloat(rippleProgress) * 145,
                            height: 140 + CGFloat(rippleProgress) * 145
                        )
                }

                // All 64 ticks locked in luminous Apple Face ID Green
                Canvas { context, size in
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let tickCount = 64
                    let innerR: CGFloat = 118
                    let tickLen: CGFloat = 19.0

                    for i in 0..<tickCount {
                        let angle = (Double(i) / Double(tickCount)) * .pi * 2 - .pi / 2
                        let p1 = CGPoint(
                            x: center.x + CGFloat(cos(angle)) * innerR,
                            y: center.y + CGFloat(sin(angle)) * innerR
                        )
                        let p2 = CGPoint(
                            x: center.x + CGFloat(cos(angle)) * (innerR + tickLen),
                            y: center.y + CGFloat(sin(angle)) * (innerR + tickLen)
                        )
                        var p = Path()
                        p.move(to: p1)
                        p.addLine(to: p2)

                        context.stroke(
                            p,
                            with: .color(appleGreen.opacity(0.32)),
                            style: StrokeStyle(lineWidth: 6.2, lineCap: .round)
                        )
                        context.stroke(
                            p,
                            with: .color(appleGreen),
                            style: StrokeStyle(lineWidth: 3.0, lineCap: .round)
                        )
                    }
                }
                .frame(width: 304, height: 304)

                // Inner dark OLED circle + animated Apple Checkmark
                Circle()
                    .fill(Color.black)
                    .frame(width: 212, height: 212)
                    .overlay(
                        Circle()
                            .strokeBorder(appleGreen.opacity(0.28), lineWidth: 1.5)
                    )

                AppleCheckmarkShape()
                    .trim(from: 0, to: checkProgress)
                    .stroke(
                        appleGreen,
                        style: StrokeStyle(lineWidth: 6.5, lineCap: .round, lineJoin: .round)
                    )
                    .shadow(color: appleGreen.opacity(0.65), radius: 10)
                    .frame(width: 66, height: 66)
            }
        }
    }

    // MARK: - Bottom Typography & Actions

    @ViewBuilder
    private var bottomSection: some View {
        switch vm.stage {
        case .intro:
            VStack(spacing: 14) {
                Text("Set Up Face ID")
                    .font(.system(size: 25, weight: .bold))
                    .foregroundStyle(.white)

                Text("Position your face in the camera frame, then move your head slowly in a circle to capture all angles.")
                    .font(.system(size: 13.5))
                    .foregroundStyle(Color.white.opacity(0.62))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 350)

                // Clean Apple-style dark pill input for Identity Name
                HStack(spacing: 9) {
                    Image(systemName: "person.fill")
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Color.white.opacity(0.45))
                    TextField("Identity Name (e.g. Suman)", text: $vm.identityName)
                        .textFieldStyle(.plain)
                        .font(.system(size: 13.5, weight: .medium))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(width: 280)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Color.white.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(Color.white.opacity(0.12), lineWidth: 0.75)
                )
                .padding(.top, 4)

                Button {
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.86)) {
                        vm.beginScanning()
                    }
                } label: {
                    Text("Get Started")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 280, height: 42)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(appleBlue)
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }

        case .scanning:
            VStack(spacing: 10) {
                Text(vm.headlineText)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .animation(.easeInOut(duration: 0.2), value: vm.headlineText)

                Text(vm.subtitleText)
                    .font(.system(size: 13))
                    .foregroundStyle(Color.white.opacity(0.58))
                    .multilineTextAlignment(.center)
                    .animation(.easeInOut(duration: 0.2), value: vm.subtitleText)

                if let errorMessage = vm.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color(red: 1.0, green: 0.27, blue: 0.23))
                        .padding(.top, 4)
                }

                // Subtle 9-dot progress indicator bar
                HStack(spacing: 6) {
                    ForEach(0..<vm.poses.count, id: \.self) { idx in
                        let pose = vm.poses[idx]
                        let done = vm.capturedSamples[pose] != nil
                        Capsule()
                            .fill(done ? appleGreen : Color.white.opacity(0.18))
                            .frame(width: done ? 16 : 6, height: 4)
                            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: done)
                    }
                }
                .padding(.top, 10)
            }

        case .complete:
            VStack(spacing: 12) {
                Text("Face ID Is Now Set Up")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(.white)

                Text("Your biometric profile is encrypted on-device with AES-256-GCM. No photos were stored.")
                    .font(.system(size: 13))
                    .foregroundStyle(Color.white.opacity(0.60))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 340)

                if let errorMessage = vm.errorMessage {
                    Text(errorMessage)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color(red: 1.0, green: 0.27, blue: 0.23))
                }

                Button {
                    if vm.saveIdentity() {
                        dismiss()
                    }
                } label: {
                    Text("Done")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 280, height: 42)
                        .background(
                            RoundedRectangle(cornerRadius: 11, style: .continuous)
                                .fill(appleBlue)
                        )
                }
                .buttonStyle(.plain)
                .padding(.top, 8)

                Button("Scan Again") {
                    withAnimation(.easeInOut(duration: 0.25)) {
                        vm.resetAndRescan()
                    }
                }
                .buttonStyle(.plain)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Color.white.opacity(0.55))
                .padding(.top, 2)
            }
        }
    }
}

// MARK: - Precision Apple Face ID Emblem & Checkmark Shapes

private struct AppleFaceEmblemView: View {
    let color: Color
    let accentGlow: Color

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let lineW = max(3.2, w * 0.052)
            let style = StrokeStyle(lineWidth: lineW, lineCap: .round, lineJoin: .round)

            // Outer circular face contour (official iOS "How to Set Up Face ID" glyph)
            let circleRect = CGRect(x: lineW, y: lineW, width: w - lineW * 2, height: h - lineW * 2)
            let circlePath = Path(ellipseIn: circleRect)

            // Eyes
            var features = Path()
            let eyeY1 = h * 0.36
            let eyeY2 = h * 0.47
            features.move(to: CGPoint(x: w * 0.35, y: eyeY1))
            features.addLine(to: CGPoint(x: w * 0.35, y: eyeY2))
            features.move(to: CGPoint(x: w * 0.65, y: eyeY1))
            features.addLine(to: CGPoint(x: w * 0.65, y: eyeY2))

            // Classic Apple L-shaped nose
            features.move(to: CGPoint(x: w * 0.51, y: h * 0.35))
            features.addLine(to: CGPoint(x: w * 0.51, y: h * 0.53))
            features.addQuadCurve(
                to: CGPoint(x: w * 0.45, y: h * 0.57),
                control: CGPoint(x: w * 0.51, y: h * 0.57)
            )

            // Smooth Apple smile
            features.move(to: CGPoint(x: w * 0.37, y: h * 0.67))
            features.addQuadCurve(
                to: CGPoint(x: w * 0.63, y: h * 0.67),
                control: CGPoint(x: w * 0.50, y: h * 0.77)
            )

            // Subtle ambient glow
            context.stroke(circlePath, with: .color(accentGlow), style: StrokeStyle(lineWidth: lineW + 4, lineCap: .round))
            context.stroke(circlePath, with: .color(color), style: style)
            context.stroke(features, with: .color(color), style: style)
        }
    }
}

private struct AppleCheckmarkShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width
        let h = rect.height
        path.move(to: CGPoint(x: w * 0.16, y: h * 0.52))
        path.addLine(to: CGPoint(x: w * 0.40, y: h * 0.76))
        path.addLine(to: CGPoint(x: w * 0.85, y: h * 0.24))
        return path
    }
}
