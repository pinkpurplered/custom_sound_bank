import SwiftUI

enum AppTab: Hashable {
    case live
    case samples
}

struct ContentView: View {
    @EnvironmentObject private var appModel: AppModel
    @EnvironmentObject private var store: StoreKitManager
    @State private var selectedTab = AppTab.live

    var body: some View {
        Group {
            if store.hasFullAccess {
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
            } else {
                AccessPaywallView()
            }
        }
        .tint(AppTheme.accent)
        .onAppear(perform: applyUITestLaunchState)
        .alert("Could Not Load Sound", isPresented: Binding(
            get: { appModel.instrumentRouter.lastError != nil },
            set: { if !$0 { appModel.instrumentRouter.clearLastError() } }
        )) {
            Button("OK", role: .cancel) { appModel.instrumentRouter.clearLastError() }
        } message: {
            Text(appModel.instrumentRouter.lastError ?? "")
        }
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
