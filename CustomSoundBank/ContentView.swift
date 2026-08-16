import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            PerformView()
                .tabItem {
                    Label("Live", systemImage: "lightbulb.fill")
                }

            BrowsePadsView()
                .tabItem {
                    Label("Samples", systemImage: "square.grid.3x3")
                }
        }
        .tint(AppTheme.accent)
    }
}
