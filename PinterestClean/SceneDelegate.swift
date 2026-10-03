import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        if let palette = PinterestThemeStore.load() {
            let page = palette.page
            window.backgroundColor = UIColor(red: page.red, green: page.green, blue: page.blue, alpha: 1)
            window.overrideUserInterfaceStyle = page.usesLightContent ? .dark : .light
        }
        window.rootViewController = PinterestController()
        self.window = window
        window.makeKeyAndVisible()
    }
    func sceneWillResignActive(_ scene: UIScene) {
        (window?.rootViewController as? PinterestController)?.persistCurrentTheme()
    }
}
