import SwiftUI

struct StudioConstants {
    static let appCode = "6766865227"
    static let trackerKey = "ELzwhDc7P2buTJajKTcACc"
    static let suiteStudio = "group.buildtimemaster.studio"
    static let cookiePocket = "buildtimemaster_pocket"
    static let backendStage = "https://buildtimemaster.com/config.php"
    static let logTimer = "⏱️ [BuildTimeMaster]"
}

@main
struct BuildTimeProApp: App {
    
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate
    
    @StateObject private var appState = AppState()
    @StateObject private var projectStore = ProjectStore()
    @StateObject private var authViewModel = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            SplashView()
                .environmentObject(appState)
                .environmentObject(projectStore)
                .environmentObject(authViewModel)
        }
    }
}
