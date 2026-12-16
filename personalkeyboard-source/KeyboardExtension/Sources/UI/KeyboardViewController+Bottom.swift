import UIKit

// MARK: - KeyboardViewController + Bottom bar
extension KeyboardViewController {
    /// Fixed width ladder for a balanced iOS-like bottom row (height 44).
    private enum BottomWidth {
        static let side: CGFloat = 40
        static let globe: CGFloat = 36
        static let emoji: CGFloat = 34
        static let delete: CGFloat = 42
        static let enter: CGFloat = 42
        static let period: CGFloat = 32
        static let spaceMin: CGFloat = 48
        static let spaceMinCrowded: CGFloat = 40
    }

    /// Title that must not bidi-reorder (e.g. ؟+#).
    func ltrAttributedTitle(_ text: String, font: UIFont, color: UIColor) -> NSAttributedString {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        style.baseWritingDirection = .leftToRight
        return NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: color,
            .paragraphStyle: style
        ])
    }

    func makeBottom(emojiOn: Bool = false) -> UIView {
        let showsNextKeyboard = needsInputModeSwitchKey
        let row = UIStackView()
        row.axis = .horizontal
        // Slightly airier so ؟+# / EN / globe are harder to mis-tap.
        row.spacing = 6
        row.distribution = .fill
        row.alignment = .fill
        row.semanticContentAttribute = .forceLeftToRight

        var leading: [UIButton] = []
        // One mode key for the life of the bar. Emoji and symbols retitle it to ABC.
        let returning = page == .symbols || page == .emoji
        let symbolsTitle = returning ? "ABC" : (language == .arabic ? "؟+#" : "#+=")
        let symbols = control(symbolsTitle, #selector(symbolsOrLettersTapped), font: 13, chrome: .symbols)
        symbols.semanticContentAttribute = .forceLeftToRight
        symbols.titleLabel?.semanticContentAttribute = .forceLeftToRight
        symbols.titleLabel?.textAlignment = .center
        if returning {
            symbols.accessibilityLabel = "العودة إلى لوحة الحروف"
        } else {
            let font = KeyboardTypography.font(for: symbolsTitle, size: 13, weight: .semibold)
            symbols.setAttributedTitle(ltrAttributedTitle(symbolsTitle, font: font, color: symbols.titleColor(for: .normal) ?? .white), for: .normal)
            symbols.accessibilityLabel = "لوحة الرموز والأرقام"
        }
        symbolsModeButton = symbols
        leading.append(symbols)
        let langTitle = language == .arabic ? "EN" : "ع"
        let lang = control(langTitle, #selector(languageTapped), font: language == .arabic ? 14 : 16, chrome: .language)
        lang.accessibilityLabel = "تغيير اللغة"
        languageKeyButton = lang
        leading.append(lang)
        if showsNextKeyboard {
            let next = KeyButton(type: .system)
            next.naqraSymbol = "globe"
            next.naqraChrome = .language
            paint(next, chrome: .language)
            next.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            next.accessibilityLabel = "تبديل لوحة المفاتيح"
            next.accessibilityHint = "التبديل إلى لوحة مفاتيح أخرى في النظام"
            leading.append(next)
        }
        for (idx, button) in leading.enumerated() {
            let isGlobe = showsNextKeyboard && idx == leading.count - 1 && button.image(for: .normal) != nil
            let isLang = !isGlobe && idx == (leading.count - (showsNextKeyboard ? 2 : 1))
            let w: CGFloat
            if isGlobe { w = BottomWidth.globe }
            else if isLang { w = 44 } // slightly wider EN/ع — fewer mis-taps next to ؟+#
            else { w = BottomWidth.side }
            button.widthAnchor.constraint(equalToConstant: w).isActive = true
        }

        let emoji = UIButton(type: .system)
        emoji.setTitle("😊", for: .normal)
        emoji.titleLabel?.font = .systemFont(ofSize: 21)
        paint(emoji, chrome: .emoji)
        emoji.addTarget(self, action: #selector(emojiTapped), for: .touchUpInside)
        emoji.widthAnchor.constraint(equalToConstant: BottomWidth.emoji).isActive = true
        emoji.setContentCompressionResistancePriority(.required, for: .horizontal)
        emoji.setContentHuggingPriority(.required, for: .horizontal)
        emoji.accessibilityLabel = "لوحة الرموز التعبيرية"

        let space = control("مسافة", #selector(spaceTouchUp), font: 13)
        space.addTarget(self, action: #selector(spaceTouchDown(_:event:)), for: .touchDown)
        space.addTarget(self, action: #selector(spaceDrag(_:event:)), for: .touchDragInside)
        space.addTarget(self, action: #selector(spaceDrag(_:event:)), for: .touchDragOutside)
        space.setContentHuggingPriority(.defaultLow, for: .horizontal)
        space.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        // Min width is a preference only. Priority 999 fought the side keys and crushed the emoji key.
        let minSpace = showsNextKeyboard ? BottomWidth.spaceMinCrowded : BottomWidth.spaceMin
        let minimumSpaceConstraint = space.widthAnchor.constraint(greaterThanOrEqualToConstant: minSpace)
        minimumSpaceConstraint.priority = UILayoutPriority(750)
        minimumSpaceConstraint.isActive = true
        space.accessibilityLabel = "مسافة"

        let enter = iconKey("return", #selector(enterTapped))
        enter.widthAnchor.constraint(equalToConstant: BottomWidth.enter).isActive = true
        enter.accessibilityLabel = "إدخال سطر جديد"

        leading.forEach { row.addArrangedSubview($0) }
        row.addArrangedSubview(emoji)
        row.addArrangedSubview(space)
        // Delete lives on the last key row for letters and symbols — never here.
        // Emoji only reveals the bottom delete; the period stays allocated and hidden.
        // Same optical sizing as symbol keys: an 18pt period sat lost at
        // the bottom of its accent key.
        let period = control(".", #selector(periodTapped),
                             font: KeyboardGlyphMetrics.pointSize(for: "."), chrome: .period)
        period.setAttributedTitle(NSAttributedString(string: ".", attributes: [
            .font: KeyboardTypography.font(for: ".", size: KeyboardGlyphMetrics.pointSize(for: "."), weight: .semibold),
            .baselineOffset: KeyboardGlyphMetrics.baselineOffset(for: ".")
        ]), for: .normal)
        paint(period, chrome: .period)
        period.widthAnchor.constraint(equalToConstant: BottomWidth.period).isActive = true
        period.isHidden = emojiOn
        period.accessibilityElementsHidden = emojiOn
        bottomPeriodButton = period
        let delete = makeDeleteKey(width: BottomWidth.delete)
        delete.isHidden = !emojiOn
        delete.accessibilityElementsHidden = !emojiOn
        bottomDeleteButton = delete
        row.addArrangedSubview(period)
        row.addArrangedSubview(delete)
        row.addArrangedSubview(enter)
        lockHeight(row, 44)
        return row
    }
}
