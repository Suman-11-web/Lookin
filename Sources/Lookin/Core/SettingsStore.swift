import Foundation

@MainActor
public final class SettingsStore: ObservableObject {
    public static let shared = SettingsStore()

    @Published public var settings: LookinSettings {
        didSet { save() }
    }

    private let key = "com.lookin.mac.settings.v3"

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(LookinSettings.self, from: data) {
            self.settings = decoded
        } else if let oldData = UserDefaults.standard.data(forKey: "com.lookin.mac.settings.v2"),
                  var migrated = try? JSONDecoder().decode(LookinSettings.self, from: oldData) {
            // Migrate to Strict Biometric v2 defaults
            migrated.similarityThreshold = max(0.72, migrated.similarityThreshold)
            migrated.livenessStrictness = .heavy
            migrated.triggerOnLock = true
            self.settings = migrated
        } else {
            self.settings = LookinSettings()
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(settings) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    public func resetToDefaults() {
        settings = LookinSettings()
    }
}
