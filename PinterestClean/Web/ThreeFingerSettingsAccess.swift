import UIKit

@MainActor final class ThreeFingerSettingsAccess: NSObject, UIGestureRecognizerDelegate {
    let recognizer: UITapGestureRecognizer
    private let action: (CGPoint) -> Void
    private weak var view: UIView?
    init(in view: UIView, action: @escaping (CGPoint) -> Void) {
        self.view = view
        self.action = action
        recognizer = UITapGestureRecognizer()
        super.init()
        recognizer.numberOfTouchesRequired = 3
        recognizer.numberOfTapsRequired = 1
        recognizer.cancelsTouchesInView = true
        recognizer.delegate = self
        recognizer.addTarget(self, action: #selector(tapped))
        view.addGestureRecognizer(recognizer)
    }
    @objc private func tapped() {
        guard recognizer.state == .ended, let view else { return }
        action(recognizer.location(in: view))
    }
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool { true }
}
