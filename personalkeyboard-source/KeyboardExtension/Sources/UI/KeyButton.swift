import UIKit
import AudioToolbox

/// A key with a slightly taller hit area, so a light tap still lands.
final class KeyButton: UIButton {
    /// SF Symbol this key must always show; kept chrome (toolbar/bottom) is
    /// reused across page swaps, so the icon is re-asserted on every rebuild
    /// instead of trusting the one-time setImage at creation.
    var naqraSymbol: String?
    var naqraChrome: KeyboardViewController.KeyChrome?
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        bounds.insetBy(dx: -2, dy: -8).contains(point)
    }

    /// Instant press feedback on touch-down (Apple fluid-interface rule):
    /// a short interruptible spring from the current presentation value,
    /// never locking input. Transform/alpha only — no layout, no blur.
    override var isHighlighted: Bool {
        didSet {
            guard oldValue != isHighlighted else { return }
            let reduceMotion = UIAccessibility.isReduceMotionEnabled
            UIView.animate(
                withDuration: reduceMotion ? 0.08 : 0.28,
                delay: 0,
                usingSpringWithDamping: 1.0, // tap carries no momentum: no bounce (Apple §4)
                initialSpringVelocity: 0,
                options: [.beginFromCurrentState, .allowUserInteraction]
            ) {
                self.transform = self.isHighlighted && !reduceMotion
                    ? CGAffineTransform(scaleX: 0.96, y: 0.96) : .identity
                self.alpha = self.isHighlighted ? 0.82 : 1
            }
        }
    }
}

enum RowLeading { case shift, symbols, letters, symbolPage, none }
