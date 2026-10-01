import UIKit
import WebKit

// Keep pageZoom at 1 and lock browser scaling at WebKit's normal fitted
// document scale, including providers with a desktop-width viewport.
final class PinterestWebView: WKWebView {
    override init(frame: CGRect, configuration: WKWebViewConfiguration) {
        configuration.ignoresViewportScaleLimits = false
        super.init(frame: frame, configuration: configuration)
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
    func lockZoom() {
        scrollView.pinchGestureRecognizer?.isEnabled = false
        if super.pageZoom != 1 { super.pageZoom = 1 }
        let fitted = scrollView.minimumZoomScale
        guard fitted.isFinite, fitted > 0 else { return }
        if scrollView.maximumZoomScale != fitted { scrollView.maximumZoomScale = fitted }
        if scrollView.zoomScale != fitted { scrollView.setZoomScale(fitted, animated: false) }
    }
}
