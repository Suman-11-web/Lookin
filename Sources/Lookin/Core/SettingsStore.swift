import Foundation

@MainActor
public final class SettingsStore: ObservableObject {
    public static let shared = SettingsStore()

    @Published public var settings: LookinSettings {
        didSet { save() }
    }

    private let key = "com.lookin.mac.settings.v1"

    private init() {
        if let data = UserDefaults.standard.data(forKey: key),
           let decoded = try? JSONDecoder().decode(LookinSettings.self, from: data) {
            self.settings = decoded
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
