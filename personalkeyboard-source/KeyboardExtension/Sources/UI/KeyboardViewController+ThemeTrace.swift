import UIKit

extension KeyboardViewController {
    /// Non-interactive strip sitting in the existing top inset. Does not join `rootStack`.
    func installThemeTraceStrip() {
        guard ThemeTrace.isEnabled else { return }
        if themeTraceLabel != nil { return }
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.isUserInteractionEnabled = false
        label.numberOfLines = 1
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.45
        label.font = .monospacedSystemFont(ofSize: 8, weight: .medium)
        label.textAlignment = .center
        label.backgroundColor = UIColor.black.withAlphaComponent(0.55)
        label.textColor = .white
        label.text = "build=…"
        view.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            label.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            label.topAnchor.constraint(equalTo: view.topAnchor),
            label.heightAnchor.constraint(equalToConstant: 12)
        ])
        themeTraceLabel = label
    }

}
