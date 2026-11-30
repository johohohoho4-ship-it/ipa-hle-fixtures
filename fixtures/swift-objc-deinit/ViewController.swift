import UIKit

final class ViewController: UIViewController {
    private let titleLabel = UILabel()
    private let statusLabel = UILabel()
    private var didRun = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white

        titleLabel.text = "Swift/ObjC deinit"
        titleLabel.accessibilityIdentifier = "e5.title"
        titleLabel.font = .boldSystemFont(ofSize: 24)
        titleLabel.frame = CGRect(x: 20, y: 80, width: 350, height: 36)
        view.addSubview(titleLabel)

        statusLabel.text = "E5_PENDING"
        statusLabel.accessibilityIdentifier = "e5.status"
        statusLabel.frame = CGRect(x: 20, y: 130, width: 350, height: 36)
        view.addSubview(statusLabel)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !didRun else { return }
        didRun = true
        runE5()
        statusLabel.text = "E5_DONE"
        statusLabel.accessibilityLabel = "E5_DONE"
    }
}
