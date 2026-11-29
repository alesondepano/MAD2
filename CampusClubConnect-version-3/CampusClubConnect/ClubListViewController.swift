import CoreData
import UIKit

final class ClubListViewController: UIViewController {
    @IBOutlet private weak var tableView: UITableView!

    private var clubs: [Club] = []
    private var selectedClub: Club?
    private var hasRequestedRemoteSync = false
    private let clubService = ClubService()
    private let refreshControl = UIRefreshControl()

    private var context: NSManagedObjectContext? {
        (UIApplication.shared.delegate as? AppDelegate)?.persistentContainer.viewContext
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        tableView.dataSource = self
        tableView.delegate = self
        tableView.rowHeight = 76
        tableView.tableFooterView = UIView()

        refreshControl.addTarget(self, action: #selector(refreshClubs), for: .valueChanged)
        tableView.refreshControl = refreshControl

        loadClubs()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)

        guard !hasRequestedRemoteSync else { return }
        hasRequestedRemoteSync = true
        syncClubsFromRemote()
    }

    @objc private func refreshClubs() {
        syncClubsFromRemote()
    }

    @IBAction private func addClubTapped(_ sender: UIBarButtonItem) {
        let alert = UIAlertController(
            title: "Add Club",
            message: "Enter the new campus club's information.",
            preferredStyle: .alert
        )
        alert.addTextField { textField in
            textField.placeholder = "Club name"
            textField.autocapitalizationType = .words
        }
        alert.addTextField { textField in
            textField.placeholder = "Category"
            textField.autocapitalizationType = .words
        }
        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))
        alert.addAction(UIAlertAction(title: "Add", style: .default) { [weak self, weak alert] _ in
            guard
                let self,
                let fields = alert?.textFields,
                fields.count >= 2
            else {
                return
            }

            let name = fields[0].text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            let category = fields[1].text?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            self.insertClub(name: name, category: category)
        })
        present(alert, animated: true)
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        guard
            segue.identifier == "ShowClubDetailSegue",
            let destination = segue.destination as? ConfirmationViewController
        else {
            return
        }

        destination.club = selectedClub
    }

    private func syncClubsFromRemote() {
        clubService.fetchClubs { [weak self] result in
            DispatchQueue.main.async {
                guard let self else { return }
                self.refreshControl.endRefreshing()

                switch result {
                case .success(let remoteClubs):
                    guard !remoteClubs.isEmpty else {
                        print("Remote club sync returned an empty collection; keeping saved clubs.")
                        return
                    }
                    self.replaceLocalClubs(with: remoteClubs)
                case .failure(let error):
                    // Existing Core Data records remain available when the network is offline.
                    print("Remote club sync failed; showing saved clubs: \(error.localizedDescription)")
                    if self.clubs.isEmpty {
                        self.showError(message: "Clubs could not be downloaded. Please try again.")
                    }
                }
            }
        }
    }

    private func replaceLocalClubs(with remoteClubs: [ClubDTO]) {
        guard let context else {
            showError(message: "The club database is unavailable.")
            return
        }

        do {
            let existingClubs = try context.fetch(Club.fetchRequest())
            existingClubs.forEach(context.delete)

            for remoteClub in remoteClubs {
                let club = Club(context: context)
                club.name = remoteClub.name
                club.category = remoteClub.category
                club.iconName = remoteClub.iconName
            }

            // Deletions and inserts are committed together to avoid a partially synced list.
            try context.save()
            loadClubs()
        } catch {
            context.rollback()
            showError(message: "Downloaded clubs could not be saved.")
            print("Core Data sync failed: \(error.localizedDescription)")
        }
    }

    private func loadClubs() {
        guard let context else {
            showError(message: "The club database is unavailable.")
            return
        }

        let request = Club.fetchRequest()
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]

        do {
            clubs = try context.fetch(request)
            if clubs.isEmpty {
                try seedClubs(in: context)
                clubs = try context.fetch(request)
            }
            tableView.reloadData()
        } catch {
            showError(message: "Clubs could not be loaded. Please try again.")
            print("Club fetch failed: \(error.localizedDescription)")
        }
    }

    private func seedClubs(in context: NSManagedObjectContext) throws {
        let initialClubs = [
            ("Coding Society", "Technology", "laptopcomputer"),
            ("Campus Creatives", "Arts", "paintpalette.fill"),
            ("Green Circle", "Environment", "leaf.fill"),
            ("Student Volunteers", "Community Service", "hands.sparkles.fill")
        ]

        for item in initialClubs {
            let club = Club(context: context)
            club.name = item.0
            club.category = item.1
            club.iconName = item.2
        }

        // These records provide useful offline content until the first remote sync succeeds.
        try context.save()
    }

    private func insertClub(name: String, category: String) {
        guard !name.isEmpty, !category.isEmpty else {
            showError(message: "Please enter both a club name and category.")
            return
        }
        guard let context else {
            showError(message: "The club database is unavailable.")
            return
        }

        let club = Club(context: context)
        club.name = name
        club.category = category
        club.iconName = "person.3.fill"

        do {
            try context.save()
            loadClubs()
        } catch {
            context.rollback()
            showError(message: "The club could not be saved. Please try again.")
            print("Club save failed: \(error.localizedDescription)")
        }
    }

    private func showError(message: String) {
        guard presentedViewController == nil else { return }

        let alert = UIAlertController(title: "Campus Club Connect", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

extension ClubListViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        clubs.count
    }

    func tableView(
        _ tableView: UITableView,
        cellForRowAt indexPath: IndexPath
    ) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: "ClubCell",
            for: indexPath
        ) as? ClubCell else {
            assertionFailure("The ClubCell storyboard configuration is invalid.")
            return UITableViewCell(style: .subtitle, reuseIdentifier: nil)
        }

        cell.configure(with: clubs[indexPath.row])
        return cell
    }
}

extension ClubListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        selectedClub = clubs[indexPath.row]
        performSegue(withIdentifier: "ShowClubDetailSegue", sender: self)
    }
}
