import UIKit
import MapKit
import CoreLocation

final class DetailViewController: UIViewController, CLLocationManagerDelegate {
    @IBOutlet private weak var messageLabel: UILabel!
    @IBOutlet private weak var campusMapView: MKMapView!
    @IBOutlet private weak var distanceLabel: UILabel!

    var studentName: String = "Student"
    var notificationsEnabled: Bool = false
    var selectedRole: String = "Student"
    var preferredEventDate: Date = Date()
    var guestCount: Int = 1
    var announcement: CampusAnnouncement?

    private let locationManager = CLLocationManager()

    private enum CampusLocation {
        static let coordinate = CLLocationCoordinate2D(
            latitude: 14.6255,
            longitude: 121.0034
        )
    }

    private enum LibraryLocation {
        static let coordinate = CLLocationCoordinate2D(
            latitude: 14.6262,
            longitude: 121.0041
        )
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        messageLabel.numberOfLines = 0
        distanceLabel.text = "Location permission is required to calculate distance."

        configureCampusMap()
        configureLocationManager()

        if let announcement {
            display(announcement)
        } else {
            displayStudentInformation()
        }
    }

    private func configureCampusMap() {
        let region = MKCoordinateRegion(
            center: CampusLocation.coordinate,
            latitudinalMeters: 500,
            longitudinalMeters: 500
        )
        campusMapView.setRegion(region, animated: false)

        let campusAnnotation = MKPointAnnotation()
        campusAnnotation.coordinate = CampusLocation.coordinate
        campusAnnotation.title = "Campus"

        let libraryAnnotation = MKPointAnnotation()
        libraryAnnotation.coordinate = LibraryLocation.coordinate
        libraryAnnotation.title = "Campus Library"

        campusMapView.addAnnotations([campusAnnotation, libraryAnnotation])
    }

    private func configureLocationManager() {
        locationManager.delegate = self

        switch locationManager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            locationManager.requestLocation()
        case .denied, .restricted:
            distanceLabel.text = "Location access denied."
        case .notDetermined:
            locationManager.requestWhenInUseAuthorization()
        @unknown default:
            distanceLabel.text = "Location status unavailable."
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            manager.requestLocation()
        case .denied, .restricted:
            distanceLabel.text = "Location access denied."
        case .notDetermined:
            break
        @unknown default:
            distanceLabel.text = "Location status unavailable."
        }
    }

    func locationManager(
        _ manager: CLLocationManager,
        didUpdateLocations locations: [CLLocation]
    ) {
        guard let currentLocation = locations.first else {
            return
        }

        let campusLocation = CLLocation(
            latitude: CampusLocation.coordinate.latitude,
            longitude: CampusLocation.coordinate.longitude
        )
        let distanceInMeters = currentLocation.distance(from: campusLocation)

        DispatchQueue.main.async { [weak self] in
            self?.distanceLabel.text = String(
                format: "You are approximately %.0f meters from campus.",
                distanceInMeters
            )
        }
    }

    func locationManager(
        _ manager: CLLocationManager,
        didFailWithError error: Error
    ) {
        DispatchQueue.main.async { [weak self] in
            self?.distanceLabel.text = "Unable to determine location."
            print("Location error: \(error.localizedDescription)")
        }
    }

    private func display(_ announcement: CampusAnnouncement) {
        title = announcement.category
        messageLabel.text = """
        \(announcement.title)

        Category: \(announcement.category)
        Date: \(announcement.date)
        Location: \(announcement.location)
        Priority: \(announcement.priority)
        Posted By: \(announcement.postedBy)
        """
    }

    private func displayStudentInformation() {
        title = "Campus Events"

        let cleanName = studentName.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayName = cleanName.isEmpty ? "Student" : cleanName
        let notificationStatus = notificationsEnabled ? "On" : "Off"
        let safeGuestCount = max(1, guestCount)

        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none

        messageLabel.text = """
        Welcome, \(displayName)!

        Role: \(selectedRole)
        Notifications: \(notificationStatus)
        Event Date: \(dateFormatter.string(from: preferredEventDate))
        Guests: \(safeGuestCount)
        """
    }
}
