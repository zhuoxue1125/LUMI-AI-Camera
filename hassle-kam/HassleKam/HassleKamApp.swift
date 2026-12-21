import SwiftUI
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        // 设置「自动横屏」关闭时界面锁定竖屏
        let auto = UserDefaults.standard.object(forKey: "xcam.autoLandscape") as? Bool ?? true
        return auto ? [.portrait, .landscapeLeft, .landscapeRight] : [.portrait]
    }
}

@main
struct HassleKamApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    var body: some Scene {
        WindowGroup {
            ContentView()
                .preferredColorScheme(.dark)
                .statusBar(hidden: true)
        }
    }
}
