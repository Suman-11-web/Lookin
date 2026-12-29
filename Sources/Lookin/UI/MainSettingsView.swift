import SwiftUI
import AVFoundation

public enum SidebarTab: String, CaseIterable, Identifiable {
    case overview = "Overview"
    case identities = "Identities"
    case security = "Security & Liveness"
    case appearance = "Notch & Lighting"
    case trustedPlaces = "Trusted Places"
    case faceLab = "Face Lab"

    public var id: String { rawValue }

    public var icon: String {
        switch self {
        case .overview: return "faceid"
        case .identities: return "person.crop.circle.badge.checkmark"
        case .security: return "lock.shield"
        case .appearance: return "sparkles"
        case .trustedPlaces: return "wifi.circle"
        case .faceLab: return "waveform.path.ecg.rectangle"
        }
    }
}

@MainActor
final class SettingsUIState: ObservableObject {
    @Published var selectedTab: SidebarTab = .overview
    @Published var showEnrollmentSheet = false
    @Published var macPasswordInput = ""
    @Published var passwordStatusMessage: String? = nil
    @Published var customSSIDInput = ""
    @Published var showWipeConfirmation = false
}

public struct MainSettingsView: View {
    @ObservedObject private var coordinator = LookinCoordinator.shared
    @ObservedObject private var vault = VaultManager.shared
    @ObservedObject private var settingsStore = SettingsStore.shared
    @ObservedObject private var trustedPlaces = TrustedPlacesManager.shared
    @StateObject private var ui = SettingsUIState()

    public init() {}

    public var body: some View {
        NavigationSplitView {
            List(SidebarTab.allCases, selection: $ui.selectedTab) { tab in
                Label(tab.rawValue, systemImage: tab.icon)
                    .tag(tab)
            }
            .listStyle(.sidebar)
            .navigationSplitViewColumnWidth(min: 190, ideal: 210)
        } detail: {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    switch ui.selectedTab {
                    case .overview: overviewSection
                    case .identities: identitiesSection
                    case .security: securitySection
                    case .appearance: appearanceSection
                    case .trustedPlaces: trustedPlacesSection
                    case .faceLab: faceLabSection
                    }
                }
                .padding(24)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .frame(minWidth: 780, minHeight: 540)
        .sheet(isPresented: $ui.showEnrollmentSheet) {
            EnrollmentView()
        }
        .onChange(of: ui.selectedTab) { _, newTab in
            coordinator.setFaceLabActive(newTab == .faceLab)
        }
        .onDisappear {
            coordinator.setFaceLabActive(false)
        }
        .alert("Erase All Lookin Data?", isPresented: $ui.showWipeConfirmation) {
            Button("Erase Everything", role: .destructive) {
                vault.wipeAllData()
                coordinator.updateStatusBanner()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This immediately deletes all encrypted face embeddings, your stored Mac password, and the Keychain master key.")
        }
    }

    // MARK: - Overview

    private var overviewSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 14) {
                Image(systemName: "faceid")
                    .font(.system(size: 38, weight: .light))
                    .foregroundStyle(.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Lookin")
                        .font(.largeTitle.bold())
                    Text("Private, on-device Face Unlock for macOS · \(coordinator.statusBanner)")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("Enabled", isOn: $settingsStore.settings.isEnabled)
                    .toggleStyle(.switch)
                    .onChange(of: settingsStore.settings.isEnabled) { _, _ in
                        coordinator.updateStatusBanner()
                    }
            }

            HStack(spacing: 12) {
                Button {
                    Task {
                        let ok = await vault.authorizeSession(
                            autoLockTimeout: settingsStore.settings.autoLockTimeout
                        )
                        if ok { coordinator.updateStatusBanner() }
                    }
                } label: {
                    Label(
                        vault.isSessionAuthorized ? "Vault Unlocked" : "Unlock Vault with Touch ID",
                        systemImage: vault.isSessionAuthorized ? "lock.open.fill" : "touchid"
                    )
                }
                .buttonStyle(.borderedProminent)
                .disabled(vault.isSessionAuthorized)

                Button {
                    coordinator.beginTestScan()
                } label: {
                    Label("Test Face Unlock", systemImage: "play.circle")
                }
                .buttonStyle(.bordered)
                .disabled(!vault.isSessionAuthorized || vault.identities.isEmpty)

                if vault.isSessionAuthorized {
                    Button("Lock Vault") {
                        vault.lockSession()
                        coordinator.updateStatusBanner()
                    }
                    .buttonStyle(.bordered)
                }
            }

            GroupBox("System Permissions") {
                VStack(alignment: .leading, spacing: 12) {
                    permissionRow(
                        title: "Camera Access",
                        subtitle: "Processes frames strictly in memory; photos are never written to disk.",
                        granted: CameraManager.authorizationStatus() == .authorized
                    ) {
                        Task { _ = await CameraManager.requestPermission() }
                    }

                    Divider()

                    permissionRow(
                        title: "Accessibility Permission",
                        subtitle: "Required so Lookin can type your encrypted password at the lock screen.",
                        granted: PasswordTyper.isAccessibilityGranted()
                    ) {
                        PasswordTyper.requestAccessibilityPrompt()
                    }

                    Divider()

                    permissionRow(
                        title: "Touch ID / Keychain Vault",
                        subtitle: "Protects your 256-bit AES-GCM master key in macOS Keychain.",
                        granted: vault.isSessionAuthorized
                    ) {
                        Task {
                            _ = await vault.authorizeSession(
                                autoLockTimeout: settingsStore.settings.autoLockTimeout
                            )
                            coordinator.updateStatusBanner()
                        }
                    }
                }
                .padding(8)
            }

            GroupBox("Security Transparency") {
                Text("Mac webcams are 2D cameras without TrueDepth infrared sensors. Lookin uses multi-cue liveness checks (glare, bezel, blink, and 3D head parallax) to block printed photos and phone screens, but it is a convenience feature rather than a replacement for hardware Touch ID.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .padding(6)
            }
        }
    }

