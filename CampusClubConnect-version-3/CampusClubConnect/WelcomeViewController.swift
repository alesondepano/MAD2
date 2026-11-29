import PhotosUI
import UIKit

final class WelcomeViewController: UIViewController {
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var profileImageView: UIImageView!
    @IBOutlet private weak var nameTextField: UITextField!
    @IBOutlet private weak var reminderSwitch: UISwitch!
    @IBOutlet private weak var roleSegmentedControl: UISegmentedControl!

    private enum DefaultsKey {
        static let studentName = "studentName"
        static let notificationsEnabled = "notificationsEnabled"
        static let selectedRoleIndex = "selectedRoleIndex"
        static let hasSavedWelcomeValues = "hasSavedWelcomeValues"
    }

    private let profilePhotoFilename = "profile-photo.jpg"

    override func viewDidLoad() {
        super.viewDidLoad()

        titleLabel.text = "Campus Club Connect"
        nameTextField.delegate = self
        configureProfileImage()
        restoreWelcomeValues()
        loadSavedProfilePhoto()
    }

    @IBAction private func choosePhotoButtonTapped(_ sender: UIButton) {
        var configuration = PHPickerConfiguration()
        configuration.selectionLimit = 1
        configuration.filter = .images

        let picker = PHPickerViewController(configuration: configuration)
        picker.delegate = self
        present(picker, animated: true)
    }

    @IBAction private func joinButtonTapped(_ sender: UIButton) {
        nameTextField.resignFirstResponder()
        saveWelcomeValues()
        performSegue(withIdentifier: "ShowConfirmationSegue", sender: self)
    }

    @IBAction private func browseClubsButtonTapped(_ sender: UIButton) {
        nameTextField.resignFirstResponder()
        saveWelcomeValues()
        performSegue(withIdentifier: "ShowClubListSegue", sender: self)
    }

    @IBAction private func campusMapButtonTapped(_ sender: UIButton) {
        nameTextField.resignFirstResponder()
        saveWelcomeValues()
        performSegue(withIdentifier: "ShowCampusMapSegue", sender: self)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard
            segue.identifier == "ShowConfirmationSegue",
            let destination = segue.destination as? ConfirmationViewController
        else {
            return
        }

        let enteredName = nameTextField.text?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        destination.name = enteredName.isEmpty ? "Club Member" : enteredName
        destination.wantsReminders = reminderSwitch.isOn
        destination.role = roleSegmentedControl.selectedSegmentIndex == 1 ? "Officer" : "Member"
    }

    private func configureProfileImage() {
        profileImageView.image = UIImage(systemName: "person.crop.circle.fill")
        profileImageView.tintColor = .systemIndigo
        profileImageView.contentMode = .scaleAspectFill
        profileImageView.clipsToBounds = true
        profileImageView.layer.cornerRadius = 48
        profileImageView.accessibilityLabel = "Profile photo"
    }

    private func profilePhotoURL() -> URL? {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
            .first?
            .appendingPathComponent(profilePhotoFilename)
    }

    private func loadSavedProfilePhoto() {
        guard
            let photoURL = profilePhotoURL(),
            FileManager.default.fileExists(atPath: photoURL.path),
            let image = UIImage(contentsOfFile: photoURL.path)
        else {
            return
        }

        profileImageView.image = image
    }

    private func saveProfilePhoto(_ image: UIImage) {
        guard
            let photoURL = profilePhotoURL(),
            let jpegData = image.jpegData(compressionQuality: 0.82)
        else {
            print("The selected profile photo could not be converted to JPEG.")
            return
        }

        do {
            try jpegData.write(to: photoURL, options: .atomic)
        } catch {
            print("Profile photo save failed: \(error.localizedDescription)")
        }
    }

    private func saveWelcomeValues() {
        let defaults = UserDefaults.standard
        defaults.set(nameTextField.text ?? "", forKey: DefaultsKey.studentName)
        defaults.set(reminderSwitch.isOn, forKey: DefaultsKey.notificationsEnabled)
        defaults.set(roleSegmentedControl.selectedSegmentIndex, forKey: DefaultsKey.selectedRoleIndex)
        defaults.set(true, forKey: DefaultsKey.hasSavedWelcomeValues)

        // Commit before navigation so even an immediate force-quit preserves the form.
        defaults.synchronize()
    }

    private func restoreWelcomeValues() {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: DefaultsKey.hasSavedWelcomeValues) else {
            roleSegmentedControl.selectedSegmentIndex = 0
            reminderSwitch.isOn = false
            return
        }

        nameTextField.text = defaults.string(forKey: DefaultsKey.studentName) ?? ""
        reminderSwitch.isOn = defaults.bool(forKey: DefaultsKey.notificationsEnabled)

        let savedRoleIndex = defaults.integer(forKey: DefaultsKey.selectedRoleIndex)
        roleSegmentedControl.selectedSegmentIndex =
            roleSegmentedControl.numberOfSegments > savedRoleIndex ? savedRoleIndex : 0
    }
}

extension WelcomeViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

extension WelcomeViewController: PHPickerViewControllerDelegate {
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) {
        picker.dismiss(animated: true)

        guard
            let provider = results.first?.itemProvider,
            provider.canLoadObject(ofClass: UIImage.self)
        else {
            return
        }

        provider.loadObject(ofClass: UIImage.self) { [weak self] object, error in
            if let error {
                print("Profile photo loading failed: \(error.localizedDescription)")
                return
            }
            guard let image = object as? UIImage else {
                print("The selected photo was not a supported image.")
                return
            }

            DispatchQueue.main.async {
                self?.profileImageView.image = image
                self?.saveProfilePhoto(image)
            }
        }
    }
}
