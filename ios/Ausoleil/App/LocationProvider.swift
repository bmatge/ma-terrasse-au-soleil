import CoreLocation

enum LocationError: Error { case denied, unavailable }

/// Une position à la demande, sans suivi : l'app n'en a besoin qu'au moment d'une recherche.
final class LocationProvider: NSObject, CLLocationManagerDelegate {
  private let manager = CLLocationManager()
  private var continuation: CheckedContinuation<CLLocationCoordinate2D, Error>?

  override init() {
    super.init()
    manager.delegate = self
    manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
  }

  @MainActor
  func current() async throws -> CLLocationCoordinate2D {
    if manager.authorizationStatus == .denied || manager.authorizationStatus == .restricted {
      throw LocationError.denied
    }
    continuation?.resume(throwing: LocationError.unavailable)
    return try await withCheckedThrowingContinuation { continuation in
      self.continuation = continuation
      if manager.authorizationStatus == .notDetermined {
        manager.requestWhenInUseAuthorization()   // la suite arrive par le délégué
      } else {
        manager.requestLocation()
      }
    }
  }

  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    guard continuation != nil else { return }
    switch manager.authorizationStatus {
    case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
    case .denied, .restricted: finish(.failure(LocationError.denied))
    default: break
    }
  }

  func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
    if let coordinate = locations.last?.coordinate { finish(.success(coordinate)) }
  }

  func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
    let denied = (error as? CLError)?.code == .denied
    finish(.failure(denied ? LocationError.denied : LocationError.unavailable))
  }

  private func finish(_ result: Result<CLLocationCoordinate2D, Error>) {
    continuation?.resume(with: result)
    continuation = nil
  }
}
