//
//  LocationManager.swift
//  ClimatSolaire
//
//  Created by tplocal on 13/12/2026.
//

import CoreLocation
import Observation


@MainActor
@Observable

final class LocationManager: NSObject, CLLocationManagerDelegate {
    private(set) var authorization: CLAuthorizationStatus = .notDetermined
    private(set) var lastLocation: CLLocation?
    private(set) var lastError : String?
    private let manager = CLLocationManager()
    
    var isAuthorized: Bool { authorization == .authorizedWhenInUse || authorization == .authorizedAlways}
    
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
        authorization = manager.authorizationStatus
    }
    
    func requestPermissionIfNeeded() {
        if authorization == .notDetermined { manager.requestWhenInUseAuthorization() }
        else if isAuthorized { manager.requestLocation() }
    }
    
    nonisolated func locationManagerDidChangeAuthorization(_ m: CLLocationManager) {
        let s = m.authorizationStatus
        MainActor.assumeIsolated {
                    authorization = s
                    if isAuthorized { manager.requestLocation() }
                }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didUpdateLocations l: [CLLocation]) {
        guard let loc = l.last else { return }
        MainActor.assumeIsolated { lastLocation = loc }
    }
    nonisolated func locationManager(_ m: CLLocationManager, didFailWithError e: Error) {
        let message = e.localizedDescription
        MainActor.assumeIsolated {lastError = message }
    }

}
