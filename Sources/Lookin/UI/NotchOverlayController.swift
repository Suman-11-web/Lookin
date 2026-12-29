import AppKit
import SwiftUI
import simd

/// Hardware notch dimensions detected from NSScreen (e.g. 3.4 cm MacBook notch ~196–212 pt).
struct HardwareNotchMetrics: Equatable {
    let hasHardwareNotch: Bool
    let notchWidth: CGFloat
    let notchHeight: CGFloat

    static func detect(for screen: NSScreen) -> HardwareNotchMetrics {
        let topInset = screen.safeAreaInsets.top
        if topInset > 0,
           let left = screen.auxiliaryTopLeftArea,
           let right = screen.auxiliaryTopRightArea {
            let gap = screen.frame.width - left.width - right.width
            let clampedWidth = max(192, min(240, gap))
            let clampedHeight = max(32, min(42, topInset))
            return HardwareNotchMetrics(
                hasHardwareNotch: true,
                notchWidth: clampedWidth,
                notchHeight: clampedHeight
            )
        }
        return HardwareNotchMetrics(
            hasHardwareNotch: false,
            notchWidth: 132,
            notchHeight: 34
        )
    }
}

/// Controls the floating MacBook-Notch / iPhone Dynamic Island Face ID HUD window.
@MainActor
public final class NotchOverlayController {
    private var panel: NSPanel?
    private let viewModel = NotchViewModel()
    private var hideWorkItem: DispatchWorkItem?
    public var onHoverRetry: (() -> Void)?

    public init() {}

    public func show(state: NotchScanState) {
        hideWorkItem?.cancel()
        hideWorkItem = nil
        viewModel.onHoverRetry = onHoverRetry

        let screen = NSScreen.main ?? NSScreen.screens.first
        if let screen {
            viewModel.notch = HardwareNotchMetrics.detect(for: screen)
        }

        if panel == nil {
            createPanel()
        }
        positionAtNotch()
        panel?.orderFrontRegardless()

        let wasHidden = (viewModel.state == .hidden || !viewModel.isVisible)
        if wasHidden {
            viewModel.isVisible = true
            viewModel.isExpanded = false
            viewModel.transition(to: state)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.035) { [weak self] in
                guard let self, self.viewModel.isVisible else { return }
                withAnimation(.spring(response: 0.44, dampingFraction: 0.74)) {
                    self.viewModel.isExpanded = true
                }
            }
        } else {
            withAnimation(.spring(response: 0.40, dampingFraction: 0.78)) {
                viewModel.isExpanded = true
                viewModel.transition(to: state)
            }
        }
    }

    public func hide() {
        hideWorkItem?.cancel()
        guard panel != nil else { return }

        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            viewModel.isExpanded = false
        }

        let item = DispatchWorkItem { [weak self] in
            guard let self else { return }
            withAnimation(.easeOut(duration: 0.16)) {
                self.viewModel.isVisible = false
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { [weak self] in
                guard let self, !self.viewModel.isVisible else { return }
                self.viewModel.state = .hidden
                self.panel?.orderOut(nil)
            }
        }
        hideWorkItem = item
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32, execute: item)
    }

    private func createPanel() {
        let contentView = DynamicIslandFaceIDView(viewModel: viewModel)
        let hosting = NSHostingView(rootView: contentView)
        hosting.frame = NSRect(x: 0, y: 0, width: 320, height: 240)

        let p = NSPanel(
            contentRect: hosting.frame,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        p.isOpaque = false
        p.backgroundColor = .clear
        p.hasShadow = false
        p.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.maximumWindow)))
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        p.ignoresMouseEvents = false
        p.contentView = hosting
        self.panel = p
        p.orderFrontRegardless()
        SkyLightBridge.shared.attachToLockScreen(p)
    }

    private func positionAtNotch() {
        guard let panel, let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let frame = screen.frame
        let width: CGFloat = 320
        let height: CGFloat = 240
        let x = frame.midX - width / 2
        let y = frame.maxY - height
        panel.setFrame(NSRect(x: x, y: y, width: width, height: height), display: true)
    }
}

// MARK: - View Model

@MainActor
final class NotchViewModel: ObservableObject {
    @Published var state: NotchScanState = .hidden
    @Published var isVisible: Bool = false
    @Published var isExpanded: Bool = false
    @Published var notch: HardwareNotchMetrics = HardwareNotchMetrics(
        hasHardwareNotch: true,
        notchWidth: 204,
        notchHeight: 34
    )
    @Published var stateEnteredAt: TimeInterval = Date().timeIntervalSinceReferenceDate
    var onHoverRetry: (() -> Void)?

    func transition(to newState: NotchScanState) {
        let kindChanged = stateKind(state) != stateKind(newState)
        state = newState
        if kindChanged {
            stateEnteredAt = Date().timeIntervalSinceReferenceDate
        }
    }

