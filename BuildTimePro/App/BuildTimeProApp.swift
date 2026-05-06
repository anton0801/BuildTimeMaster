import SwiftUI

@main
struct BuildTimeProApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var projectStore = ProjectStore()
    @StateObject private var authViewModel = AuthViewModel()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(appState)
                .environmentObject(projectStore)
                .environmentObject(authViewModel)
                .preferredColorScheme(appState.colorScheme)
        }
    }
}
