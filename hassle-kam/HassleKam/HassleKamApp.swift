import SwiftUI
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        // 界面恒竖屏（同系统相机）：横屏由手动旋转整套取景 UI 实现，
        // 系统转界面与手动旋转叠加是横屏取景错位/不同步的根因。
        return [.portrait]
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
