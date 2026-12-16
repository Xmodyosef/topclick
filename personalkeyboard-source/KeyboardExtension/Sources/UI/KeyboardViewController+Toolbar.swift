import UIKit

// MARK: - KeyboardViewController + Toolbar
extension KeyboardViewController {
    func makeToolbar() -> UIView {
        let s = UIStackView()
        s.axis = .horizontal
        s.spacing = 6
        s.distribution = .fill
        s.semanticContentAttribute = .forceLeftToRight
        s.backgroundColor = .clear

        let clip = iconKey("doc.on.clipboard", #selector(copyPasteTapped))
        let holdGesture = UILongPressGestureRecognizer(target: self, action: #selector(copyPasteHold(_:)))
        holdGesture.minimumPressDuration = 0.38
        holdGesture.cancelsTouchesInView = true
        clip.addGestureRecognizer(holdGesture)
        clip.widthAnchor.constraint(equalToConstant: 42).isActive = true
        s.addArrangedSubview(clip)

        // Suggestions removed: the middle shows the applied theme name so
        // the row is never an empty strip and theme delivery is visible.
        suggestionButtons = []
        let spacer = UILabel()
        let themeId = NaqraPalette.normalizeThemeId(ThemeIO.string("naqra.themeId") ?? "auto")
        spacer.text = NaqraPalette.titles[themeId] ?? themeId
        spacer.font = .systemFont(ofSize: 12, weight: .semibold)
        spacer.textColor = palette.text.withAlphaComponent(0.75)
        spacer.textAlignment = .center
        spacer.backgroundColor = .clear
        spacer.isUserInteractionEnabled = false
        spacer.accessibilityLabel = "الثيم المطبّق \(spacer.text ?? "")"
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        spacer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        s.addArrangedSubview(spacer)

        // Translate: keep only when iOS 18+ (otherwise the button only shows "needs iOS 18").
        if #available(iOS 18.0, *) {
            let tr = iconKey("translate", #selector(translateTapped))
            tr.widthAnchor.constraint(equalToConstant: 42).isActive = true
            tr.accessibilityLabel = "ترجمة"
            s.addArrangedSubview(tr)
        }
        let mem = iconKey("speedometer", #selector(memoryReportTapped))
        mem.accessibilityLabel = "تقرير الذاكرة"
        mem.widthAnchor.constraint(equalToConstant: 42).isActive = true
        let memHold = UILongPressGestureRecognizer(target: self, action: #selector(memoryReportHold(_:)))
        memHold.minimumPressDuration = 0.38
        memHold.cancelsTouchesInView = true
        mem.addGestureRecognizer(memHold)
        s.addArrangedSubview(mem)

        let hide = iconKey("keyboard.chevron.compact.down", #selector(dismissKeyboardAction))
        hide.widthAnchor.constraint(equalToConstant: 42).isActive = true
        s.addArrangedSubview(hide)
        lockHeight(s, 34)
        return s
    }

}
