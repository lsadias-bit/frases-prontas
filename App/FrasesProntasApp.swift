import SwiftUI

@main
struct FrasesProntasApp: App {
    @StateObject private var store = SharedStore.shared
    @StateObject private var speech = SpeechService.shared
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            MainTabView()
                .environmentObject(store)
                .environmentObject(speech)
                .tint(AppTheme.accent)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                store.reloadAll()
            }
        }
    }
}