    private func permissionRow(
        title: String,
        subtitle: String,
        granted: Bool,
        action: @escaping () -> Void
    ) -> some View {
        HStack {
            Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .foregroundStyle(granted ? .green : .orange)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.headline)
                Text(subtitle).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !granted {
                Button("Grant", action: action)
                    .buttonStyle(.bordered)
            } else {
                Text("Granted")
                    .font(.caption.bold())
                    .foregroundStyle(.green)
            }
        }
    }

    // MARK: - Identities & Password

    private var identitiesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Face Identities")
                        .font(.title2.bold())
                    Text("Enroll yourself in different lighting or with glasses, or add another trusted person.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    ui.showEnrollmentSheet = true
                } label: {
                    Label("Enroll New Face", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .disabled(!vault.isSessionAuthorized)
            }

            if !vault.isSessionAuthorized {
                Label("Unlock the Vault with Touch ID on the Overview tab to manage identities or credentials.", systemImage: "lock.fill")
                    .foregroundStyle(.orange)
            } else if vault.identities.isEmpty {
                GroupBox {
                    VStack(spacing: 10) {
                        Image(systemName: "person.crop.circle.badge.plus")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("No faces enrolled yet.")
                            .foregroundStyle(.secondary)
                        Button("Enroll Your First Face") {
                            ui.showEnrollmentSheet = true
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(24)
                }
            } else {
                ForEach(vault.identities) { identity in
                    GroupBox {
                        HStack {
                            Image(systemName: "person.crop.circle.fill")
                                .font(.title2)
                                .foregroundStyle(identity.isEnabled ? .cyan : .secondary)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(identity.name).font(.headline)
                                Text("\(identity.samples.count) pose embeddings · Encrypted AES-256-GCM")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Toggle("", isOn: Binding(
                                get: { identity.isEnabled },
                                set: { _ in try? vault.toggleIdentity(id: identity.id) }
                            ))
                            .labelsHidden()

                            Button(role: .destructive) {
                                try? vault.deleteIdentity(id: identity.id)
                                coordinator.updateStatusBanner()
                            } label: {
                                Image(systemName: "trash")
                            }
                            .buttonStyle(.borderless)
                        }
                        .padding(6)
                    }
                }
            }

            GroupBox("Mac Unlock Password (Encrypted in Vault)") {
                VStack(alignment: .leading, spacing: 10) {
                    Text(vault.hasStoredPassword
                         ? "Status: Encrypted Mac password is saved."
                         : "Status: No Mac password saved yet.")
                        .font(.callout)
                        .foregroundStyle(vault.hasStoredPassword ? .green : .orange)

                    HStack {
                        SecureField("Enter your Mac login password", text: $ui.macPasswordInput)
                            .textFieldStyle(.roundedBorder)
                        Button("Save Encrypted") {
                            do {
                                try vault.saveMacPassword(ui.macPasswordInput)
                                ui.macPasswordInput = ""
                                ui.passwordStatusMessage = "Password encrypted with AES-256-GCM and stored."
                            } catch {
                                ui.passwordStatusMessage = error.localizedDescription
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!vault.isSessionAuthorized || ui.macPasswordInput.isEmpty)
                    }

                    if let msg = ui.passwordStatusMessage {
                        Text(msg).font(.caption).foregroundStyle(.secondary)
                    }
                }
                .padding(8)
            }
        }
    }

    // MARK: - Security & Liveness

    private var securitySection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Security & Liveness")
                .font(.title2.bold())

            GroupBox("Unlock Triggers") {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Scan automatically on wake from sleep", isOn: $settingsStore.settings.triggerOnWake)
                    Toggle("Scan immediately when screen locks", isOn: $settingsStore.settings.triggerOnLock)
                    Toggle("Scan when Spacebar is pressed at lock screen", isOn: $settingsStore.settings.triggerOnSpacebar)
                }
                .padding(8)
            }

            GroupBox("Recognition & Anti-Spoofing") {
                VStack(alignment: .leading, spacing: 14) {
                    HStack {
                        Text("Match Similarity Threshold")
                        Spacer()
                        Text("\(Int(settingsStore.settings.similarityThreshold * 100))%")
                            .monospacedDigit()
                            .bold()
                    }
                    Slider(value: $settingsStore.settings.similarityThreshold, in: 0.55...0.92, step: 0.01)

                    Picker("Liveness Detection Strictness", selection: $settingsStore.settings.livenessStrictness) {
                        ForEach(LivenessStrictness.allCases) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }

                    Picker("Auto-Lock Vault Session After", selection: $settingsStore.settings.autoLockTimeout) {
                        ForEach(AutoLockTimeout.allCases) { t in
                            Text(t.label).tag(t)
                        }
                    }
                    .onChange(of: settingsStore.settings.autoLockTimeout) { _, newVal in
                        vault.scheduleAutoLock(timeout: newVal)
                    }
                }
                .padding(8)
            }

            GroupBox("Danger Zone") {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Erase All Biometric & Vault Data").font(.headline)
                        Text("Immediately removes encrypted embeddings, password, and Keychain key.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Wipe All Data", role: .destructive) {
                        ui.showWipeConfirmation = true
                    }
                }
                .padding(8)
            }
        }
    }

    // MARK: - Appearance & Hardware

    private var appearanceSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Notch & Lighting")
                .font(.title2.bold())

            GroupBox("Notch Dynamic Island HUD") {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Show Dynamic Island / Notch scan animations", isOn: $settingsStore.settings.showNotchAnimations)
                    Toggle("Enable subtle trackpad haptics on unlock & hover", isOn: $settingsStore.settings.enableTrackpadHaptics)
                }
                .padding(8)
            }

            GroupBox("Edge Light (Dark Room Illumination)") {
                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Glow screen edges automatically when room is dark", isOn: $settingsStore.settings.enableEdgeLight)
                    HStack {
                        Text("Low-light trigger threshold")
                        Spacer()
                        Text("\(Int(settingsStore.settings.edgeLightLuminanceThreshold * 100))%")
                            .monospacedDigit()
                    }
                    Slider(value: $settingsStore.settings.edgeLightLuminanceThreshold, in: 0.08...0.50, step: 0.02)
                }
                .padding(8)
            }

            GroupBox("Camera Selection") {
                let cameras = CameraManager.availableCameras()
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Active Camera", selection: Binding(
                        get: { settingsStore.settings.preferredCameraID ?? "" },
                        set: { settingsStore.settings.preferredCameraID = $0.isEmpty ? nil : $0 }
                    )) {
                        Text("System Default (Built-in)").tag("")
                        ForEach(cameras) { cam in
                            Text(cam.name).tag(cam.id)
                        }
                    }
                }
                .padding(8)
            }
        }
    }

    // MARK: - Trusted Places

    private var trustedPlacesSection: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Trusted Places (Wi-Fi)")
                .font(.title2.bold())

            Toggle("Only allow Face Unlock on trusted Wi-Fi networks", isOn: $settingsStore.settings.requireTrustedPlaces)
                .onChange(of: settingsStore.settings.requireTrustedPlaces) { _, _ in
                    coordinator.updateStatusBanner()
                }

            GroupBox("Current Network") {
                HStack {
                    Image(systemName: "wifi")
                        .foregroundStyle(.cyan)
                    Text(trustedPlaces.currentSSID ?? "Not detected (Grant Location access if macOS hides SSID)")
                    Spacer()
                    Button("Refresh") {
                        trustedPlaces.refreshCurrentNetwork()
                    }
                    if let ssid = trustedPlaces.currentSSID {
                        Button("Trust \"\(ssid)\"") {
                            addTrustedSSID(ssid)
                        }
                        .buttonStyle(.borderedProminent)
                    } else {
                        Button("Request Location") {
                            trustedPlaces.requestLocationPermission()
                        }
                    }
                }
                .padding(8)
            }

            GroupBox("Trusted Wi-Fi List") {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        TextField("Add Wi-Fi SSID manually (e.g. Home_5G)", text: $ui.customSSIDInput)
                            .textFieldStyle(.roundedBorder)
                        Button("Add") {
                            addTrustedSSID(ui.customSSIDInput)
                            ui.customSSIDInput = ""
                        }
                        .disabled(ui.customSSIDInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }

                    if settingsStore.settings.trustedWiFiNetworks.isEmpty {
                        Text("No trusted networks added yet.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(settingsStore.settings.trustedWiFiNetworks) { net in
                            HStack {
                                Image(systemName: "checkmark.shield")
                                    .foregroundStyle(.green)
                                Text(net.ssid)
                                Spacer()
                                Button(role: .destructive) {
                                    settingsStore.settings.trustedWiFiNetworks.removeAll { $0.id == net.id }
                                } label: {
                                    Image(systemName: "trash")
                                }
                                .buttonStyle(.borderless)
                            }
                        }
                    }
                }
                .padding(8)
            }
        }
    }

    private func addTrustedSSID(_ raw: String) {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if !settingsStore.settings.trustedWiFiNetworks.contains(where: { $0.ssid.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            settingsStore.settings.trustedWiFiNetworks.append(TrustedWiFi(ssid: trimmed))
            coordinator.updateStatusBanner()
        }
    }

    // MARK: - Face Lab (Live Debug Console)

    private var faceLabSection: some View {
        let m = coordinator.faceLabMetrics
        return VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading) {
                    Text("Face Lab")
                        .font(.title2.bold())
                    Text("Real-time telemetry for recognition embeddings, head pose, and anti-spoof cues.")
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(String(format: "%.1f FPS", m.fps))
                    .font(.caption.monospacedDigit().bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(.cyan.opacity(0.18)))
            }

            HStack(alignment: .top, spacing: 20) {
                CameraPreviewView(session: coordinator.camera.session)
                    .frame(width: 260, height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .strokeBorder(m.faceDetected ? Color.cyan : Color.gray.opacity(0.4), lineWidth: 2)
                    )

                GroupBox("Live Telemetry") {
                    VStack(alignment: .leading, spacing: 8) {
                        metricRow("Engine", m.embeddingProvider)
                        metricRow("Face Detected", m.faceDetected ? "Yes" : "No")
                        metricRow("Best Match", m.bestMatchName)
                        metricRow("Similarity Score", String(format: "%.1f%% (Threshold: %d%%)", m.similarityScore * 100, Int(settingsStore.settings.similarityThreshold * 100)))
                        metricRow("Capture Quality", String(format: "%.0f%%", m.captureQuality * 100))
                        metricRow("Head Yaw / Pitch", String(format: "%.1f° / %.1f°", m.yawDegrees, m.pitchDegrees))
                        Divider()
                        metricRow("Liveness Status", m.liveness.isLive ? "LIVE (\(m.liveness.confirmCue ?? "OK"))" : (m.liveness.spoofReason ?? "Waiting for cue…"))
                        metricRow("Eye Aspect Ratio", String(format: "%.3f %@", m.liveness.eyeAspectRatio, m.liveness.blinkDetected ? "(Blink!)" : ""))
                        metricRow("Glare Ratio", String(format: "%.1f%%", m.liveness.glareRatio * 100))
                        metricRow("Ambient Luminance", String(format: "%.0f%%", m.liveness.ambientLuminance * 100))
                    }
                    .padding(8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func metricRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.monospacedDigit().bold())
        }
    }
}
