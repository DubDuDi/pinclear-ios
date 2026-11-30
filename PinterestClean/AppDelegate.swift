import UIKit

@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        // Pinterest im WebView auf Russisch: Accept-Language des WebViews folgt den App-Sprachen.
        UserDefaults.standard.set(["ru-RU", "ru"], forKey: "AppleLanguages")
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        UISceneConfiguration(name: "Pinterest", sessionRole: connectingSceneSession.role)
    }
}
