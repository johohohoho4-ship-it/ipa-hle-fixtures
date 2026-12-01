import UIKit

final class ViewController: UIViewController {
    private let titleLabel = UILabel()
    private let statusLabel = UILabel()
    private var didRun = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        titleLabel.text = "Swift ARC"
        titleLabel.accessibilityIdentifier = "e2.title"
        titleLabel.font = .boldSystemFont(ofSize: 24)
        titleLabel.frame = CGRect(x: 20, y: 80, width: 350, height: 36)
        view.addSubview(titleLabel)

        statusLabel.text = "E2_PENDING"
        statusLabel.accessibilityIdentifier = "e2.status"
        statusLabel.frame = CGRect(x: 20, y: 130, width: 350, height: 36)
        view.addSubview(statusLabel)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didRun else { return }
        didRun = true
        runARC()
        statusLabel.text = "E2_DONE"
        statusLabel.accessibilityLabel = "E2_DONE"
    }
}
