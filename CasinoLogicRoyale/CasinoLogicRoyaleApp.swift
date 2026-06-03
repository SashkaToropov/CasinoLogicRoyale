import SwiftUI

@main
struct CasinoLogicRoyaleApp: App {
    @StateObject private var profile = ProfileManager()
    @StateObject private var stats = StatsManager()
    @StateObject private var mistakes = MistakesManager()
    @StateObject private var scenarios = PokerScenarioManager()
    @StateObject private var settings = SettingsManager()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(profile)
                .environmentObject(stats)
                .environmentObject(mistakes)
                .environmentObject(scenarios)
                .environmentObject(settings)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @State private var showSplash = true

    var body: some View {
        ContentView()
            .fullScreenCover(isPresented: $showSplash) {
                SplashView(onFinish: { showSplash = false })
            }
    }
}
