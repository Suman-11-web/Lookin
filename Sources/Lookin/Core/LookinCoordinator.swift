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
    @Published public private(set) var isAccessibilityGranted: Bool = false
    @Published public private(set) var isCameraGranted: Bool = false
    @Published public private(set) var recentEvents: [String] = []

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
    private var permissionPollTimer: Timer?
    private var appActiveObserver: NSObjectProtocol?
    private var lastUnlockTimestamp: Date = .distantPast
    private var isDryRun: Bool = false
    private var lastFrameDate: Date = Date()
    private var consecutiveMatchFrames: Int = 0

    private init() {
        refreshPermissions()
        wireLockMonitor()
        notchOverlay.onHoverRetry = { [weak self] in
            Task { @MainActor in
                self?.retryScan()
            }
        }
    }

    public func refreshPermissions() {
        let ax = PasswordTyper.isAccessibilityGranted()
        let cam = CameraManager.authorizationStatus() == .authorized
        if ax != isAccessibilityGranted { isAccessibilityGranted = ax }
        if cam != isCameraGranted { isCameraGranted = cam }
    }

    public func startServices() {
        lockMonitor.start()
        trustedPlaces.refreshCurrentNetwork()
        refreshPermissions()
        updateStatusBanner()

        permissionPollTimer?.invalidate()
        permissionPollTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refreshPermissions()
            }
        }

        if appActiveObserver == nil {
            appActiveObserver = NotificationCenter.default.addObserver(
                forName: NSApplication.didBecomeActiveNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                Task { @MainActor in
                    self?.refreshPermissions()
                }
            }
        }
    }

    public func stopServices() {
        stopScan()
        lockMonitor.stop()
        permissionPollTimer?.invalidate()
        permissionPollTimer = nil
        if let obs = appActiveObserver {
            NotificationCenter.default.removeObserver(obs)
            appActiveObserver = nil
        }
    }

    private func wireLockMonitor() {
        lockMonitor.onScreenLocked = { [weak self] in
            guard let self else { return }
            let settings = self.settingsStore.settings
            if settings.isEnabled && settings.triggerOnLock {
                // Wait ~0.85s so macOS finishes transitioning to the lock screen password field
                Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 850_000_000)
                    guard let self, LockScreenMonitor.querySystemLockState(), !self.isScanning else { return }
                    self.beginUnlockScan(dryRun: false)
                }
            }
        }

        lockMonitor.onWakeWhileLocked = { [weak self] in
            guard let self else { return }
            let settings = self.settingsStore.settings
            if settings.isEnabled && settings.triggerOnWake {
                Task { @MainActor [weak self] in
                    try? await Task.sleep(nanoseconds: 400_000_000)
                    guard let self, LockScreenMonitor.querySystemLockState(), !self.isScanning else { return }
                    self.beginUnlockScan(dryRun: false)
                }
            }
        }

        lockMonitor.onSpacebarWhileLocked = { [weak self] in
            guard let self else { return }
            let settings = self.settingsStore.settings
            if settings.isEnabled && settings.triggerOnSpacebar && !self.isScanning {
                self.beginUnlockScan(dryRun: false)
            }
        }

        lockMonitor.onScreenUnlocked = { [weak self] in
            guard let self else { return }
            self.stopScan()
            self.edgeLight.hide()
            if case .verified = self.notchState {
                // Let the 3D spin -> animated Apple green checkmark finish cleanly on desktop
                self.scheduleDismiss(after: 1.05)
            } else {
                self.notchOverlay.hide()
            }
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

        let hasV2Identity = enabledIdentities.contains { id in
            id.samples.contains { FaceEmbeddingEngine.isCompatibleEmbedding($0.vector) }
        }
        guard hasV2Identity else {
            appendEventLog("Legacy v1 face data detected — delete old face and re-enroll in Identities for Strict Biometric v2.")
            updateNotch(.failed(reason: "Re-Enroll Face (v2)"))
            scheduleDismiss(after: 2.8)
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

        appendEventLog("Scan started (dryRun=\(dryRun), threshold=\(Int(settings.similarityThreshold * 100))%, liveness=\(settings.livenessStrictness.rawValue))")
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
        guard let analysis = embeddingEngine.analyze(pixelBuffer: pixelBuffer, includeQuality: false) else {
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
                self.appendEventLog("Spoof cue: \(spoofReason) (glare=\(Int(liveness.glareRatio * 100))%)")
                self.updateNotch(.spoofDetected(reason: spoofReason))
                return
            }

            let scoreProgress = min(0.92, max(0.25, Double(match.score / max(0.01, threshold)) * 0.8))
            self.updateNotch(.scanning(progress: scoreProgress))

            if let matchedIdentity = match.identity,
               match.score >= threshold,
               liveness.isLive {
                self.consecutiveMatchFrames += 1
                if self.consecutiveMatchFrames >= 3 {
                    self.handleVerifiedMatch(identity: matchedIdentity, score: match.score, dryRun: dryRun)
                }
            } else {
                self.consecutiveMatchFrames = 0
            }
        }
    }

    private func handleVerifiedMatch(identity: FaceIdentity, score: Float, dryRun: Bool) {
        stopScan()
        appendEventLog("Verified: \(identity.name) at \(Int(score * 100))% (dryRun=\(dryRun))")

        if settingsStore.settings.enableTrackpadHaptics {
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        }

        if dryRun {
            updateNotch(.verified(identityName: identity.name))
            scheduleDismiss(after: 1.65)
            return
        }

        let vaultOK = vault.isSessionAuthorized
        let lockedOK = LockScreenMonitor.querySystemLockState()
        let axOK = PasswordTyper.isAccessibilityGranted()
        let hasPwd = vault.hasStoredPassword
        appendEventLog("Gates -> vault=\(vaultOK) locked=\(lockedOK) ax=\(axOK) hasPwd=\(hasPwd)")

        guard vaultOK, lockedOK, axOK else {
            let reason = !axOK ? "Grant Accessibility" : (!vaultOK ? "Unlock Vault" : "Not Locked")
            updateNotch(.failed(reason: reason))
            appendEventLog("Unlock skipped: \(reason)")
            scheduleDismiss(after: 2.2)
            return
        }

        do {
            let password = try vault.retrieveMacPassword()
            lastUnlockTimestamp = Date()
            updateNotch(.verified(identityName: "Unlocking…"))
            appendEventLog("Strategy 1 (Unicode HID): typing \(password.count) chars + Return...")

            Task { @MainActor [weak self] in
                guard let self else { return }
                let ok1 = await Task.detached(priority: .userInitiated) {
                    PasswordTyper.typePasswordUnicodeHID(password)
                }.value
                self.appendEventLog("Strategy 1 finished (ok=\(ok1))")

                // Wait 1.4s and check if macOS actually unlocked
                try? await Task.sleep(nanoseconds: 1_400_000_000)
                if !LockScreenMonitor.querySystemLockState() {
                    self.appendEventLog("SUCCESS: Mac unlocked!")
                    self.scheduleDismiss(after: 1.00)
                    return
                }

                // Still locked -> try Strategy 2 (Direct postToPid loginwindow)
                self.appendEventLog("Still locked -> trying Strategy 2 (loginwindow PID)...")
                let ok2 = await Task.detached(priority: .userInitiated) {
                    PasswordTyper.typePasswordDirectToLoginWindow(password)
                }.value
                self.appendEventLog("Strategy 2 finished (ok=\(ok2))")

                try? await Task.sleep(nanoseconds: 1_400_000_000)
                if LockScreenMonitor.querySystemLockState() {
                    self.appendEventLog("Still locked after both strategies. Check saved password or macOS Lock Screen keyboard protection.")
                    self.updateNotch(.failed(reason: "Password Rejected / Blocked"))
                    self.scheduleDismiss(after: 2.5)
                } else {
                    self.appendEventLog("SUCCESS: Mac unlocked via Strategy 2!")
                    self.scheduleDismiss(after: 1.00)
                }
            }
        } catch {
            appendEventLog("Password error: \(error.localizedDescription)")
            updateNotch(.failed(reason: "No Password Saved"))
            scheduleDismiss(after: 2.2)
        }
    }

    public func appendEventLog(_ message: String) {
        let df = DateFormatter()
        df.dateFormat = "HH:mm:ss"
        let entry = "[\(df.string(from: Date()))] \(message)"
        recentEvents.insert(entry, at: 0)
        if recentEvents.count > 20 {
            recentEvents.removeLast(recentEvents.count - 20)
        }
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
