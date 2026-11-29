import UIKit

final class ClubCell: UITableViewCell {
    @IBOutlet private weak var clubIconImageView: UIImageView!
    @IBOutlet private weak var clubNameLabel: UILabel!
    @IBOutlet private weak var categoryLabel: UILabel!

    func configure(with club: Club) {
        let name = club.name ?? "Untitled Club"
        let category = club.category ?? "Campus Organization"
        let iconName = club.iconName ?? "person.3.fill"

        clubNameLabel.text = name
        categoryLabel.text = category
        clubIconImageView.image = UIImage(systemName: iconName)
        clubIconImageView.tintColor = .systemIndigo
        accessibilityLabel = "\(name), \(category)"
    }
}
