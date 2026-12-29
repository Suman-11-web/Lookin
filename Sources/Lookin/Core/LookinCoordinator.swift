import Foundation
import AppKit
import AVFoundation

/// Central coordinator orchestrating Lookin's 5-gate Face Unlock pipeline,
/// Test Scan mode, Face Lab live telemetry, Notch overlay, and Edge Light.
@MainActor
public final class LookinCoordinator: ObservableObject {
    public static let shared = LookinCoordinator()

    @Published public private(set) var notchState: NotchScanState = .hidden
    @Published public private(set) var isScanning: Bool = false
    @Published public private(set) var isFaceLabActive: Bool = false
    @Published public private(set) var faceLabMetrics: FaceLabMetrics = FaceLabMetrics()
    @Published public private(set) var statusBanner: String = "Ready"

    public let vault = VaultManager.shared
    public let settingsStore = SettingsStore.shared
    public let trustedPlaces = TrustedPlacesManager.shared
    public let lockMonitor = LockScreenMonitor()
    public let camera = CameraManager()

    private let embeddingEngine = FaceEmbeddingEngine()
    private let livenessEngine = LivenessEngine()
    private let notchOverlay = NotchOverlayController()
    private let edgeLight = EdgeLightController()

    private var scanTimeoutTask: Task<Void, Never>?
    private var dismissTask: Task<Void, Never>?
    private var lastUnlockTimestamp: Date = .distantPast
    private var isDryRun: Bool = false
    private var lastFrameDate: Date = Date()
    private var consecutiveMatchFrames: Int = 0

    private init() {
        wireLockMonitor()
        notchOverlay.onHoverRetry = { [weak self] in
            Task { @MainActor in
                self?.retryScan()
            }
        }
    }

    public func startServices() {
        lockMonitor.start()
        trustedPlaces.refreshCurrentNetwork()
        updateStatusBanner()
    }

    public func stopServices() {
        stopScan()
        lockMonitor.stop()
    }

    private func wireLockMonitor() {
        lockMonitor.onScreenLocked = { [weak self] in
            guard let self else { return }
            let settings = self.settingsStore.settings
            if settings.isEnabled && settings.triggerOnLock {
                self.beginUnlockScan(dryRun: false)
            }
        }

        lockMonitor.onWakeWhileLocked = { [weak self] in
            guard let self else { return }
            let settings = self.settingsStore.settings
            if settings.isEnabled && settings.triggerOnWake {
                self.beginUnlockScan(dryRun: false)
            }
        }

        lockMonitor.onScreenUnlocked = { [weak self] in
            self?.stopScan()
            self?.notchOverlay.hide()
            self?.edgeLight.hide()
        }
    }

    public func updateStatusBanner() {
        if !settingsStore.settings.isEnabled {
            statusBanner = "Paused"
        } else if !vault.isSessionAuthorized {
            statusBanner = "Vault Locked (Touch ID Required)"
        } else if vault.identities.filter(\.isEnabled).isEmpty {
            statusBanner = "No Enrolled Face"
        } else {
            let trust = trustedPlaces.isCurrentEnvironmentTrusted(settings: settingsStore.settings)
            statusBanner = trust.trusted ? "Active & Ready" : "Paused (Untrusted: \(trust.activeNetwork))"
        }
    }

    // MARK: - Scan Lifecycle

    public func beginTestScan() {
        beginUnlockScan(dryRun: true)
    }

    public func retryScan() {
        guard !isScanning else { return }
        if settingsStore.settings.enableTrackpadHaptics {
            NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
        }
        beginUnlockScan(dryRun: isDryRun)
    }

    public func beginUnlockScan(dryRun: Bool) {
        let settings = settingsStore.settings
        guard settings.isEnabled || dryRun else { return }
        guard vault.isSessionAuthorized else {
            updateNotch(.failed(reason: "Unlock Vault First"))
            scheduleDismiss(after: 2.2)
            return
        }

        let enabledIdentities = vault.identities.filter(\.isEnabled)
        guard !enabledIdentities.isEmpty else {
            updateNotch(.failed(reason: "No Face Enrolled"))
            scheduleDismiss(after: 2.2)
            return
        }

        if !dryRun {
            // Cooldown prevents re-typing right after a successful unlock
            if Date().timeIntervalSince(lastUnlockTimestamp) < 4.0 { return }

            let trust = trustedPlaces.isCurrentEnvironmentTrusted(settings: settings)
            if !trust.trusted {
                updateNotch(.pausedUntrusted(network: trust.activeNetwork))
                scheduleDismiss(after: 3.0)
                return
            }
        }

        isDryRun = dryRun
        isScanning = true
        consecutiveMatchFrames = 0
        livenessEngine.reset()
        dismissTask?.cancel()
        scanTimeoutTask?.cancel()

        updateNotch(.scanning(progress: 0.15))

        let threshold = settings.similarityThreshold
        let strictness = settings.livenessStrictness
        let edgeLightEnabled = settings.enableEdgeLight
        let edgeThreshold = settings.edgeLightLuminanceThreshold
        let preferredCam = settings.preferredCameraID

        camera.start(preferredDeviceID: preferredCam) { [weak self] pixelBuffer in
            guard let self else { return }
            self.processScanFrame(
                pixelBuffer: pixelBuffer,
                identities: enabledIdentities,
                threshold: threshold,
                strictness: strictness,
                edgeLightEnabled: edgeLightEnabled,
                edgeThreshold: edgeThreshold,
                dryRun: dryRun
            )
        }

        scanTimeoutTask = Task { [weak self] in
            let nanos = UInt64(max(2.0, settings.scanTimeoutSeconds) * 1_000_000_000)
            try? await Task.sleep(nanoseconds: nanos)
            guard !Task.isCancelled, let self, self.isScanning else { return }
            self.stopScan()
            self.updateNotch(.failed(reason: "Face Not Recognized"))
            self.scheduleDismiss(after: 2.2)
        }
    }