    private func stateKind(_ s: NotchScanState) -> Int {
        switch s {
        case .hidden: return 0
        case .idle: return 1
        case .scanning: return 2
        case .verified: return 3
        case .spoofDetected: return 4
        case .failed: return 5
        case .pausedUntrusted: return 6
        }
    }
}

// MARK: - Pure Apple Face ID Palette

private enum AppleFaceIDPalette {
    static let islandBlack = Color.black
    /// Iconic Apple Face ID luminous mint-emerald green (#66E878)
    static let green = Color(red: 0.40, green: 0.91, blue: 0.47)
    /// Specular front-hemisphere highlight (#B8FFBF)
    static let greenSpecular = Color(red: 0.72, green: 1.00, blue: 0.75)
    /// Rich emerald phosphor halo (#2ED650)
    static let greenGlow = Color(red: 0.18, green: 0.84, blue: 0.31)
    /// Deep rear-hemisphere shadow green (#1B6E2E)
    static let greenDeep = Color(red: 0.15, green: 0.56, blue: 0.24)
    /// Authentic iOS system red (#FF453A)
    static let red = Color(red: 1.0, green: 0.27, blue: 0.23)
    /// Authentic iOS system amber (#FF9F0A)
    static let amber = Color(red: 1.0, green: 0.62, blue: 0.04)
}

// MARK: - Seamless MacBook Notch Shape (with subtle concave top ears)

private struct SeamlessNotchShape: Shape {
    var topEarRadius: CGFloat
    var bottomCornerRadius: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(topEarRadius, bottomCornerRadius) }
        set {
            topEarRadius = newValue.first
            bottomCornerRadius = newValue.second
        }
    }

    func path(in rect: CGRect) -> Path {
        let ear = max(0, min(topEarRadius, rect.width * 0.12))
        let br = max(0, min(bottomCornerRadius, min((rect.width - ear * 2) / 2, rect.height - ear)))

        var p = Path()
        p.move(to: CGPoint(x: rect.minX, y: rect.minY))
        p.addQuadCurve(
            to: CGPoint(x: rect.minX + ear, y: rect.minY + ear),
            control: CGPoint(x: rect.minX + ear, y: rect.minY)
        )
        p.addLine(to: CGPoint(x: rect.minX + ear, y: rect.maxY - br))
        p.addQuadCurve(
            to: CGPoint(x: rect.minX + ear + br, y: rect.maxY),
            control: CGPoint(x: rect.minX + ear, y: rect.maxY)
        )
        p.addLine(to: CGPoint(x: rect.maxX - ear - br, y: rect.maxY))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX - ear, y: rect.maxY - br),
            control: CGPoint(x: rect.maxX - ear, y: rect.maxY)
        )
        p.addLine(to: CGPoint(x: rect.maxX - ear, y: rect.minY + ear))
        p.addQuadCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY),
            control: CGPoint(x: rect.maxX - ear, y: rect.minY)
        )
        p.closeSubpath()
        return p
    }
}

// MARK: - Dynamic Island / MacBook Notch Face ID View

struct DynamicIslandFaceIDView: View {
    @ObservedObject var viewModel: NotchViewModel

    private var isError: Bool {
        switch viewModel.state {
        case .failed, .spoofDetected: return true
        default: return false
        }
    }

    private var isPaused: Bool {
        if case .pausedUntrusted = viewModel.state { return true }
        return false
    }

    private var hasNotch: Bool { viewModel.notch.hasHardwareNotch }

    private var containerWidth: CGFloat {
        if hasNotch {
            let earAllowance: CGFloat = 24
            if !viewModel.isExpanded {
                return viewModel.notch.notchWidth + earAllowance
            }
            return max(viewModel.notch.notchWidth + earAllowance + 18, 240)
        } else {
            guard viewModel.isExpanded else { return 132 }
            return (isError || isPaused) ? 174 : 158
        }
    }

    private var containerHeight: CGFloat {
        if hasNotch {
            if !viewModel.isExpanded {
                return viewModel.notch.notchHeight
            }
            let contentZone: CGFloat = (isError || isPaused) ? 144 : 134
            return viewModel.notch.notchHeight + contentZone
        } else {
            guard viewModel.isExpanded else { return 34 }
            return (isError || isPaused) ? 168 : 158
        }
    }

