import SwiftUI
import AVFoundation

// MARK: - Sidebar Navigation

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
        case .identities: return "person.crop.circle.fill"
        case .security: return "lock.shield.fill"
        case .appearance: return "sparkles"
        case .trustedPlaces: return "wifi"
        case .faceLab: return "waveform.path.ecg"
        }
    }

    public var badgeColor: Color {
        switch self {
        case .overview: return Color(red: 0.20, green: 0.78, blue: 0.35)      // Apple Green
        case .identities: return Color(red: 0.00, green: 0.48, blue: 1.00)    // Apple Blue
        case .security: return Color(red: 1.00, green: 0.23, blue: 0.19)      // Apple Red
        case .appearance: return Color(red: 0.35, green: 0.34, blue: 0.84)    // Apple Indigo
        case .trustedPlaces: return Color(red: 0.00, green: 0.48, blue: 1.00) // Apple Blue
        case .faceLab: return Color(red: 0.56, green: 0.56, blue: 0.58)       // Apple Graphite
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

// MARK: - Apple System Settings Design Primitives

private struct AppleTheme {
    let scheme: ColorScheme

    var isLight: Bool { scheme == .light }

    var canvasBackground: Color {
        isLight
            ? Color(red: 0.961, green: 0.961, blue: 0.969) // #F5F5F7 Apple Settings Canvas
            : Color(red: 0.118, green: 0.118, blue: 0.125) // #1E1E20 macOS Dark Canvas
    }

    var cardBackground: Color {
        isLight
            ? Color.white
            : Color(red: 0.165, green: 0.165, blue: 0.173) // #2A2A2C macOS Elevated Card
    }

    var cardBorder: Color {
        isLight
            ? Color.black.opacity(0.075)
            : Color.white.opacity(0.09)
    }

    var dividerColor: Color {
        isLight
            ? Color.black.opacity(0.08)
            : Color.white.opacity(0.09)
    }

    var subtleFill: Color {
        isLight
            ? Color.black.opacity(0.045)
            : Color.white.opacity(0.07)
    }

    var appleGreen: Color {
        isLight
            ? Color(red: 0.16, green: 0.72, blue: 0.31)
            : Color(red: 0.30, green: 0.85, blue: 0.39)
    }

    var appleBlue: Color {
        isLight
            ? Color(red: 0.00, green: 0.48, blue: 1.00)
            : Color(red: 0.04, green: 0.52, blue: 1.00)
    }

    var appleOrange: Color {
        isLight
            ? Color(red: 0.95, green: 0.52, blue: 0.00)
            : Color(red: 1.00, green: 0.62, blue: 0.04)
    }
}

private struct AppleSectionHeader: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(.secondary)
            .padding(.leading, 4)
            .padding(.bottom, -6)
    }
}

private struct AppleSettingsCard<Content: View>: View {
    @Environment(\.colorScheme) private var colorScheme
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        let theme = AppleTheme(scheme: colorScheme)
        VStack(alignment: .leading, spacing: 0) {
            content
        }
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(theme.cardBackground)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(theme.cardBorder, lineWidth: 0.75)
        )
        .shadow(color: Color.black.opacity(theme.isLight ? 0.035 : 0.18), radius: 3, y: 1)
    }
}

private struct AppleInsetDivider: View {
    @Environment(\.colorScheme) private var colorScheme
    var leading: CGFloat = 16

    var body: some View {
        let theme = AppleTheme(scheme: colorScheme)
        Rectangle()
            .fill(theme.dividerColor)
            .frame(height: 0.75)
            .padding(.leading, leading)
    }
}

// MARK: - Main Apple System Settings Window

public struct MainSettingsView: View {
    @ObservedObject private var coordinator = LookinCoordinator.shared
    @ObservedObject private var vault = VaultManager.shared
    @ObservedObject private var settingsStore = SettingsStore.shared
    @ObservedObject private var trustedPlaces = TrustedPlacesManager.shared
    @StateObject private var ui = SettingsUIState()
    @Environment(\.colorScheme) private var colorScheme

    public init() {}

