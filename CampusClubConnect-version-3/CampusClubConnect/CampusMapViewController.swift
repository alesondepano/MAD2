import CoreLocation
import MapKit
import UIKit

final class CampusMapViewController: UIViewController {
    @IBOutlet private weak var mapView: MKMapView!
    @IBOutlet private weak var distanceLabel: UILabel!

    private let locationManager = CLLocationManager()
    private let campusCoordinate = CLLocationCoordinate2D(
        latitude: 14.6041377,
        longitude: 120.9885516
    )

    override func viewDidLoad() {
        super.viewDidLoad()

        configureCampusMap()
        locationManager.delegate = self
        locationManager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        locationManager.requestWhenInUseAuthorization()
        updateForAuthorization(locationManager.authorizationStatus)
    }

    private func configureCampusMap() {
        let region = MKCoordinateRegion(
            center: campusCoordinate,
            latitudinalMeters: 1_200,
            longitudinalMeters: 1_200
        )
        mapView.setRegion(region, animated: false)
        mapView.showsUserLocation = true

        let annotation = MKPointAnnotation()
        annotation.coordinate = campusCoordinate
        annotation.title = "FEU Institute of Technology"
        mapView.addAnnotation(annotation)

        distanceLabel.text = "Waiting for location access…"
    }

    private func updateForAuthorization(_ status: CLAuthorizationStatus) {
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            distanceLabel.text = "Finding your distance from campus…"
            locationManager.requestLocation()
        case .denied:
            distanceLabel.text = "Location access is off. Enable it in Settings to calculate your distance."
        case .restricted:
            distanceLabel.text = "Location access is restricted on this device."
        case .notDetermined:
            distanceLabel.text = "Waiting for location permission…"
        @unknown default:
            distanceLabel.text = "Location status is unavailable."
        }
    }
}

extension CampusMapViewController: CLLocationManagerDelegate {
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        updateForAuthorization(manager.authorizationStatus)
    }

    func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        guard let currentLocation = locations.last else {
            distanceLabel.text = "Your current location could not be determined."
            return
        }

        let campusLocation = CLLocation(
            latitude: campusCoordinate.latitude,
            longitude: campusCoordinate.longitude
        )
        let distance = currentLocation.distance(from: campusLocation)
        distanceLabel.text = String(
            format: "You are approximately %.0f meters from FEU Tech.",
            distance
        )
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        distanceLabel.text = "Your current location is temporarily unavailable."
        print("Location request failed: \(error.localizedDescription)")
    }
}
