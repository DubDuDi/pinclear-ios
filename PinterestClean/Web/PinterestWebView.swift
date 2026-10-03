import UIKit
import WebKit

// Keep pageZoom at 1 and lock browser scaling at WebKit's normal fitted
// document scale, including providers with a desktop-width viewport.
final class PinterestWebView: WKWebView {
    private var zoomTapObservations: [ObjectIdentifier: NSKeyValueObservation] = [:]
    override init(frame: CGRect, configuration: WKWebViewConfiguration) {
        configuration.ignoresViewportScaleLimits = false
        super.init(frame: frame, configuration: configuration)
        // Keep normal scrolling, but stop rubber-banding at content edges.
        scrollView.bounces = false
        lockZoom()
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is unavailable") }
    override var pageZoom: CGFloat {
        get { super.pageZoom }
        set { super.pageZoom = 1 }
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        lockZoom()
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil { lockZoom() }
    }
    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let target = super.hitTest(point, with: event)
        if event == nil || event?.type == .touches { lockZoom() }
        return target
    }
    private func isZoomTap(_ tap: UITapGestureRecognizer) -> Bool {
        tap.numberOfTapsRequired == 2 && tap.numberOfTouchesRequired <= 2 && !(tap.name?.hasPrefix("UITextInteraction") ?? false)
    }
    private func disableNativeZoomTaps(in view: UIView, seen: inout Set<ObjectIdentifier>) {
        for recognizer in view.gestureRecognizers ?? [] {
            guard let tap = recognizer as? UITapGestureRecognizer,
                  isZoomTap(tap) else { continue }
            let identifier = ObjectIdentifier(tap)
            seen.insert(identifier)
            if zoomTapObservations[identifier] == nil {
                zoomTapObservations[identifier] = tap.observe(\.isEnabled, options: [.new]) { [weak self, weak tap] _, _ in
                    if Thread.isMainThread {
                        MainActor.assumeIsolated {
                            guard let self, let tap, self.isZoomTap(tap), tap.isEnabled else { return }
                            tap.isEnabled = false
                        }
                    } else {
                        Task { @MainActor [weak self, weak tap] in
                            guard let self, let tap, self.isZoomTap(tap), tap.isEnabled else { return }
                            tap.isEnabled = false
                        }
                    }
                }
            }
            // Both blocking and synthetic WebKit double taps can magnify.
            // Keep UIKit's named text-interaction taps, ordinary single taps,
            // long presses and scrolling available.
            if tap.isEnabled { tap.isEnabled = false }
        }
        for child in view.subviews { disableNativeZoomTaps(in: child, seen: &seen) }
    }
    func lockZoom() {
        var seen = Set<ObjectIdentifier>()
        disableNativeZoomTaps(in: self, seen: &seen)
        for identifier in Array(zoomTapObservations.keys) where !seen.contains(identifier) {
            zoomTapObservations.removeValue(forKey: identifier)?.invalidate()
        }
        if let pinch = scrollView.pinchGestureRecognizer, pinch.isEnabled { pinch.isEnabled = false }
        if super.pageZoom != 1 { super.pageZoom = 1 }
        let fitted = scrollView.minimumZoomScale
        guard fitted.isFinite, fitted > 0 else { return }
        if scrollView.maximumZoomScale != fitted { scrollView.maximumZoomScale = fitted }
        if scrollView.zoomScale != fitted { scrollView.setZoomScale(fitted, animated: false) }
    }
}
