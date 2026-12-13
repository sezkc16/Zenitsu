import UIKit
import Foundation

private let serverBase = "https://z.deepace115.workers.dev"

struct KeyItem: Decodable {
    let key: String
    let status: String
    let expires_at: Double?
    let created_at: Double?
    let device_id: String?
}

struct KeyListResponse: Decodable {
    let keys: [KeyItem]
}

struct CreateKeyResponse: Decodable {
    let key: String
    let expires_at: Double?
    let duration_days: Int?
}

final class AdminVC: UIViewController, UITableViewDataSource, UITableViewDelegate {
    private let secretField = UITextField()
    private let daysControl = UISegmentedControl(items: ["7d", "30d", "90d", "365d"])
    private let generateBtn = UIButton(type: .system)
    private let refreshBtn = UIButton(type: .system)
    private let lastKeyLabel = UILabel()
    private let statusLabel = UILabel()
    private let tableView = UITableView(frame: .zero, style: .plain)
    private var keys: [KeyItem] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        title = "Zenitsu Admin"

        secretField.placeholder = "Admin secret"
        secretField.borderStyle = .roundedRect
        secretField.isSecureTextEntry = true
        secretField.autocorrectionType = .no
        secretField.autocapitalizationType = .none
        if let saved = UserDefaults.standard.string(forKey: "admin_secret") {
            secretField.text = saved
        }

        daysControl.selectedSegmentIndex = 1 // 30d default

        generateBtn.setTitle("Generate Key", for: .normal)
        generateBtn.backgroundColor = .systemIndigo
        generateBtn.setTitleColor(.white, for: .normal)
        generateBtn.layer.cornerRadius = 8
        generateBtn.addTarget(self, action: #selector(generateTapped), for: .touchUpInside)

        refreshBtn.setTitle("Refresh Keys", for: .normal)
        refreshBtn.addTarget(self, action: #selector(refreshTapped), for: .touchUpInside)

        lastKeyLabel.numberOfLines = 0
        lastKeyLabel.textColor = .darkGray
        statusLabel.numberOfLines = 0
        statusLabel.textColor = .systemRed

        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")

        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(secretField)
        stack.addArrangedSubview(daysControl)
        stack.addArrangedSubview(generateBtn)
        stack.addArrangedSubview(refreshBtn)
        stack.addArrangedSubview(lastKeyLabel)
        stack.addArrangedSubview(statusLabel)
        view.addSubview(stack)
        view.addSubview(tableView)
        tableView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            tableView.topAnchor.constraint(equalTo: stack.bottomAnchor, constant: 12),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    private var secret: String {
        let s = secretField.text ?? ""
        if !s.isEmpty { UserDefaults.standard.set(s, forKey: "admin_secret") }
        return s
    }

    private func request(path: String, method: String, body: [String: Any]?, completion: @escaping (Data?, String?) -> Void) {
        guard let url = URL(string: serverBase + path) else { completion(nil, "bad url"); return }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.setValue(secret, forHTTPHeaderField: "x-admin-secret")
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let body = body {
            req.httpBody = try? JSONSerialization.data(withJSONObject: body)
        }
        URLSession.shared.dataTask(with: req) { data, _, error in
            DispatchQueue.main.async {
                if let error = error {
                    completion(nil, error.localizedDescription)
                    return
                }
                completion(data, nil)
            }
        }
    }

    @objc private func generateTapped() {
        let daysOptions = [7, 30, 90, 365]
        let days = daysOptions[daysControl.selectedSegmentIndex]
        statusLabel.text = ""
        request(path: "/admin/keys", method: "POST", body: ["days": days]) { data, err in
            if let err = err { self.statusLabel.text = err; return }
            guard let data = data,
                  let resp = try? JSONDecoder().decode(CreateKeyResponse.self, from: data) else {
                self.statusLabel.text = "bad response"
                return
            }
            self.lastKeyLabel.text = "New key (tap to copy):\n" + resp.key
            UIPasteboard.general.string = resp.key
            self.refreshTapped()
        }
    }

    @objc private func refreshTapped() {
        statusLabel.text = ""
        request(path: "/admin/keys", method: "GET", body: nil) { data, err in
            if let err = err { self.statusLabel.text = err; return }
            guard let data = data,
                  let resp = try? JSONDecoder().decode(KeyListResponse.self, from: data) else {
                self.statusLabel.text = "bad response (check secret)"
                return
            }
            self.keys = resp.keys
            self.tableView.reloadData()
        }
    }

    private func revoke(key: String) {
        request(path: "/admin/revoke", method: "POST", body: ["key": key]) { _, err in
            if let err = err { self.statusLabel.text = err; return }
            self.refreshTapped()
        }
    }

    // MARK: - Table

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return keys.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let item = keys[indexPath.row]
        let df = DateFormatter()
        df.dateStyle = .short
        df.timeStyle = .none
        var expiry = "—"
        if let exp = item.expires_at, exp > 0 {
            expiry = df.string(from: Date(timeIntervalSince1970: exp))
        }
        let device = (item.device_id?.isEmpty ?? true) ? "no device yet" : (item.device_id ?? "")
        cell.textLabel?.numberOfLines = 0
        cell.textLabel?.text = "\(item.key)\n\(item.status.uppercased()) • expires \(expiry)\nDevice: \(device)"
        cell.detailTextLabel?.text = nil
        let btn = UIButton(type: .system)
        btn.setTitle("Revoke", for: .normal)
        btn.setTitleColor(.systemRed, for: .normal)
        btn.tag = indexPath.row
        btn.addTarget(self, action: #selector(revokeTapped(_:)), for: .touchUpInside)
        btn.sizeToFit()
        cell.accessoryView = item.status == "revoked" ? nil : btn
        return cell
    }

    @objc private func revokeTapped(_ sender: UIButton) {
        let key = keys[sender.tag].key
        revoke(key: key)
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        UIPasteboard.general.string = keys[indexPath.row].key
        statusLabel.text = "Key copied: \(keys[indexPath.row].key)"
        tableView.deselectRow(at: indexPath, animated: true)
    }
}

final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        let vc = AdminVC()
        window?.rootViewController = UINavigationController(rootViewController: vc)
        window?.makeKeyAndVisible()
        return true
    }
}

UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(AppDelegate.self))
