import Foundation
import CoreWLAN
import CoreLocation

/// Evaluates whether the Mac is currently on a trusted Wi-Fi network.
@MainActor
public final class TrustedPlacesManager: NSObject, ObservableObject, CLLocationManagerDelegate {
    public static let shared = TrustedPlacesManager()

    @Published public private(set) var currentSSID: String? = nil
    @Published public private(set) var locationStatus: CLAuthorizationStatus = .notDetermined

    private let locationManager = CLLocationManager()

    private override init() {
        super.init()
        locationManager.delegate = self
        locationStatus = locationManager.authorizationStatus
        refreshCurrentNetwork()
    }

    public func requestLocationPermission() {
        locationManager.requestWhenInUseAuthorization()
    }

    public func refreshCurrentNetwork() {
        let client = CWWiFiClient.shared()
        currentSSID = client.interface()?.ssid()
    }

    public func isCurrentEnvironmentTrusted(settings: LookinSettings) -> (trusted: Bool, activeNetwork: String) {
        refreshCurrentNetwork()
        let activeName = currentSSID ?? "Unknown Network"

        guard settings.requireTrustedPlaces else {
            return (true, activeName)
        }

        let enabledSSIDs = Set(
            settings.trustedWiFiNetworks
                .filter(\.isEnabled)
                .map { $0.ssid.lowercased() }
        )

        guard let ssid = currentSSID?.lowercased(), !ssid.isEmpty else {
            return (false, "No Wi-Fi / Location Permission Needed")
        }

        return (enabledSSIDs.contains(ssid), activeName)
    }

    nonisolated public func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.locationStatus = status
            self.refreshCurrentNetwork()
        }
    }
}
