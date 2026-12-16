import SwiftUI

@main
struct CustomSoundBankApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var appModel = AppModel()
    @StateObject private var storeKitManager = StoreKitManager()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appModel)
                .environmentObject(storeKitManager)
                .onAppear {
                    appModel.bindStoreKit(storeKitManager)
                }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                appModel.recoverAudio()
                Task { await storeKitManager.refreshEntitlements() }
            }
        }
    }
}