    public func stopScan() {
        isScanning = false
        scanTimeoutTask?.cancel()
        scanTimeoutTask = nil
        if !isFaceLabActive {
            camera.stop()
        }
        edgeLight.hide()
    }

    // MARK: - Face Lab Live Telemetry

    public func setFaceLabActive(_ active: Bool) {
        isFaceLabActive = active
        if active {
            livenessEngine.reset()
            let preferredCam = settingsStore.settings.preferredCameraID
            let identities = vault.identities.filter(\.isEnabled)
            let strictness = settingsStore.settings.livenessStrictness
            camera.start(preferredDeviceID: preferredCam) { [weak self] pixelBuffer in
                guard let self else { return }
                self.processFaceLabFrame(
                    pixelBuffer: pixelBuffer,
                    identities: identities,
                    strictness: strictness
                )
            }
        } else if !isScanning {
            camera.stop()
        }
    }

    // MARK: - Frame Processing

    private nonisolated func processScanFrame(
        pixelBuffer: CVPixelBuffer,
        identities: [FaceIdentity],
        threshold: Float,
        strictness: LivenessStrictness,
        edgeLightEnabled: Bool,
        edgeThreshold: Float,
        dryRun: Bool
    ) {
        guard let analysis = embeddingEngine.analyze(pixelBuffer: pixelBuffer) else {
            return
        }

        let liveness = livenessEngine.evaluate(
            pixelBuffer: pixelBuffer,
            face: analysis,
            strictness: strictness
        )
        let match = embeddingEngine.match(embedding: analysis.embedding, against: identities)

        Task { @MainActor [weak self] in
            guard let self, self.isScanning else { return }

            // Auto-toggle Edge Light if dark
            if edgeLightEnabled && liveness.ambientLuminance < edgeThreshold {
                self.edgeLight.show()
            }

            if let spoofReason = liveness.spoofReason {
                self.stopScan()
                self.updateNotch(.spoofDetected(reason: spoofReason))
                self.scheduleDismiss(after: 2.6)
                return
            }

            let scoreProgress = min(0.92, max(0.25, Double(match.score / max(0.01, threshold)) * 0.8))
            self.updateNotch(.scanning(progress: scoreProgress))

            if let matchedIdentity = match.identity,
               match.score >= threshold,
               liveness.isLive {
                self.consecutiveMatchFrames += 1
                if self.consecutiveMatchFrames >= 2 {
                    self.handleVerifiedMatch(identity: matchedIdentity, dryRun: dryRun)
                }
            } else {
                self.consecutiveMatchFrames = 0
            }
        }
    }

    private func handleVerifiedMatch(identity: FaceIdentity, dryRun: Bool) {
        stopScan()
        updateNotch(.verified(identityName: identity.name))

        if settingsStore.settings.enableTrackpadHaptics {
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        }

        if !dryRun {
            // 5-Gate Security Check before password injection
            guard vault.isSessionAuthorized,
                  LockScreenMonitor.querySystemLockState(),
                  PasswordTyper.isAccessibilityGranted() else {
                scheduleDismiss(after: 1.8)
                return
            }

            if let password = try? vault.retrieveMacPassword() {
                lastUnlockTimestamp = Date()
                DispatchQueue.global(qos: .userInteractive).async {
                    _ = PasswordTyper.typePasswordAndSubmit(password)
                }
            }
        }

        scheduleDismiss(after: 1.8)
    }

    private nonisolated func processFaceLabFrame(
        pixelBuffer: CVPixelBuffer,
        identities: [FaceIdentity],
        strictness: LivenessStrictness
    ) {
        var metrics = FaceLabMetrics()
        if let analysis = embeddingEngine.analyze(pixelBuffer: pixelBuffer) {
            let liveness = livenessEngine.evaluate(
                pixelBuffer: pixelBuffer,
                face: analysis,
                strictness: strictness
            )
            let match = embeddingEngine.match(embedding: analysis.embedding, against: identities)

            metrics.faceDetected = true
            metrics.bestMatchName = match.identity?.name ?? "No Enrolled Match"
            metrics.similarityScore = match.score
            metrics.captureQuality = analysis.captureQuality
            metrics.yawDegrees = analysis.yawRadians * 180.0 / .pi
            metrics.pitchDegrees = analysis.pitchRadians * 180.0 / .pi
            metrics.embeddingProvider = analysis.providerName
            metrics.liveness = liveness
        } else {
            metrics.faceDetected = false
            metrics.embeddingProvider = embeddingEngine.providerName
        }

        let finalMetrics = metrics
        Task { @MainActor [weak self] in
            guard let self, self.isFaceLabActive else { return }
            let now = Date()
            let dt = max(0.001, now.timeIntervalSince(self.lastFrameDate))
            self.lastFrameDate = now
            var updated = finalMetrics
            updated.fps = min(60, 1.0 / dt)
            self.faceLabMetrics = updated
        }
    }

    // MARK: - Notch UI Helpers

    private func updateNotch(_ state: NotchScanState) {
        notchState = state
        guard settingsStore.settings.showNotchAnimations else { return }
        notchOverlay.show(state: state)
    }

    private func scheduleDismiss(after seconds: Double) {
        dismissTask?.cancel()
        dismissTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard !Task.isCancelled, let self else { return }
            self.notchState = .hidden
            self.notchOverlay.hide()
        }
    }
}