    public var body: some View {
        let theme = AppleTheme(scheme: colorScheme)

        NavigationSplitView {
            VStack(spacing: 0) {
                List(SidebarTab.allCases, selection: $ui.selectedTab) { tab in
                    HStack(spacing: 10) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 5.5, style: .continuous)
                                .fill(tab.badgeColor)
                                .frame(width: 22, height: 22)
                            Image(systemName: tab.icon)
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        Text(tab.rawValue)
                            .font(.system(size: 13, weight: .regular))
                    }
                    .padding(.vertical, 2)
                    .tag(tab)
                }
                .listStyle(.sidebar)

                Divider()

                // Subtle Apple-style sidebar footer
                HStack(spacing: 8) {
                    Circle()
                        .fill(settingsStore.settings.isEnabled && vault.isSessionAuthorized ? theme.appleGreen : theme.appleOrange)
                        .frame(width: 7, height: 7)
                    Text(coordinator.statusBanner)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    Text("1.2")
                        .font(.system(size: 10.5, weight: .medium, design: .rounded))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
            }
            .navigationSplitViewColumnWidth(min: 205, ideal: 220, max: 245)
        } detail: {
            ZStack {
                theme.canvasBackground.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        switch ui.selectedTab {
                        case .overview: overviewSection(theme: theme)
                        case .identities: identitiesSection(theme: theme)
                        case .security: securitySection(theme: theme)
                        case .appearance: appearanceSection(theme: theme)
                        case .trustedPlaces: trustedPlacesSection(theme: theme)
                        case .faceLab: faceLabSection(theme: theme)
                        }
                    }
                    .padding(.horizontal, 26)
                    .padding(.vertical, 22)
                    .frame(maxWidth: 740, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            }
            .navigationTitle(ui.selectedTab.rawValue)
            .toolbar {
                ToolbarItem(placement: .automatic) {
                    appearanceSegmentedToggle
                }
            }
        }
        .frame(minWidth: 820, minHeight: 580)
        .sheet(isPresented: $ui.showEnrollmentSheet) {
            EnrollmentView()
                .preferredColorScheme(.dark)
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

    // MARK: - Native Apple Light / Dark Toolbar Switcher

    private var appearanceSegmentedToggle: some View {
        Picker("Appearance", selection: $settingsStore.settings.appearanceMode) {
            Label("Light", systemImage: "sun.max.fill").tag(AppAppearanceMode.light)
            Label("Dark", systemImage: "moon.fill").tag(AppAppearanceMode.dark)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 92)
        .help("Switch between Light and Dark appearance")
    }

    // MARK: - 1. Overview (Official Apple Touch ID & Password Style)

    private func overviewSection(theme: AppleTheme) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            // Hero Card
            AppleSettingsCard {
                HStack(spacing: 16) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .fill(Color.black)
                            .frame(width: 52, height: 52)
                            .shadow(color: .black.opacity(theme.isLight ? 0.14 : 0.35), radius: 5, y: 2)
                        Image(systemName: "faceid")
                            .font(.system(size: 27, weight: .medium))
                            .foregroundStyle(Color(red: 0.40, green: 0.91, blue: 0.47))
                    }

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) {
                            Text("Lookin Face Unlock")
                                .font(.system(size: 16, weight: .semibold))
                            statusPill(
                                text: coordinator.statusBanner,
                                color: (settingsStore.settings.isEnabled && vault.isSessionAuthorized) ? theme.appleGreen : theme.appleOrange
                            )
                        }
                        Text("Unlock your Mac automatically using on-device Face ID recognition.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Toggle("", isOn: $settingsStore.settings.isEnabled)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .onChange(of: settingsStore.settings.isEnabled) { _, _ in
                            coordinator.updateStatusBanner()
                        }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 15)

                AppleInsetDivider(leading: 16)

                HStack(spacing: 10) {
                    HStack(spacing: 6) {
                        Image(systemName: vault.isSessionAuthorized ? "lock.open.fill" : "lock.fill")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(vault.isSessionAuthorized ? theme.appleGreen : theme.appleOrange)
                        Text(vault.isSessionAuthorized ? "Encrypted Vault Unlocked" : "Vault Locked — Touch ID Required")
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    if vault.isSessionAuthorized {
                        Button("Test Face Unlock") {
                            coordinator.beginTestScan()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                        .disabled(vault.identities.isEmpty)

                        Button("Lock Vault") {
                            vault.lockSession()
                            coordinator.updateStatusBanner()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.regular)
                    } else {
                        Button {
                            Task {
                                let ok = await vault.authorizeSession(
                                    autoLockTimeout: settingsStore.settings.autoLockTimeout
                                )
                                if ok { coordinator.updateStatusBanner() }
                            }
                        } label: {
                            Label("Unlock with Touch ID", systemImage: "touchid")
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.regular)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
            }

            // System Permissions Section
            AppleSectionHeader("System Permissions")

            AppleSettingsCard {
                permissionRow(
                    icon: "camera.fill",
                    iconBg: Color(red: 0.00, green: 0.48, blue: 1.00),
                    title: "Camera Access",
                    subtitle: "Processes frames strictly in memory; photos are never saved to disk.",
                    granted: coordinator.isCameraGranted,
                    theme: theme
                ) {
                    Task {
                        _ = await CameraManager.requestPermission()
                        coordinator.refreshPermissions()
                    }
                }

                AppleInsetDivider(leading: 54)

                permissionRow(
                    icon: "accessibility",
                    iconBg: Color(red: 0.35, green: 0.34, blue: 0.84),
                    title: "Accessibility",
                    subtitle: "Allows Lookin to enter your encrypted password at the macOS lock screen.",
                    granted: coordinator.isAccessibilityGranted,
                    theme: theme
                ) {
                    PasswordTyper.requestAccessibilityPrompt()
                    coordinator.refreshPermissions()
                }

                AppleInsetDivider(leading: 54)

                permissionRow(
                    icon: "touchid",
                    iconBg: Color(red: 0.20, green: 0.78, blue: 0.35),
                    title: "Touch ID & Keychain Vault",
                    subtitle: "Secures your 256-bit AES-GCM master key inside macOS Keychain.",
                    granted: vault.isSessionAuthorized,
                    theme: theme
                ) {
                    Task {
                        _ = await vault.authorizeSession(
                            autoLockTimeout: settingsStore.settings.autoLockTimeout
                        )
                        coordinator.updateStatusBanner()
                    }
                }
            }

            // Official Apple-style Privacy Footnote
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "hand.raised.fill")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .padding(.top, 1)
                Text("Mac cameras are 2D webcams without TrueDepth infrared sensors. Lookin combines multi-cue liveness detection (glare, bezel, blink, and 3D head parallax) to block photos and screens, and is designed as a private convenience layer alongside Touch ID.")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, 6)
            .padding(.top, 2)
        }
    }

    private func statusPill(text: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(color)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(color)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(Capsule().fill(color.opacity(0.12)))
    }

    private func permissionRow(
        icon: String,
        iconBg: Color,
        title: String,
        subtitle: String,
        granted: Bool,
        theme: AppleTheme,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(iconBg.opacity(theme.isLight ? 0.14 : 0.22))
                    .frame(width: 28, height: 28)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(iconBg)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if granted {
                HStack(spacing: 4) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 12))
                    Text("Granted")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(theme.appleGreen)
            } else {
                Button("Grant", action: action)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: - 2. Identities & Password

    private func identitiesSection(theme: AppleTheme) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                AppleSectionHeader("Enrolled Faces")
                Spacer()
                Button {
                    ui.showEnrollmentSheet = true
                } label: {
                    Label("Add Face", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(!vault.isSessionAuthorized)
            }

            AppleSettingsCard {
                if !vault.isSessionAuthorized {
                    HStack(spacing: 10) {
                        Image(systemName: "lock.fill")
                            .foregroundStyle(theme.appleOrange)
                        Text("Unlock the Vault with Touch ID on Overview to manage face identities.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                        Spacer()
                    }
                    .padding(16)
                } else if vault.identities.isEmpty {
                    VStack(spacing: 10) {
                        Image(systemName: "faceid")
                            .font(.system(size: 32, weight: .light))
                            .foregroundStyle(.secondary)
                        Text("No Faces Enrolled Yet")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Enroll your face across 9 angles for fast, reliable lock-screen recognition.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                        Button("Enroll Your First Face") {
                            ui.showEnrollmentSheet = true
                        }
                        .buttonStyle(.borderedProminent)
                        .padding(.top, 4)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 26)
                } else {
                    ForEach(Array(vault.identities.enumerated()), id: \.element.id) { index, identity in
                        if index > 0 {
                            AppleInsetDivider(leading: 54)
                        }
                        HStack(spacing: 12) {
                            ZStack {
                                Circle()
                                    .fill((identity.isEnabled ? theme.appleGreen : Color.secondary).opacity(0.14))
                                    .frame(width: 30, height: 30)
                                Image(systemName: "person.fill")
                                    .font(.system(size: 13.5, weight: .medium))
                                    .foregroundStyle(identity.isEnabled ? theme.appleGreen : .secondary)
                            }

                            VStack(alignment: .leading, spacing: 2) {
                                Text(identity.name)
                                    .font(.system(size: 13, weight: .medium))
                                let isV2 = identity.samples.contains { FaceEmbeddingEngine.isCompatibleEmbedding($0.vector) }
                                Text(isV2
                                     ? "\(identity.samples.count) pose embeddings · Strict Biometric v2"
                                     : "Legacy v1 face — delete & re-enroll for Strict Biometric v2")
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(isV2 ? Color.secondary : theme.appleOrange)
                            }

                            Spacer()

                            Toggle("", isOn: Binding(
                                get: { identity.isEnabled },
                                set: { _ in try? vault.toggleIdentity(id: identity.id) }
                            ))
                            .toggleStyle(.switch)
                            .labelsHidden()

                            Button(role: .destructive) {
                                try? vault.deleteIdentity(id: identity.id)
                                coordinator.updateStatusBanner()
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 12.5))
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .padding(.leading, 6)
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                    }
                }
            }

            AppleSectionHeader("Mac Login Password")

            AppleSettingsCard {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 8) {
                        Image(systemName: vault.hasStoredPassword ? "checkmark.shield.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 13))
                            .foregroundStyle(vault.hasStoredPassword ? theme.appleGreen : theme.appleOrange)
                        Text(vault.hasStoredPassword
                             ? "Mac login password is encrypted and stored in your Keychain vault."
                             : "Save your Mac login password so Lookin can unlock your screen automatically.")
                            .font(.system(size: 12.5))
                            .foregroundStyle(vault.hasStoredPassword ? .primary : theme.appleOrange)
                    }

                    HStack(spacing: 10) {
                        SecureField("Enter your Mac login password", text: $ui.macPasswordInput)
                            .textFieldStyle(.roundedBorder)
                        Button("Save Encrypted") {
                            do {
                                try vault.saveMacPassword(ui.macPasswordInput)
                                ui.macPasswordInput = ""
                                ui.passwordStatusMessage = "Password encrypted with AES-256-GCM and saved."
                            } catch {
                                ui.passwordStatusMessage = error.localizedDescription
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(!vault.isSessionAuthorized || ui.macPasswordInput.isEmpty)
                    }

                    if let msg = ui.passwordStatusMessage {
                        Text(msg)
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(16)
            }
        }
    }

    // MARK: - 3. Security & Liveness

    private func securitySection(theme: AppleTheme) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            AppleSectionHeader("Unlock Triggers")

            AppleSettingsCard {
                appleToggleRow(
                    title: "Scan automatically on wake from sleep",
                    subtitle: "Starts Face ID as soon as your MacBook display wakes up.",
                    isOn: $settingsStore.settings.triggerOnWake
                )
                AppleInsetDivider()
                appleToggleRow(
                    title: "Scan immediately when screen locks",
                    subtitle: "Activates Face ID right after locking with Ctrl + Cmd + Q.",
                    isOn: $settingsStore.settings.triggerOnLock
                )
                AppleInsetDivider()
                appleToggleRow(
                    title: "Scan when Spacebar is pressed at lock screen",
                    subtitle: "Tap Spacebar anytime on the lock screen to trigger a fresh scan.",
                    isOn: $settingsStore.settings.triggerOnSpacebar
                )
            }

            AppleSectionHeader("Recognition & Anti-Spoofing")

            AppleSettingsCard {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Match Similarity Threshold")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Text("\(Int(settingsStore.settings.similarityThreshold * 100))%")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $settingsStore.settings.similarityThreshold, in: 0.55...0.92, step: 0.01)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                AppleInsetDivider()

                HStack {
                    Text("Liveness Strictness")
                        .font(.system(size: 13, weight: .medium))
                    Spacer()
                    Picker("", selection: $settingsStore.settings.livenessStrictness) {
                        ForEach(LivenessStrictness.allCases) { level in
                            Text(level.rawValue).tag(level)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 240)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)

                AppleInsetDivider()

                HStack {
                    Text("Auto-Lock Vault Session")
                        .font(.system(size: 13, weight: .medium))
                    Spacer()
                    Picker("", selection: $settingsStore.settings.autoLockTimeout) {
                        ForEach(AutoLockTimeout.allCases) { t in
                            Text(t.label).tag(t)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 150)
                    .onChange(of: settingsStore.settings.autoLockTimeout) { _, newVal in
                        vault.scheduleAutoLock(timeout: newVal)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }

            AppleSectionHeader("Reset")

            AppleSettingsCard {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Erase All Biometric & Vault Data")
                            .font(.system(size: 13, weight: .medium))
                        Text("Permanently removes encrypted embeddings, stored password, and Keychain key.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Erase All Data…", role: .destructive) {
                        ui.showWipeConfirmation = true
                    }
                    .buttonStyle(.bordered)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
    }

    // MARK: - 4. Notch, Lighting & Appearance

    private func appearanceSection(theme: AppleTheme) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            AppleSectionHeader("App Appearance")

            AppleSettingsCard {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Theme")
                            .font(.system(size: 13, weight: .medium))
                        Text("Choose Light (default) or Dark appearance for Lookin's window.")
                            .font(.system(size: 11.5))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Picker("", selection: $settingsStore.settings.appearanceMode) {
                        ForEach(AppAppearanceMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 150)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }

            AppleSectionHeader("Dynamic Island & Feedback")

            AppleSettingsCard {
                appleToggleRow(
                    title: "Show Dynamic Island Face ID animations",
                    subtitle: "Displays the Apple-style Face ID lock-on, 3D orbital spin, and checkmark at the notch.",
                    isOn: $settingsStore.settings.showNotchAnimations
                )
                AppleInsetDivider()
                appleToggleRow(
                    title: "Trackpad haptic feedback",
                    subtitle: "Subtle tactile tap when Face ID unlocks or retries.",
                    isOn: $settingsStore.settings.enableTrackpadHaptics
                )
            }

            AppleSectionHeader("Edge Light & Camera")

            AppleSettingsCard {
                appleToggleRow(
                    title: "Glow screen edges in low light",
                    subtitle: "Softly illuminates your face automatically in dark rooms.",
                    isOn: $settingsStore.settings.enableEdgeLight
                )

                AppleInsetDivider()

                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("Low-Light Trigger Threshold")
                            .font(.system(size: 13, weight: .medium))
                        Spacer()
                        Text("\(Int(settingsStore.settings.edgeLightLuminanceThreshold * 100))%")
                            .font(.system(size: 13, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $settingsStore.settings.edgeLightLuminanceThreshold, in: 0.08...0.50, step: 0.02)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                AppleInsetDivider()

                let cameras = CameraManager.availableCameras()
                HStack {
                    Text("Active Camera")
                        .font(.system(size: 13, weight: .medium))
                    Spacer()
                    Picker("", selection: Binding(
                        get: { settingsStore.settings.preferredCameraID ?? "" },
                        set: { settingsStore.settings.preferredCameraID = $0.isEmpty ? nil : $0 }
                    )) {
                        Text("System Default (Built-in)").tag("")
                        ForEach(cameras) { cam in
                            Text(cam.name).tag(cam.id)
                        }
                    }
                    .labelsHidden()
                    .frame(width: 220)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
            }
        }
    }

    // MARK: - 5. Trusted Places

    private func trustedPlacesSection(theme: AppleTheme) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            AppleSectionHeader("Wi-Fi Trust Policy")

            AppleSettingsCard {
                appleToggleRow(
                    title: "Only allow Face Unlock on trusted Wi-Fi networks",
                    subtitle: "Automatically pauses Face Unlock when you're on public or unknown Wi-Fi.",
                    isOn: $settingsStore.settings.requireTrustedPlaces
                )
                .onChange(of: settingsStore.settings.requireTrustedPlaces) { _, _ in
                    coordinator.updateStatusBanner()
                }
            }

            AppleSectionHeader("Current Network")

            AppleSettingsCard {
                HStack(spacing: 12) {
                    Image(systemName: "wifi")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(theme.appleBlue)
                    Text(trustedPlaces.currentSSID ?? "Not detected (grant Location access if macOS hides SSID)")
                        .font(.system(size: 13))
                        .foregroundStyle(trustedPlaces.currentSSID != nil ? .primary : .secondary)
                    Spacer()
                    Button("Refresh") {
                        trustedPlaces.refreshCurrentNetwork()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    if let ssid = trustedPlaces.currentSSID {
                        Button("Trust \"\(ssid)\"") {
                            addTrustedSSID(ssid)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                    } else {
                        Button("Allow Location") {
                            trustedPlaces.requestLocationPermission()
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }

            AppleSectionHeader("Trusted Networks")

            AppleSettingsCard {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 10) {
                        TextField("Add Wi-Fi SSID manually (e.g. Home_5G)", text: $ui.customSSIDInput)
                            .textFieldStyle(.roundedBorder)
                        Button("Add") {
                            addTrustedSSID(ui.customSSIDInput)
                            ui.customSSIDInput = ""
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(ui.customSSIDInput.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                    .padding(16)

                    if settingsStore.settings.trustedWiFiNetworks.isEmpty {
                        AppleInsetDivider()
                        Text("No trusted networks added yet.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                    } else {
                        ForEach(settingsStore.settings.trustedWiFiNetworks) { net in
                            AppleInsetDivider()
                            HStack {
                                Image(systemName: "checkmark.shield.fill")
                                    .foregroundStyle(theme.appleGreen)
                                Text(net.ssid)
                                    .font(.system(size: 13, weight: .medium))
                                Spacer()
                                Button(role: .destructive) {
                                    settingsStore.settings.trustedWiFiNetworks.removeAll { $0.id == net.id }
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 11)
                        }
                    }
                }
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

    // MARK: - 6. Face Lab (Live Telemetry & Diagnostics)

    private func faceLabSection(theme: AppleTheme) -> some View {
        let m = coordinator.faceLabMetrics
        return VStack(alignment: .leading, spacing: 18) {
            HStack {
                AppleSectionHeader("Live Recognition Telemetry")
                Spacer()
                Text(String(format: "%.1f FPS", m.fps))
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(theme.appleGreen)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 3)
                    .background(Capsule().fill(theme.appleGreen.opacity(0.14)))
            }

            HStack(alignment: .top, spacing: 16) {
                CameraPreviewView(session: coordinator.camera.session)
                    .frame(width: 248, height: 224)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(m.faceDetected ? theme.appleGreen : theme.cardBorder, lineWidth: m.faceDetected ? 2 : 1)
                    )

                AppleSettingsCard {
                    VStack(spacing: 0) {
                        metricRow("Engine", m.embeddingProvider)
                        AppleInsetDivider()
                        metricRow("Face Detected", m.faceDetected ? "Yes" : "No")
                        AppleInsetDivider()
                        metricRow("Best Match", m.bestMatchName)
                        AppleInsetDivider()
                        metricRow("Similarity", String(format: "%.1f%% (Min %d%%)", m.similarityScore * 100, Int(settingsStore.settings.similarityThreshold * 100)))
                        AppleInsetDivider()
                        metricRow("Head Yaw / Pitch", String(format: "%.1f° / %.1f°", m.yawDegrees, m.pitchDegrees))
                        AppleInsetDivider()
                        metricRow("Liveness", m.liveness.isLive ? "Live (\(m.liveness.confirmCue ?? "OK"))" : (m.liveness.spoofReason ?? "Checking…"))
                        AppleInsetDivider()
                        metricRow("Glare / Ambient", String(format: "%.1f%% / %.0f%%", m.liveness.glareRatio * 100, m.liveness.ambientLuminance * 100))
                    }
                }
            }

            AppleSectionHeader("Recent Lock-Screen & Unlock Event Log")

            AppleSettingsCard {
                VStack(alignment: .leading, spacing: 5) {
                    if coordinator.recentEvents.isEmpty {
                        Text("No unlock events yet. Lock your Mac (Ctrl + Cmd + Q) or click Test Face Unlock to see diagnostics here.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(coordinator.recentEvents.prefix(10), id: \.self) { line in
                            Text(line)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.primary)
                                .textSelection(.enabled)
                        }
                    }
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    // MARK: - Shared Row Helpers

    private func appleToggleRow(title: String, subtitle: String, isOn: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                Text(subtitle)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Toggle("", isOn: isOn)
                .toggleStyle(.switch)
                .labelsHidden()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 11)
    }

    private func metricRow(_ label: String, _ value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .monospacedDigit()
                .lineLimit(1)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
    }
}