    var body: some View {
        // Uncapped TimelineView(.animation) -> silky native 120Hz ProMotion / 60Hz rendering
        TimelineView(.animation) { timeline in
            let now = timeline.date.timeIntervalSinceReferenceDate
            let elapsed = max(0, now - viewModel.stateEnteredAt)

            let shakeOffset: CGFloat = {
                guard isError && viewModel.isExpanded && elapsed < 0.90 else { return 0 }
                return CGFloat(sin(elapsed * 34.0) * exp(-elapsed * 4.0) * 9.0)
            }()

            ZStack(alignment: .top) {
                if viewModel.isVisible {
                    islandContainer(now: now, elapsed: elapsed)
                        .frame(width: containerWidth, height: containerHeight)
                        .padding(.top, hasNotch ? 0 : 8)
                        .offset(x: shakeOffset)
                        .onHover { hovering in
                            if hovering, case .failed = viewModel.state {
                                viewModel.onHoverRetry?()
                            }
                        }
                        .transition(.opacity)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
    }

    @ViewBuilder
    private func islandContainer(now: TimeInterval, elapsed: TimeInterval) -> some View {
        ZStack(alignment: .top) {
            if hasNotch {
                SeamlessNotchShape(
                    topEarRadius: 12,
                    bottomCornerRadius: viewModel.isExpanded ? 36 : 12
                )
                .fill(AppleFaceIDPalette.islandBlack)
                .shadow(color: .black.opacity(viewModel.isExpanded ? 0.58 : 0.0), radius: 22, y: 10)
            } else {
                let cr: CGFloat = viewModel.isExpanded ? 38 : 17
                RoundedRectangle(cornerRadius: cr, style: .continuous)
                    .fill(AppleFaceIDPalette.islandBlack)
                    .overlay(
                        RoundedRectangle(cornerRadius: cr, style: .continuous)
                            .strokeBorder(Color.white.opacity(0.07), lineWidth: 0.75)
                    )
                    .shadow(color: .black.opacity(0.55), radius: 22, y: 10)
            }

            if viewModel.isExpanded {
                VStack(spacing: 6) {
                    AppleFaceIDAnimationCanvas(
                        state: viewModel.state,
                        time: now,
                        elapsed: elapsed
                    )
                    .frame(width: 112, height: 112)

                    if let caption = errorOrStatusCaption {
                        Text(caption)
                            .font(.system(size: 11.5, weight: .medium, design: .rounded))
                            .foregroundStyle(isError ? AppleFaceIDPalette.red : Color.white.opacity(0.84))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .padding(.horizontal, 18)
                    }
                }
                .padding(.top, hasNotch ? (viewModel.notch.notchHeight + 6) : (isError || isPaused ? 16 : 23))
                .transition(.scale(scale: 0.72, anchor: .top).combined(with: .opacity))
            }
        }
    }

    private var errorOrStatusCaption: String? {
        switch viewModel.state {
        case .failed(let reason): return reason
        case .spoofDetected: return "Spoof Blocked"
        case .pausedUntrusted(let net): return "Paused · \(net)"
        default: return nil
        }
    }
}

// MARK: - 120 FPS Official-Style Apple Face ID Canvas
// Face ID Lock-On -> Quaternion 3D Volumetric Gyroscope Rings (7-Echo Motion Smear + Specular Depth) -> Animated Checkmark

private struct AppleFaceIDAnimationCanvas: View {
    let state: NotchScanState
    let time: TimeInterval
    let elapsed: TimeInterval

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let radius = min(size.width, size.height) * 0.34

            switch state {
            case .scanning:
                // Default Apple green Face ID glyph stays on screen until face identification hits 100%
                let lockScale = 0.90 + 0.10 * easeOutBack(min(1.0, elapsed / 0.28))
                let breath = 1.0 + 0.022 * sin(time * 3.4)
                drawFaceIDGlyph(
                    in: &context,
                    center: center,
                    boxSize: radius * 1.94 * lockScale * breath,
                    color: AppleFaceIDPalette.green,
                    time: time,
                    elapsed: elapsed,
                    isWrong: false,
                    animateLook: true
                )

            case .verified:
                // Snappy Apple Face ID sequence after 100% match:
                // 0.00s - 0.10s: Instant smooth morph from Face ID glyph into 3D gyroscope rings
                // 0.06s - 0.48s: Fast, buttery 120fps Quaternion 3D spin with eased momentum burst
                // 0.48s - 0.66s: Crisp quaternion-slerp snap into the verified circle
                // 0.58s - 0.86s: Bold animated checkmark ("right mark") draws with subtle ripple
                let ringFadeIn = smoothstep(0.0, 0.10, elapsed)
                let glyphFadeOut = 1.0 - ringFadeIn

                if glyphFadeOut > 0.01 {
                    var gCtx = context
                    gCtx.opacity = glyphFadeOut
                    drawFaceIDGlyph(
                        in: &gCtx,
                        center: center,
                        boxSize: radius * 1.94 * (1.0 - 0.20 * ringFadeIn),
                        color: AppleFaceIDPalette.green,
                        time: time,
                        elapsed: elapsed,
                        isWrong: false,
                        animateLook: false
                    )
                }

                let spinDuration = 0.48
                let converge = smoothstep(spinDuration, spinDuration + 0.18, elapsed)
                let checkElapsed = max(0.0, elapsed - (spinDuration + 0.10))
                let checkProgress = easeOutCubic(clamp(checkElapsed / 0.28, 0, 1))
                let popWindow = clamp((elapsed - spinDuration) / 0.30, 0, 1)
                let popScale = 1.0 + 0.075 * sin(popWindow * .pi)

                // Eased spin time so the 0.48s burst feels silky, complete, and naturally decelerated
                let spinT = clamp(elapsed / spinDuration, 0.0, 1.0)
                let easedSpinTime = spinT * 1.15 + 0.22 * sin(spinT * .pi)

                if ringFadeIn > 0.01 {
                    var rCtx = context
                    rCtx.opacity = ringFadeIn
                    if elapsed < spinDuration {
                        drawOfficialApple3DOrbitalRings(
                            in: &rCtx,
                            center: center,
                            radius: radius * (0.88 + 0.12 * ringFadeIn),
                            time: easedSpinTime,
                            progress: spinT
                        )
                    } else if converge < 0.99 {
                        drawConvergingAppleRings(
                            in: &rCtx,
                            center: center,
                            radius: radius * popScale,
                            time: 1.15 + (elapsed - spinDuration) * 0.45,
                            converge: converge
                        )
                    } else {
                        drawVerifiedCircleAndAnimatedCheck(
                            in: &rCtx,
                            center: center,
                            radius: radius * popScale,
                            checkProgress: checkProgress,
                            elapsed: max(0.0, elapsed - spinDuration)
                        )
                    }
                }

            case .failed, .spoofDetected:
                // Inner 2 eyes, nose, and wrong mouth shake left-right out of phase with the shaking outline
                drawFaceIDGlyph(
                    in: &context,
                    center: center,
                    boxSize: radius * 1.88,
                    color: AppleFaceIDPalette.red,
                    time: time,
                    elapsed: elapsed,
                    isWrong: true,
                    animateLook: false
                )

            case .pausedUntrusted:
                drawFaceIDGlyph(
                    in: &context,
                    center: center,
                    boxSize: radius * 1.82,
                    color: AppleFaceIDPalette.amber,
                    time: time,
                    elapsed: elapsed,
                    isWrong: false,
                    animateLook: false
                )

            default:
                drawFaceIDGlyph(
                    in: &context,
                    center: center,
                    boxSize: radius * 1.90,
                    color: AppleFaceIDPalette.green,
                    time: time,
                    elapsed: elapsed,
                    isWrong: false,
                    animateLook: false
                )
            }
        }
    }

    // MARK: - 1. Apple Face ID Lock-On Glyph

    private func drawFaceIDGlyph(
        in context: inout GraphicsContext,
        center: CGPoint,
        boxSize: CGFloat,
        color: Color,
        time: TimeInterval,
        elapsed: TimeInterval,
        isWrong: Bool,
        animateLook: Bool
    ) {
        let half = boxSize / 2
        let arm = boxSize * 0.27
        let cornerR = boxSize * 0.24

        // Out-of-phase damped right-left shake for the outer brackets vs. inner eyes/nose/mouth on failure
        let wrongDecay = isWrong ? exp(-min(elapsed, 2.0) * 2.6) : 0.0
        let outerShakeX: CGFloat = isWrong ? CGFloat(sin(elapsed * 32.0) * wrongDecay * 4.5) : 0
        let innerShakeX: CGFloat = isWrong ? CGFloat(sin(elapsed * 32.0 + 0.55) * wrongDecay * 9.5) : 0
        let innerShakeY: CGFloat = isWrong ? CGFloat(abs(sin(elapsed * 16.0)) * wrongDecay * 1.4) : 0

        let bCenter = CGPoint(x: center.x + outerShakeX, y: center.y)
        let minX = bCenter.x - half
        let maxX = bCenter.x + half
        let minY = bCenter.y - half
        let maxY = bCenter.y + half

        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 9))
            let glowRect = CGRect(x: minX, y: minY, width: boxSize, height: boxSize)
            layer.stroke(
                Path(roundedRect: glowRect, cornerRadius: cornerR),
                with: .color(color.opacity(0.24)),
                style: StrokeStyle(lineWidth: 5.5)
            )
        }

        var brackets = Path()
        brackets.move(to: CGPoint(x: minX, y: minY + arm))
        brackets.addLine(to: CGPoint(x: minX, y: minY + cornerR))
        brackets.addQuadCurve(to: CGPoint(x: minX + cornerR, y: minY), control: CGPoint(x: minX, y: minY))
        brackets.addLine(to: CGPoint(x: minX + arm, y: minY))

        brackets.move(to: CGPoint(x: maxX - arm, y: minY))
        brackets.addLine(to: CGPoint(x: maxX - cornerR, y: minY))
        brackets.addQuadCurve(to: CGPoint(x: maxX, y: minY + cornerR), control: CGPoint(x: maxX, y: minY))
        brackets.addLine(to: CGPoint(x: maxX, y: minY + arm))

        brackets.move(to: CGPoint(x: maxX, y: maxY - arm))
        brackets.addLine(to: CGPoint(x: maxX, y: maxY - cornerR))
        brackets.addQuadCurve(to: CGPoint(x: maxX - cornerR, y: maxY), control: CGPoint(x: maxX, y: maxY))
        brackets.addLine(to: CGPoint(x: maxX - arm, y: maxY))

        brackets.move(to: CGPoint(x: minX + arm, y: maxY))
        brackets.addLine(to: CGPoint(x: minX + cornerR, y: maxY))
        brackets.addQuadCurve(to: CGPoint(x: minX, y: maxY - cornerR), control: CGPoint(x: minX, y: maxY))
        brackets.addLine(to: CGPoint(x: minX, y: maxY - arm))

        // Thick rounded Apple Face ID brackets matching reference glyph
        context.stroke(brackets, with: .color(color), style: StrokeStyle(lineWidth: 5.0, lineCap: .round, lineJoin: .round))

        let lookX: CGFloat = isWrong ? innerShakeX : (animateLook ? CGFloat(sin(time * 2.8) * 1.4) : 0)
        let lookY: CGFloat = isWrong ? innerShakeY : (animateLook ? CGFloat(cos(time * 2.1) * 0.8) : 0)

        let fCenter = CGPoint(x: center.x + lookX, y: center.y + lookY)

        var face = Path()
        // Left eye
        let eyeTop = fCenter.y - boxSize * 0.165
        let eyeBot = fCenter.y - boxSize * 0.045
        face.move(to: CGPoint(x: fCenter.x - boxSize * 0.175, y: eyeTop))
        face.addLine(to: CGPoint(x: fCenter.x - boxSize * 0.175, y: eyeBot))
        // Right eye
        face.move(to: CGPoint(x: fCenter.x + boxSize * 0.175, y: eyeTop))
        face.addLine(to: CGPoint(x: fCenter.x + boxSize * 0.175, y: eyeBot))
        // Nose (L-shaped)
        face.move(to: CGPoint(x: fCenter.x, y: fCenter.y - boxSize * 0.165))
        face.addLine(to: CGPoint(x: fCenter.x, y: fCenter.y + boxSize * 0.055))
        face.addLine(to: CGPoint(x: fCenter.x - boxSize * 0.06, y: fCenter.y + boxSize * 0.055))

        // Mouth: smooth Apple smile normally, downturned wrong frown when rejected
        if isWrong {
            face.move(to: CGPoint(x: fCenter.x - boxSize * 0.155, y: fCenter.y + boxSize * 0.235))
            face.addQuadCurve(
                to: CGPoint(x: fCenter.x + boxSize * 0.155, y: fCenter.y + boxSize * 0.235),
                control: CGPoint(x: fCenter.x, y: fCenter.y + boxSize * 0.115)
            )
        } else {
            face.move(to: CGPoint(x: fCenter.x - boxSize * 0.165, y: fCenter.y + boxSize * 0.165))
            face.addQuadCurve(
                to: CGPoint(x: fCenter.x + boxSize * 0.165, y: fCenter.y + boxSize * 0.165),
                control: CGPoint(x: fCenter.x, y: fCenter.y + boxSize * 0.30)
            )
        }

        context.stroke(face, with: .color(color), style: StrokeStyle(lineWidth: 4.6, lineCap: .round, lineJoin: .round))
    }

    // MARK: - 2. Official Apple-Style Quaternion 3D Volumetric Orbital Ring Engine

    private struct AppleOrbitRing {
        let radiusScale: CGFloat
        let quat: simd_quatd
        let twistWave: Double   // Subtle organic toroidal warp
        let baseWidth: CGFloat
        let opacity: Double
        let hasSpecularCore: Bool
    }

    /// Generates 4 coupled quaternion-rotated 3D orbital rings with Apple's signature
    /// non-linear angular momentum bursts (whip-through edge-on acceleration + smooth precession).
    private func appleOrbitRings(at t: Double, speedScale: Double) -> [AppleOrbitRing] {
        // Non-linear Apple easing wave: creates rhythmic whip-through bursts like iOS Face ID
        let base = t * 3.85 * speedScale
        let whipA = base + 0.42 * sin(base * 1.4)
        let whipB = base * 1.24 - 0.36 * cos(base * 1.15)
        let precess = base * 0.58

        // Ring 1: Anchored Outer Silhouette Rim (gently breathes & tilts in 3D so the sphere stays cohesive)
        let qRim = simd_quatd(angle: 0.24 * sin(precess * 1.1), axis: simd_normalize(SIMD3<Double>(1, 0.35, 0)))
                 * simd_quatd(angle: 0.22 * cos(precess * 0.9), axis: simd_normalize(SIMD3<Double>(0, 1, 0.2)))

        // Ring 2: High-Speed Meridional Coin-Spin Ring (creates the signature glowing edge-on slit in video 00:04!)
        let qMeridian = simd_quatd(angle: 0.38 * sin(precess * 0.85), axis: SIMD3<Double>(0, 0, 1))
                      * simd_quatd(angle: whipA * 1.15, axis: SIMD3<Double>(0, 1, 0))
                      * simd_quatd(angle: 0.26 * cos(precess * 1.2), axis: SIMD3<Double>(1, 0, 0))

        // Ring 3: Orthogonal Precessing Equatorial Ring (golden-ratio coupled tumble like video 00:01!)
        let qEquatorial = simd_quatd(angle: -0.45 * cos(precess * 0.72), axis: SIMD3<Double>(0, 0, 1))
                        * simd_quatd(angle: whipB * 0.92 + .pi / 2.0, axis: SIMD3<Double>(1, 0, 0))
                        * simd_quatd(angle: base * 0.76, axis: SIMD3<Double>(0, 1, 0))

        // Ring 4: Fast Inner Counter-Spinning Gyroscopic Filament (adds complex multi-layer Apple depth)
        let qInner = simd_quatd(angle: -whipA * 1.48 + 0.9, axis: simd_normalize(SIMD3<Double>(0.55, 0.82, 0.15)))
                   * simd_quatd(angle: base * 1.12, axis: simd_normalize(SIMD3<Double>(0.8, -0.4, 0.45)))

        return [
            AppleOrbitRing(radiusScale: 1.00, quat: qRim,        twistWave: 0.015, baseWidth: 4.1, opacity: 0.94, hasSpecularCore: true),
            AppleOrbitRing(radiusScale: 0.98, quat: qMeridian,   twistWave: 0.032, baseWidth: 4.3, opacity: 1.00, hasSpecularCore: true),
            AppleOrbitRing(radiusScale: 0.96, quat: qEquatorial, twistWave: 0.028, baseWidth: 3.9, opacity: 0.92, hasSpecularCore: true),
            AppleOrbitRing(radiusScale: 0.84, quat: qInner,      twistWave: 0.045, baseWidth: 2.9, opacity: 0.74, hasSpecularCore: false)
        ]
    }

    private func drawOfficialApple3DOrbitalRings(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        time: TimeInterval,
        progress: Double
    ) {
        let speedScale = 1.0 + progress * 0.35

        // LAYER 1: Volumetric Fresnel Spherical Halo (makes the rings float on an invisible glowing 3D orb)
        let breath = 0.5 + 0.5 * sin(time * 4.2)
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 15))
            let orbR = radius * (0.94 + 0.06 * breath)
            let orbRect = CGRect(x: center.x - orbR, y: center.y - orbR, width: orbR * 2, height: orbR * 2)
            layer.fill(
                Path(ellipseIn: orbRect),
                with: .radialGradient(
                    Gradient(colors: [
                        AppleFaceIDPalette.greenGlow.opacity(0.08 + 0.05 * breath),
                        AppleFaceIDPalette.greenGlow.opacity(0.24 + 0.06 * breath),
                        Color.clear
                    ]),
                    center: center,
                    startRadius: radius * 0.25,
                    endRadius: orbR * 1.18
                )
            )
        }

        // LAYER 2: GPU-Optimized 2-Pass Batched Motion-Blur Phosphor Fan (replaces 7 offscreen blur passes -> locked 120fps!)
        // Pass 2A: Wide soft outer ribbon wake (4 stepped trail echoes in a single blur layer)
        let outerEchoes: [(dt: Double, opacity: Double, widthDelta: CGFloat)] = [
            (-0.150, 0.08, 2.4),
            (-0.110, 0.13, 2.0),
            (-0.075, 0.19, 1.6),
            (-0.045, 0.25, 1.2)
        ]
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 6.5))
            for echo in outerEchoes {
                let rings = appleOrbitRings(at: time + echo.dt, speedScale: speedScale)
                for (idx, ring) in rings.enumerated() where idx > 0 {
                    let path = projectedQuatRingPath(
                        center: center,
                        radius: radius * ring.radiusScale,
                        quat: ring.quat,
                        twistWave: ring.twistWave,
                        time: time + echo.dt,
                        segments: 36
                    )
                    layer.stroke(
                        path,
                        with: .color(AppleFaceIDPalette.greenGlow.opacity(echo.opacity * ring.opacity)),
                        style: StrokeStyle(lineWidth: ring.baseWidth + echo.widthDelta, lineCap: .round)
                    )
                }
            }
        }

        // Pass 2B: Tight crisp near-wake halo (2 fast echoes in a single sharp blur layer)
        let nearEchoes: [(dt: Double, opacity: Double, widthDelta: CGFloat)] = [
            (-0.025, 0.28, 1.0),
            (-0.010, 0.34, 0.6)
        ]
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 2.4))
            for echo in nearEchoes {
                let rings = appleOrbitRings(at: time + echo.dt, speedScale: speedScale)
                for (idx, ring) in rings.enumerated() where idx > 0 {
                    let path = projectedQuatRingPath(
                        center: center,
                        radius: radius * ring.radiusScale,
                        quat: ring.quat,
                        twistWave: ring.twistWave,
                        time: time + echo.dt,
                        segments: 40
                    )
                    layer.stroke(
                        path,
                        with: .color(AppleFaceIDPalette.green.opacity(echo.opacity * ring.opacity)),
                        style: StrokeStyle(lineWidth: ring.baseWidth + echo.widthDelta, lineCap: .round)
                    )
                }
            }
        }

        // LAYER 3: True Depth-Sorted Painter's Algorithm (Back Hemisphere -> Soft Core Bloom -> Front Hemisphere + Specular Core)
        let activeRings = appleOrbitRings(at: time, speedScale: speedScale)

        // 3A. Back Hemisphere (z < 0): softly dimmed & slightly recessed
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 0.9))
            for ring in activeRings {
                drawHemisphereSegments(
                    in: &layer,
                    center: center,
                    radius: radius * ring.radiusScale,
                    ring: ring,
                    time: time,
                    frontOnly: false
                )
            }
        }

        // 3B. Front Hemisphere Ambient Bloom
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 4.5))
            for ring in activeRings {
                let path = projectedQuatRingPath(
                    center: center,
                    radius: radius * ring.radiusScale,
                    quat: ring.quat,
                    twistWave: ring.twistWave,
                    time: time
                )
                layer.stroke(
                    path,
                    with: .color(AppleFaceIDPalette.green.opacity(0.28 * ring.opacity)),
                    style: StrokeStyle(lineWidth: ring.baseWidth + 1.8, lineCap: .round)
                )
            }
        }

        // 3C. Front Hemisphere (z >= 0): crisp Apple green + luminous mint-white specular highlights at front curvature peaks
        for ring in activeRings {
            drawHemisphereSegments(
                in: &context,
                center: center,
                radius: radius * ring.radiusScale,
                ring: ring,
                time: time,
                frontOnly: true
            )
        }
    }

    // MARK: - 3. Quaternion Slerp Convergence -> Crisp Circle + Animated Checkmark

    private func drawConvergingAppleRings(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        time: TimeInterval,
        converge: Double
    ) {
        let rem = 1.0 - converge
        let identityQ = simd_quatd(angle: 0, axis: SIMD3<Double>(0, 0, 1))
        let activeRings = appleOrbitRings(at: time, speedScale: 1.0)

        for (idx, ring) in activeRings.enumerated() {
            let slerped = simd_slerp(ring.quat, identityQ, converge)
            let r = radius * (1.0 - (1.0 - ring.radiusScale) * rem)
            let alpha = idx == 0 ? 1.0 : (rem * ring.opacity)
            guard alpha > 0.02 else { continue }

            let path = projectedQuatRingPath(
                center: center,
                radius: r,
                quat: slerped,
                twistWave: ring.twistWave * rem,
                time: time
            )

            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 5.5 * rem + 1.8))
                layer.stroke(
                    path,
                    with: .color(AppleFaceIDPalette.greenGlow.opacity(0.36 * alpha)),
                    style: StrokeStyle(lineWidth: ring.baseWidth + 1.8, lineCap: .round)
                )
            }

            context.stroke(
                path,
                with: .color(AppleFaceIDPalette.green.opacity(alpha)),
                style: StrokeStyle(lineWidth: 4.6, lineCap: .round, lineJoin: .round)
            )
        }
    }

    private func drawVerifiedCircleAndAnimatedCheck(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        checkProgress: Double,
        elapsed: TimeInterval
    ) {
        let circleRect = CGRect(
            x: center.x - radius,
            y: center.y - radius,
            width: radius * 2,
            height: radius * 2
        )
        let circlePath = Path(ellipseIn: circleRect)

        // Subtle expanding green verification ripple wave
        let rippleT = clamp((elapsed - 0.12) / 0.46, 0, 1)
        if rippleT > 0.01 && rippleT < 0.99 {
            let rippleR = radius * (1.0 + 0.36 * easeOutCubic(rippleT))
            let rippleRect = CGRect(
                x: center.x - rippleR,
                y: center.y - rippleR,
                width: rippleR * 2,
                height: rippleR * 2
            )
            context.stroke(
                Path(ellipseIn: rippleRect),
                with: .color(AppleFaceIDPalette.green.opacity(0.42 * (1.0 - rippleT))),
                style: StrokeStyle(lineWidth: 2.6 * (1.0 - rippleT * 0.6))
            )
        }

        // Soft glowing green halo
        let glowFade = max(0.20, 1.0 - elapsed * 0.65)
        context.drawLayer { layer in
            layer.addFilter(.blur(radius: 9))
            layer.stroke(
                circlePath,
                with: .color(AppleFaceIDPalette.greenGlow.opacity(0.40 * glowFade)),
                style: StrokeStyle(lineWidth: 6.5)
            )
        }

        // Crisp Apple Face ID verified circle
        context.stroke(
            circlePath,
            with: .color(AppleFaceIDPalette.green),
            style: StrokeStyle(lineWidth: 4.8, lineCap: .round)
        )

        // Bold animated Apple checkmark ("right mark")
        if checkProgress > 0.01 {
            let p0 = CGPoint(x: center.x - radius * 0.38, y: center.y + radius * 0.02)
            let p1 = CGPoint(x: center.x - radius * 0.09, y: center.y + radius * 0.31)
            let p2 = CGPoint(x: center.x + radius * 0.40, y: center.y - radius * 0.25)

            var fullCheck = Path()
            fullCheck.move(to: p0)
            fullCheck.addLine(to: p1)
            fullCheck.addLine(to: p2)

            let trimmed = fullCheck.trimmedPath(from: 0, to: CGFloat(checkProgress))

            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 5.5))
                layer.stroke(
                    trimmed,
                    with: .color(AppleFaceIDPalette.greenSpecular.opacity(0.48)),
                    style: StrokeStyle(lineWidth: 7.0, lineCap: .round, lineJoin: .round)
                )
            }

            context.stroke(
                trimmed,
                with: .color(AppleFaceIDPalette.green),
                style: StrokeStyle(lineWidth: 5.4, lineCap: .round, lineJoin: .round)
            )
        }
    }

    // MARK: - Quaternion 3D Projection & Depth-Sorted Segment Renderer

    private func projectQuatPoint(
        theta: Double,
        center: CGPoint,
        radius: CGFloat,
        quat: simd_quatd,
        twistWave: Double,
        time: TimeInterval
    ) -> (point: CGPoint, z: Double) {
        // Subtle organic wave along Z gives the rings a fluid Apple Pearl/liquid-light feel
        let localZ = twistWave * sin(theta * 2.0 + time * 4.5)
        let local = SIMD3<Double>(cos(theta), sin(theta), localZ)
        let rotated = quat.act(local)

        let perspective: Double = 3.1
        let scale = perspective / (perspective - rotated.z * 0.78)
        let pt = CGPoint(
            x: center.x + CGFloat(rotated.x * scale) * radius,
            y: center.y + CGFloat(rotated.y * scale) * radius
        )
        return (pt, rotated.z)
    }

    private func drawHemisphereSegments(
        in context: inout GraphicsContext,
        center: CGPoint,
        radius: CGFloat,
        ring: AppleOrbitRing,
        time: TimeInterval,
        frontOnly: Bool
    ) {
        let segments = 44
        var prev = projectQuatPoint(
            theta: 0,
            center: center,
            radius: radius,
            quat: ring.quat,
            twistWave: ring.twistWave,
            time: time
        )

        for i in 1...segments {
            let theta = Double(i) / Double(segments) * 2.0 * .pi
            let curr = projectQuatPoint(
                theta: theta,
                center: center,
                radius: radius,
                quat: ring.quat,
                twistWave: ring.twistWave,
                time: time
            )

            let midZ = (prev.z + curr.z) * 0.5
            let isFront = midZ >= 0.0
            if isFront == frontOnly {
                let depth01 = clamp((midZ + 1.0) * 0.5, 0.0, 1.0)
                let segWidth = ring.baseWidth * CGFloat(0.62 + 0.52 * depth01)
                let segOpacity = ring.opacity * (frontOnly ? (0.72 + 0.28 * depth01) : (0.24 + 0.36 * depth01))

                var seg = Path()
                seg.move(to: prev.point)
                seg.addLine(to: curr.point)

                let baseColor = frontOnly ? AppleFaceIDPalette.green : AppleFaceIDPalette.greenDeep
                context.stroke(
                    seg,
                    with: .color(baseColor.opacity(segOpacity)),
                    style: StrokeStyle(lineWidth: segWidth, lineCap: .round)
                )

                // Luminous mint-white specular filament along the closest front-facing arcs
                if frontOnly && ring.hasSpecularCore && depth01 > 0.68 {
                    let specAlpha = ((depth01 - 0.68) / 0.32) * 0.72 * ring.opacity
                    context.stroke(
                        seg,
                        with: .color(AppleFaceIDPalette.greenSpecular.opacity(specAlpha)),
                        style: StrokeStyle(lineWidth: segWidth * 0.42, lineCap: .round)
                    )
                }
            }
            prev = curr
        }
    }

    private func projectedQuatRingPath(
        center: CGPoint,
        radius: CGFloat,
        quat: simd_quatd,
        twistWave: Double,
        time: TimeInterval,
        segments: Int = 48
    ) -> Path {
        var path = Path()
        for i in 0...segments {
            let theta = Double(i) / Double(segments) * 2.0 * .pi
            let proj = projectQuatPoint(
                theta: theta,
                center: center,
                radius: radius,
                quat: quat,
                twistWave: twistWave,
                time: time
            )
            if i == 0 {
                path.move(to: proj.point)
            } else {
                path.addLine(to: proj.point)
            }
        }
        path.closeSubpath()
        return path
    }

    // MARK: - Math Easing Helpers

    private func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        min(hi, max(lo, v))
    }

    private func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let t = clamp((x - edge0) / max(0.0001, edge1 - edge0), 0.0, 1.0)
        return t * t * (3.0 - 2.0 * t)
    }

    private func easeOutCubic(_ x: Double) -> Double {
        let t = 1.0 - clamp(x, 0.0, 1.0)
        return 1.0 - t * t * t
    }

    private func easeOutBack(_ x: Double) -> Double {
        let c1 = 1.70158
        let c3 = c1 + 1.0
        let t = clamp(x, 0.0, 1.0) - 1.0
        return 1.0 + c3 * t * t * t + c1 * t * t
    }
}
