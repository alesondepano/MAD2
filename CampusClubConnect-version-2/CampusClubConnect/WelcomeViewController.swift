import UIKit

final class WelcomeViewController: UIViewController {
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var nameTextField: UITextField!
    @IBOutlet private weak var reminderSwitch: UISwitch!
    @IBOutlet private weak var roleSegmentedControl: UISegmentedControl!

    private enum DefaultsKey {
        static let studentName = "studentName"
        static let notificationsEnabled = "notificationsEnabled"
        static let selectedRoleIndex = "selectedRoleIndex"
        static let hasSavedWelcomeValues = "hasSavedWelcomeValues"
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        titleLabel.text = "Campus Club Connect"
        nameTextField.delegate = self
        restoreWelcomeValues()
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

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard
            segue.identifier == "ShowConfirmationSegue",
            let destination = segue.destination as? ConfirmationViewController
        else {
            return
        }

        let enteredName = nameTextField.text?
            .trimmingCharacters(in: .whitespacesAndNewlines) ?? ""

        // A default keeps the confirmation valid for empty or whitespace-only input.
        destination.name = enteredName.isEmpty ? "Club Member" : enteredName
        destination.wantsReminders = reminderSwitch.isOn
        destination.role = roleSegmentedControl.selectedSegmentIndex == 1 ? "Officer" : "Member"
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
