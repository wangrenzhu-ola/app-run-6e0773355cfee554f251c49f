import SwiftUI

@main
struct SchoolRelayApp: App {
    @StateObject private var store = AppStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .onOpenURL { url in
                    guard url.scheme == "schoolrelay" else { return }
                    store.consumeSharedInbox()
                }
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var store: AppStore
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        TabView {
            NavigationView {
                ActionListView()
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem {
                Label("接力清单", systemImage: "checkmark.circle")
            }

            NavigationView {
                ImportNoticeView()
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem {
                Label("导入校讯", systemImage: "doc.text.viewfinder")
            }

            NavigationView {
                SettingsView()
            }
            .navigationViewStyle(StackNavigationViewStyle())
            .tabItem {
                Label("设置", systemImage: "slider.horizontal.3")
            }
        }
        .accentColor(RelayTheme.accent)
        .onChange(of: scenePhase) { phase in
            if phase == .active {
                store.consumeSharedInbox()
            }
        }
    }
}
