import SwiftUI

enum AppTab: Hashable {
    case live
    case samples
}

struct ContentView: View {
    @State private var selectedTab = AppTab.live

    var body: some View {
        TabView(selection: $selectedTab) {
            PerformView()
                .tabItem {
                    Label("Live", systemImage: "lightbulb.fill")
                }
                .tag(AppTab.live)

            BrowsePadsView()
                .tabItem {
                    Label("Samples", systemImage: "square.grid.3x3")
                }
                .tag(AppTab.samples)
        }
        .tint(AppTheme.accent)
        .onAppear(perform: applyUITestLaunchState)
    }

    private func applyUITestLaunchState() {
        guard let tab = ProcessInfo.processInfo.environment["UITEST_INITIAL_TAB"] else { return }
        switch tab {
        case "samples":
            selectedTab = .samples
        default:
            selectedTab = .live
        }
    }
}
