import SwiftUI

enum AppTab: Hashable {
    case lobby, arena, statistics, settings
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .lobby
    @State private var lobbyPath = NavigationPath()
    @State private var arenaPath = NavigationPath()
    @State private var statsPath = NavigationPath()
    @State private var settingsPath = NavigationPath()

    var body: some View {
        ZStack(alignment: .bottom) {
            Theme.bg.ignoresSafeArea()

            tabContent

            if showTabBar {
                CasinoTabBar(selected: $selectedTab)
                    .transition(.move(edge: .bottom))
            }
        }
    }

    private var showTabBar: Bool {
        switch selectedTab {
        case .lobby: return lobbyPath.isEmpty
        case .arena: return arenaPath.isEmpty
        case .statistics: return statsPath.isEmpty
        case .settings: return settingsPath.isEmpty
        }
    }

    @ViewBuilder private var tabContent: some View {
        switch selectedTab {
        case .lobby:
            NavigationStack(path: $lobbyPath) {
                MainLobbyView(path: $lobbyPath, selectTab: { selectedTab = $0 })
                    .navigationDestination(for: Route.self, destination: destination)
            }
        case .arena:
            NavigationStack(path: $arenaPath) {
                RankedArenaView()
                    .navigationDestination(for: Route.self, destination: destination)
            }
        case .statistics:
            NavigationStack(path: $statsPath) {
                StatisticsVaultView(selectTab: { selectedTab = $0 })
                    .navigationDestination(for: Route.self, destination: destination)
            }
        case .settings:
            NavigationStack(path: $settingsPath) {
                SettingsView()
                    .navigationDestination(for: Route.self, destination: destination)
            }
        }
    }

    @ViewBuilder private func destination(_ route: Route) -> some View {
        switch route {
        case .oddsTrainer: OddsTrainerView()
        case .pokerLab: PokerLabView()
        case .blackjack: BlackjackView()
        case .roulette: RouletteView()
        case .replayCenter: ReplayCenterView()
        case .statisticsVault: StatisticsVaultView(selectTab: { selectedTab = $0 })
        }
    }
}

struct CasinoTabBar: View {
    @Binding var selected: AppTab

    var body: some View {
        HStack(spacing: 8) {
            item(.lobby, "person", "Lobby")
            item(.arena, "trophy", "Arena")
            item(.statistics, "chart.bar", "Statistics")
            item(.settings, "gearshape", "Settings")
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(Theme.navBar)
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.stroke, lineWidth: 1))
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.5), radius: 25, y: 12)
        .padding(.horizontal, 24)
        .padding(.bottom, 8)
    }

    private func item(_ tab: AppTab, _ icon: String, _ label: String) -> some View {
        let active = selected == tab
        return Button {
            SoundsManager.shared.playSoundWithHaptic(.navigation)
            selected = tab
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .semibold))
                Text(label.uppercased())
                    .font(.clr(10, .bold))
                    .tracking(0.5)
                    .fixedSize(horizontal: true, vertical: true)
            }
            .foregroundColor(active ? Theme.blue : Theme.textDim)
            .frame(maxWidth: .infinity)
        }
    }
}
