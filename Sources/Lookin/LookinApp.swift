import SwiftUI
import AppKit

@main
struct LookinApp: App {
    @NSApplicationDelegateAdaptor(LookinAppDelegate.self) private var appDelegate
    @ObservedObject private var coordinator = LookinCoordinator.shared
    @ObservedObject private var vault = VaultManager.shared
    @ObservedObject private var settingsStore = SettingsStore.shared
    @Environment(\.openWindow) private var openWindow

    var body: some Scene {
        Window("Lookin", id: "main-dashboard") {
            MainSettingsView()
                .preferredColorScheme(settingsStore.settings.appearanceMode == .light ? .light : .dark)
                .onAppear {
                    applyAppAppearance(settingsStore.settings.appearanceMode)
                }
                .onChange(of: settingsStore.settings.appearanceMode) { _, newMode in
                    applyAppAppearance(newMode)
                }
        }
        .defaultSize(width: 840, height: 600)
        .windowToolbarStyle(.unified)

        MenuBarExtra("Lookin", systemImage: settingsStore.settings.isEnabled ? "faceid" : "eye.slash") {
            Text("Lookin · \(coordinator.statusBanner)")
            Divider()

            Button("Open Lookin…") {
                NSApp.activate(ignoringOtherApps: true)
                openWindow(id: "main-dashboard")
            }
            .keyboardShortcut(",")

            Button("Test Face Unlock") {
                coordinator.beginTestScan()
            }
            .disabled(!vault.isSessionAuthorized || vault.identities.isEmpty)

            Toggle("Enable Face Unlock", isOn: $settingsStore.settings.isEnabled)
                .onChange(of: settingsStore.settings.isEnabled) { _, _ in
                    coordinator.updateStatusBanner()
                }

            Divider()

            if vault.isSessionAuthorized {
                Button("Lock Vault Session") {
                    vault.lockSession()
                    coordinator.updateStatusBanner()
                }
            } else {
                Button("Unlock Vault with Touch ID") {
                    Task {
                        _ = await vault.authorizeSession(
                            autoLockTimeout: settingsStore.settings.autoLockTimeout
                        )
                        coordinator.updateStatusBanner()
                    }
                }
            }

            Divider()

            Button("Quit Lookin") {
                coordinator.stopServices()
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        }
    }

    private func applyAppAppearance(_ mode: AppAppearanceMode) {
        NSApp.appearance = NSAppearance(named: mode == .light ? .aqua : .darkAqua)
    }
}

@MainActor
final class LookinAppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.regular)
        if let iconURL = Bundle.main.url(forResource: "AppIcon", withExtension: "icns"),
           let iconImage = NSImage(contentsOf: iconURL) {
            NSApp.applicationIconImage = iconImage
        }
        let mode = SettingsStore.shared.settings.appearanceMode
        NSApp.appearance = NSAppearance(named: mode == .light ? .aqua : .darkAqua)
        LookinCoordinator.shared.startServices()
    }

    func applicationWillTerminate(_ notification: Notification) {
        LookinCoordinator.shared.stopServices()
    }
}
