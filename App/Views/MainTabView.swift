import SwiftUI

struct MainTabView: View {
    enum Tab: Hashable {
        case home
        case phrases
        case training
        case progress
        case settings
    }

    @State private var selectedTab: Tab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(selectedTab: $selectedTab)
                .tabItem {
                    Label("Início", systemImage: "house.fill")
                }
                .tag(Tab.home)

            PhrasesView()
                .tabItem {
                    Label("Frases", systemImage: "text.book.closed.fill")
                }
                .tag(Tab.phrases)

            TrainingView()
                .tabItem {
                    Label("Treino", systemImage: "flame.fill")
                }
                .tag(Tab.training)

            ProgressDashboardView()
                .tabItem {
                    Label("Progresso", systemImage: "chart.pie.fill")
                }
                .tag(Tab.progress)

            SettingsView()
                .tabItem {
                    Label("Ajustes", systemImage: "gearshape.fill")
                }
                .tag(Tab.settings)
        }
    }
}
