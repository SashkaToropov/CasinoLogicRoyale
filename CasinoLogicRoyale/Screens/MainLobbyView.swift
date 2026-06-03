import SwiftUI

struct MainLobbyView: View {
    @Binding var path: NavigationPath
    var selectTab: (AppTab) -> Void

    @EnvironmentObject var profile: ProfileManager
    @EnvironmentObject var stats: StatsManager
    @EnvironmentObject var mistakes: MistakesManager

    var body: some View {
        ZStack {
            ScreenBackground(showScatter: true)

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header
                    modeCards
                    statRow
                    Spacer(minLength: 110)
                }
                .padding(.top, 12)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Header
    private var header: some View {
        VStack(spacing: 8) {
            HStack(spacing: 12) {
                // Avatar
                ZStack {
                    Circle().fill(Theme.chip)
                    Circle().stroke(Theme.blue, lineWidth: 1)
                    Image("icon_avatar")
                        .resizable().scaledToFit()
                        .frame(width: 44, height: 48)
                }
                .frame(width: 70, height: 70)

                // Player info
                VStack(alignment: .leading, spacing: 2) {
                    Text(profile.nickname)
                        .font(.clr(18, .bold))
                        .foregroundColor(Theme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: "trophy")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(Theme.blueLight)
                            Text(profile.currentRank.name)
                                .font(.clr(14, .regular))
                                .foregroundColor(Theme.blueLight)
                        }
                        Text("\(profile.totalXP) total XP")
                            .font(.clr(14, .regular))
                            .foregroundColor(Theme.blueLight)
                    }
                }

                Spacer()

                Button {
                    SoundsManager.shared.playSoundWithHaptic(.navigation)
                    selectTab(.settings)
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 22, weight: .regular))
                        .foregroundColor(Theme.textPrimary)
                        .frame(width: 44, height: 44)
                        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.chip))
                }
            }

            // XP progress to next rank
            VStack(alignment: .leading, spacing: 4) {
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.chip).frame(height: 6)
                    GeometryReader { geo in
                        Capsule()
                            .fill(LinearGradient(colors: [Theme.blueBright, Theme.blueLight],
                                                 startPoint: .leading, endPoint: .trailing))
                            .frame(width: geo.size.width * CGFloat(profile.rankProgress), height: 6)
                    }
                    .frame(height: 6)
                }
                if let next = profile.nextRank {
                    Text("\(profile.totalXP)/\(next.threshold) XP → \(next.name)")
                        .font(.clr(11, .medium))
                        .foregroundColor(Theme.textDim)
                } else {
                    Text("Max rank reached")
                        .font(.clr(11, .medium))
                        .foregroundColor(Theme.textDim)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.top, 60)
    }

    // MARK: Mode cards
    private var modeCards: some View {
        VStack(spacing: 12) {
            modeCard(icon: "icon_odds", fallback: "brain.head.profile",
                     title: "Odds Trainer", subtitle: "Train raw probability intuition") {
                navigate(.oddsTrainer)
            }
            modeCard(icon: "icon_poker", fallback: "suit.spade.fill",
                     title: "Poker Lab", subtitle: "Analyze hands & outs") {
                navigate(.pokerLab)
            }
            modeCard(icon: "icon_blackjack", fallback: "rectangle.on.rectangle.fill",
                     title: "Blackjack Table", subtitle: "Practice strategic decisions") {
                navigate(.blackjack)
            }
            modeCard(icon: "icon_roulette", fallback: "circle.circle.fill",
                     title: "Roulette Analyzer", subtitle: "Understand betting risk") {
                navigate(.roulette)
            }
            modeCard(icon: "icon_arena", fallback: "trophy.fill",
                     title: "Ranked Arena", subtitle: "Compete against other players") {
                SoundsManager.shared.playSoundWithHaptic(.navigation)
                selectTab(.arena)
            }
            modeCard(icon: "icon_replay", fallback: "arrow.uturn.backward.circle.fill",
                     title: "Replay & Mistakes",
                     subtitle: "Review \(mistakes.totalMistakes) recorded errors") {
                navigate(.replayCenter)
            }
        }
        .padding(.horizontal, 24)
    }

    private func modeCard(icon: String, fallback: String, title: String, subtitle: String,
                          action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(icon)
                    .resizable().scaledToFit()
                    .frame(width: 71, height: 64)
                    .background(
                        Image(systemName: fallback)
                            .font(.system(size: 30))
                            .foregroundColor(Theme.blueLight)
                    )

                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.clr(20, .bold))
                        .foregroundColor(Theme.textBright)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(subtitle)
                        .font(.clr(14, .regular))
                        .foregroundColor(Theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 20)
            .padding(.horizontal, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.stroke, lineWidth: 1))
        }
    }

    // MARK: Stat row
    private var statRow: some View {
        HStack(spacing: 12) {
            statCard(value: String(format: "%.1f%%", stats.accuracyPercent),
                     label: "Accuracy", color: Theme.blueLight)
            statCard(value: "\(stats.bestStreak)", label: "Streak", color: Theme.goldBright)
            statCard(value: "\(stats.totalAnswers)", label: "Problems", color: Theme.textPrimary)
        }
        .padding(.horizontal, 24)
    }

    private func statCard(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.clr(24, .black))
                .foregroundColor(color)
                .fixedSize(horizontal: false, vertical: true)
            Text(label.uppercased())
                .font(.clr(12, .regular))
                .tracking(1)
                .foregroundColor(Theme.textDim)
        }
        .frame(maxWidth: .infinity)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.statCard))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.strokeLight, lineWidth: 1))
    }

    private func navigate(_ route: Route) {
        SoundsManager.shared.playSoundWithHaptic(.navigation)
        path.append(route)
    }
}
