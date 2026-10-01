import UIKit
import WebKit

@MainActor final class PageChromeController: NSObject, WKScriptMessageHandler {
    let topArea = UIView()
    let bottomArea = UIView()
    private(set) var statusBarStyle: UIStatusBarStyle = .default
    private var palette: ChromePalette?
    var onAppearanceChange: (() -> Void)?

    init(in view: UIView) {
        super.init()
        for area in [topArea, bottomArea] {
            area.isUserInteractionEnabled = false
            area.backgroundColor = .systemBackground
            area.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(area)
        }
        NSLayoutConstraint.activate([
            topArea.topAnchor.constraint(equalTo: view.topAnchor),
            topArea.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            topArea.leadingAnchor.constraint(equalTo: view.leadingAnchor), topArea.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottomArea.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            bottomArea.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            bottomArea.leadingAnchor.constraint(equalTo: view.leadingAnchor), bottomArea.trailingAnchor.constraint(equalTo: view.trailingAnchor)
        ])
    }
    func attach(to webView: WKWebView) {
        webView.configuration.userContentController.add(self, contentWorld: .world(name: "PinterestCleanPresentation"), name: "pageChrome")
    }
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        let origin = message.frameInfo.securityOrigin
        guard message.frameInfo.isMainFrame, origin.protocol == "https",
              origin.port == 0 || origin.port == 443, NavigationPolicy.pinterestHosts.contains(origin.host.lowercased()),
              let palette = ChromePalette(message.body) else { return }
        apply(palette)
    }
    func apply(_ next: ChromePalette) {
        guard next != palette else { return }
        let initial = palette == nil
        palette = next
        statusBarStyle = next.top.usesLightContent ? .lightContent : .darkContent
        let update = {
            self.topArea.backgroundColor = UIColor(red: next.top.red, green: next.top.green, blue: next.top.blue, alpha: 1)
            self.bottomArea.backgroundColor = UIColor(red: next.bottom.red, green: next.bottom.green, blue: next.bottom.blue, alpha: 1)
        }
        if initial { UIView.performWithoutAnimation(update) }
        else { UIView.animate(withDuration: 0.12, animations: update) }
        onAppearanceChange?()
    }
}
