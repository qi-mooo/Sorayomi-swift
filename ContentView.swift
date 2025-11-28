import SwiftUI

class TabBarManager: ObservableObject {
    @Published var isHidden = false
}

struct ContentView: View {
    @State private var selection = 0
    @StateObject private var tabBarManager = TabBarManager()
    
    var body: some View {
        TabView(selection: $selection) {
            LibraryView()
                .tabItem {
                    Label("Library", systemImage: "book.fill")
                }
                .tag(0)
                .toolbar(tabBarManager.isHidden ? .hidden : .visible, for: .tabBar)
            
            BrowseView()
                .tabItem {
                    Label("Browse", systemImage: "safari.fill")
                }
                .tag(1)
                .toolbar(tabBarManager.isHidden ? .hidden : .visible, for: .tabBar)
            
            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gear")
                }
                .tag(2)
                .toolbar(tabBarManager.isHidden ? .hidden : .visible, for: .tabBar)
        }
        .environmentObject(tabBarManager)
        .onAppear {
            // Customizing TabBar to match Liquid Glass aesthetic if possible
            let appearance = UITabBarAppearance()
            appearance.backgroundEffect = UIBlurEffect(style: .systemUltraThinMaterial)
            appearance.backgroundColor = UIColor.clear
            UITabBar.appearance().standardAppearance = appearance
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}
