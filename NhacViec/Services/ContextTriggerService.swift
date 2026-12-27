import Foundation
import AVFoundation
import CoreLocation

@MainActor
final class ContextTriggerService: NSObject, ObservableObject {
    static let shared = ContextTriggerService()

    @Published var isHeadphonesConnected: Bool = false
    @Published var connectedAudioDeviceName: String? = nil
    @Published var locationAuthorizationStatus: CLAuthorizationStatus = .notDetermined
    @Published var lastTriggeredBanner: String? = nil

    private let locationManager = CLLocationManager()
    private var pendingSaveHomeCompletion: ((SavedHomeLocation?) -> Void)?

    private override init() {
        super.init()
        locationManager.delegate = self
        locationAuthorizationStatus = locationManager.authorizationStatus
        setupAudioRouteObserver()
        refreshAudioRoute()
    }

    // MARK: - AirPods / Headphones Route Detection

    private func setupAudioRouteObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioRouteChange),
            name: AVAudioSession.routeChangeNotification,
            object: nil
        )
    }

    @objc private func handleAudioRouteChange(_ notification: Notification) {
        Task { @MainActor in
            let wasConnected = self.isHeadphonesConnected
            self.refreshAudioRoute()
            if !wasConnected && self.isHeadphonesConnected {
                self.fireContextualTasks(for: .airpodsConnected)
            }
        }
    }

    func refreshAudioRoute() {
        let outputs = AVAudioSession.sharedInstance().currentRoute.outputs
        let headphonePorts: Set<AVAudioSession.Port> = [
            .bluetoothA2DP, .bluetoothHFP, .bluetoothLE, .headphones
        ]
        if let match = outputs.first(where: { headphonePorts.contains($0.portType) }) {
            isHeadphonesConnected = true
            connectedAudioDeviceName = match.portName
        } else {
            isHeadphonesConnected = false
            connectedAudioDeviceName = nil
        }
    }

    // MARK: - Home Geofencing

    func requestLocationAndSaveHome(completion: @escaping (SavedHomeLocation?) -> Void) {
        pendingSaveHomeCompletion = completion
        if locationManager.authorizationStatus == .notDetermined {
            locationManager.requestWhenInUseAuthorization()
        } else if locationManager.authorizationStatus == .authorizedWhenInUse || locationManager.authorizationStatus == .authorizedAlways {
            locationManager.requestLocation()
        } else {
            completion(nil)
            pendingSaveHomeCompletion = nil
        }
    }

    func startMonitoringHome(_ home: SavedHomeLocation) {
        guard CLLocationManager.isMonitoringAvailable(for: CLCircularRegion.self) else { return }
        let center = CLLocationCoordinate2D(latitude: home.latitude, longitude: home.longitude)
        let region = CLCircularRegion(center: center, radius: home.radiusMeters, identifier: "nhacviec_home_region")
        region.notifyOnEntry = true
        region.notifyOnExit = false
        locationManager.startMonitoring(for: region)
    }

    func fireContextualTasks(for trigger: ContextTrigger) {
        let tasks = AppGroupStore.shared.loadTasks()
            .filter { !$0.isCompleted && !$0.isSomeday && $0.contextTrigger == trigger }

        guard !tasks.isEmpty else { return }
        let titles = tasks.prefix(3).map(\.title).joined(separator: ", ")
        let headline = trigger == .airpodsConnected
            ? "🎧 Đã kết nối tai nghe — Gợi ý ngay: \(titles)"
            : "🏠 Chào mừng về nhà — Đừng quên: \(titles)"

        lastTriggeredBanner = headline
        NotificationManager.shared.sendImmediateContextNotification(
            title: trigger == .airpodsConnected ? "🎧 Đã kết nối tai nghe" : "🏠 Bạn vừa về đến nhà",
            body: titles
        )
    }
}

extension ContextTriggerService: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.locationAuthorizationStatus = status
            if (status == .authorizedWhenInUse || status == .authorizedAlways), self.pendingSaveHomeCompletion != nil {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let loc = locations.last else { return }
        let saved = SavedHomeLocation(
            latitude: loc.coordinate.latitude,
            longitude: loc.coordinate.longitude,
            radiusMeters: 150,
            label: "Nhà của tôi"
        )
        Task { @MainActor in
            self.startMonitoringHome(saved)
            self.pendingSaveHomeCompletion?(saved)
            self.pendingSaveHomeCompletion = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.pendingSaveHomeCompletion?(nil)
            self.pendingSaveHomeCompletion = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didEnterRegion region: CLRegion) {
        guard region.identifier == "nhacviec_home_region" else { return }
        Task { @MainActor in
            self.fireContextualTasks(for: .arrivingHome)
        }
    }
}
