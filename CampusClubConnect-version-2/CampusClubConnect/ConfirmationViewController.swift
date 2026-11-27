import UIKit

final class ConfirmationViewController: UIViewController {
    @IBOutlet private weak var messageLabel: UILabel!

    var name: String = "Club Member"
    var wantsReminders: Bool = false
    var role: String = "Member"
    var club: Club?

    override func viewDidLoad() {
        super.viewDidLoad()

        messageLabel.numberOfLines = 0

        if let club {
            let clubName = club.name ?? "Untitled Club"
            let category = club.category ?? "Campus Organization"
            let iconName = club.iconName ?? "person.3.fill"

            title = "Club Details"
            messageLabel.text = """
            \(clubName)

            Category: \(category)
            Symbol: \(iconName)

            Explore this organization and connect with students who share your interests.
            """
        } else {
            let reminderStatus = wantsReminders ? "ON" : "OFF"
            let roleDescription = role == "Officer" ? "an Officer" : "a Member"

            messageLabel.text = """
            Thanks, \(name)!
            You've signed up as \(roleDescription).
            Meeting reminders: \(reminderStatus)
            """
        }
    }
}
