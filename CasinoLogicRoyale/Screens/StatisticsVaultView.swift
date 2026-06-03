import SwiftUI

// MARK: - Statistics Vault
// Tab root AND pushable destination. Aggregated performance metrics, an XP
// progression line chart, per-mode breakdown, mode filtering, and reset.
struct StatisticsVaultView: View {
    var selectTab: (AppTab) -> Void

    @EnvironmentObject var profile: ProfileManager
    @EnvironmentObject var stats: StatsManager

    @State private var filter: StatsModeFilter = .all
    @State private var showResetAlert = false

    var body: some View {
        ZStack {
            ScreenBackground()

            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header.padding(.top, 60)

                    VStack(spacing: 16) {
                        filterPills
                        summaryRow
                        xpProgressionCard
                        modeBreakdown
                    }
                    .padding(.horizontal, 24)

                    resetButton.padding(.horizontal, 24)

                    Spacer(minLength: 110)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .alert("Reset Statistics?", isPresented: $showResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                SoundsManager.shared.playNotificationHaptic(.warning)
                stats.reset()
                profile.resetXP()
                filter = .all
            }
        } message: {
            Text("This permanently clears all statistics and resets your total XP to zero. This cannot be undone.")
        }
    }

    // MARK: Header
    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Statistics Vault")
                .font(.clr(20, .bold))
                .tracking(2)
                .textCase(.uppercase)
                .foregroundColor(Theme.blueLight)
                .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                StatChip(systemIcon: "rosette", iconColor: Theme.gold,
                         text: profile.currentRank.name, textColor: Theme.blueLight)
                StatChip(systemIcon: "star.fill", iconColor: Theme.goldBright,
                         text: "\(profile.totalXP) XP", textColor: Theme.blueLight)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 24)
    }

    // MARK: Filter pills (amber active, per Figma)
    private var filterPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(StatsModeFilter.allCases) { f in
                    filterPill(f)
                }
            }
            .padding(.vertical, 2)
        }
    }

    private func filterPill(_ f: StatsModeFilter) -> some View {
        let active = filter == f
        return Button {
            SoundsManager.shared.playSoundWithHaptic(.action)
            filter = f
        } label: {
            Text(f.title)
                .font(.clr(14, .bold))
                .foregroundColor(active ? .black : Theme.textPrimary.opacity(0.6))
                .fixedSize(horizontal: true, vertical: true)
                .padding(.horizontal, 15)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(active ? Color(hex: "FFB900") : Color.white.opacity(0.1))
                )
        }
    }

    // MARK: Summary cards
    private var summaryRow: some View {
        let agg = currentAggregate
        return HStack(spacing: 12) {
            summaryCard(image: "stat_accuracy", fallback: "scope", iconColor: Theme.blueLight,
                        label: "Avg Accuracy",
                        value: String(format: "%.1f%%", agg.accuracyPercent),
                        sub: "\(agg.correctApprox) / \(agg.answersApprox)")
            summaryCard(image: "stat_streak", fallback: "flame.fill", iconColor: Theme.goldBright,
                        label: "Best Streak",
                        value: "\(agg.bestStreak)",
                        sub: "Consecutive")
            summaryCard(image: "stat_speed", fallback: "bolt.fill", iconColor: Theme.green,
                        label: "Avg Speed",
                        value: agg.averageSpeed > 0 ? String(format: "%.1fs", agg.averageSpeed) : "0s",
                        sub: "Per Answer")
        }
    }

    private func summaryCard(image: String, fallback: String, iconColor: Color, label: String,
                             value: String, sub: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 4) {
                Image(image)
                    .resizable().scaledToFit()
                    .frame(width: 28, height: 28)
                    .background(
                        Image(systemName: fallback)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(iconColor)
                    )
                Text(label.uppercased())
                    .font(.clr(10, .black))
                    .tracking(0.6)
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(value)
                .font(.clr(24, .black))
                .foregroundColor(Theme.textPrimary)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(sub.uppercased())
                .font(.clr(10, .bold))
                .tracking(0.6)
                .foregroundColor(Theme.textDim)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.stroke, lineWidth: 1))
    }

    // MARK: XP Progression — line chart
    private var xpProgressionCard: some View {
        let points = xpPoints
        return CardContainer(padding: 24,
                             fill: Color(hex: "1E2937").opacity(0.4),
                             stroke: Color.white.opacity(0.1)) {
            VStack(alignment: .leading, spacing: 20) {
                Text("XP Progression")
                    .font(.clr(18, .bold))
                    .foregroundColor(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                StatsLineChart(points: points)
                    .frame(height: 150)

                if points.allSatisfy({ $0.value == 0 }) {
                    Text("Earn XP by training to chart your progress.")
                        .font(.clr(12, .regular))
                        .foregroundColor(Theme.textDim)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .shadow(color: .black.opacity(0.25), radius: 25, y: 12)
    }

    // MARK: Per-mode breakdown
    private var modeBreakdown: some View {
        VStack(spacing: 12) {
            ForEach(StatsModeFilter.modes) { mode in
                modeRow(mode)
            }
        }
    }

    private func modeRow(_ mode: StatsModeFilter) -> some View {
        let agg = aggregate(for: mode)
        return HStack(spacing: 16) {
            Image(mode.asset)
                .resizable().scaledToFit()
                .frame(width: 44, height: 40)
                .background(
                    Image(systemName: mode.icon)
                        .font(.system(size: 22))
                        .foregroundColor(Theme.blueLight)
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(mode.fullName)
                    .font(.clr(14, .bold))
                    .foregroundColor(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                Text("\(agg.totalXP) XP Earned".uppercased())
                    .font(.clr(10, .bold))
                    .tracking(1)
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            VStack(alignment: .trailing, spacing: 2) {
                Text(String(format: "%.0f%%", agg.accuracyPercent))
                    .font(.clr(18, .black))
                    .foregroundColor(Theme.blueLight)
                    .fixedSize(horizontal: true, vertical: true)
                Text("Accuracy")
                    .font(.clr(10, .black))
                    .tracking(1)
                    .textCase(.uppercase)
                    .foregroundColor(Color(hex: "45556C"))
                    .fixedSize(horizontal: true, vertical: true)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(Theme.card.opacity(0.8)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Theme.stroke, lineWidth: 1))
    }

    // MARK: Reset
    private var resetButton: some View {
        Button {
            SoundsManager.shared.playSoundWithHaptic(.action)
            showResetAlert = true
        } label: {
            Text("Reset Stats")
                .font(.clr(16, .medium))
                .foregroundColor(Theme.textSoft)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.strokeLight, lineWidth: 1))
        }
    }

    // MARK: - Aggregation helpers
    private var currentAggregate: StatsAggregate {
        switch filter {
        case .all:
            return StatsAggregate(
                accuracyPercent: stats.accuracyPercent,
                averageSpeed: stats.averageSpeed,
                bestStreak: stats.bestStreak,
                totalXP: profile.totalXP,
                sessionCount: stats.sessions.count,
                correctApprox: stats.correctAnswers,
                answersApprox: stats.totalAnswers)
        default:
            return aggregate(for: filter)
        }
    }

    private func aggregate(for mode: StatsModeFilter) -> StatsAggregate {
        guard let key = mode.modeKey else { return currentAggregate }
        let modeSessions = stats.sessions(forMode: key)
        guard !modeSessions.isEmpty else {
            return StatsAggregate(accuracyPercent: 0, averageSpeed: 0, bestStreak: 0,
                                  totalXP: 0, sessionCount: 0, correctApprox: 0, answersApprox: 0)
        }
        let avgAcc = modeSessions.map(\.accuracy).reduce(0, +) / Double(modeSessions.count)
        let avgSpeed = modeSessions.map(\.averageSpeed).reduce(0, +) / Double(modeSessions.count)
        let best = modeSessions.map(\.streak).max() ?? 0
        let xp = modeSessions.map(\.xpEarned).reduce(0, +)
        return StatsAggregate(
            accuracyPercent: avgAcc * 100,
            averageSpeed: avgSpeed,
            bestStreak: best,
            totalXP: xp,
            sessionCount: modeSessions.count,
            correctApprox: Int((avgAcc * Double(modeSessions.count)).rounded()),
            answersApprox: modeSessions.count)
    }

    /// Up to 6 most recent days of XP (oldest→newest) matching the active filter.
    private var xpPoints: [StatsXPPoint] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        let relevant: [SessionData]
        switch filter {
        case .all: relevant = stats.sessions
        default: relevant = filter.modeKey.map { stats.sessions(forMode: $0) } ?? stats.sessions
        }
        let fmt = DateFormatter(); fmt.dateFormat = "EEE"
        var points: [StatsXPPoint] = []
        for offset in stride(from: 5, through: 0, by: -1) {
            guard let day = cal.date(byAdding: .day, value: -offset, to: today) else { continue }
            let xp = relevant.filter { cal.isDate($0.timestamp, inSameDayAs: day) }
                .map(\.xpEarned).reduce(0, +)
            points.append(StatsXPPoint(label: fmt.string(from: day), value: xp))
        }
        return points
    }
}

// MARK: - Line chart
private struct StatsXPPoint: Identifiable {
    let id = UUID()
    let label: String
    let value: Int
}

private struct StatsLineChart: View {
    let points: [StatsXPPoint]

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let chartH = geo.size.height - 20      // leave room for labels
            let maxV = max(points.map(\.value).max() ?? 0, 1)
            let stepX = points.count > 1 ? w / CGFloat(points.count - 1) : w
            let coords: [CGPoint] = points.enumerated().map { i, p in
                let x = points.count > 1 ? CGFloat(i) * stepX : w / 2
                let y = chartH - (chartH * CGFloat(p.value) / CGFloat(maxV))
                return CGPoint(x: x, y: y)
            }

            ZStack(alignment: .topLeading) {
                // Dashed gridlines
                ForEach(0..<5, id: \.self) { i in
                    let y = chartH * CGFloat(i) / 4
                    Path { p in
                        p.move(to: CGPoint(x: 0, y: y))
                        p.addLine(to: CGPoint(x: w, y: y))
                    }
                    .stroke(Color.white.opacity(0.06),
                            style: StrokeStyle(lineWidth: 1, dash: [3, 3]))
                }

                // Line
                Path { p in
                    guard let first = coords.first else { return }
                    p.move(to: first)
                    coords.dropFirst().forEach { p.addLine(to: $0) }
                }
                .stroke(Color(hex: "3B82F6"),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                // Point markers
                ForEach(Array(coords.enumerated()), id: \.offset) { _, pt in
                    Circle()
                        .fill(Color(hex: "0B132B"))
                        .frame(width: 8, height: 8)
                        .overlay(Circle().stroke(Color(hex: "3B82F6"), lineWidth: 2))
                        .position(pt)
                }

                // Weekday labels
                HStack(spacing: 0) {
                    ForEach(points) { p in
                        Text(p.label)
                            .font(.clr(11, .regular))
                            .foregroundColor(Color.white.opacity(0.3))
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(width: w)
                .offset(y: chartH + 4)
            }
        }
    }
}

// MARK: - Supporting types
private struct StatsAggregate {
    let accuracyPercent: Double
    let averageSpeed: Double
    let bestStreak: Int
    let totalXP: Int
    let sessionCount: Int
    let correctApprox: Int
    let answersApprox: Int
}

private enum StatsModeFilter: String, CaseIterable, Identifiable {
    case all, odds, poker, blackjack, roulette

    var id: String { rawValue }
    static var modes: [StatsModeFilter] { [.odds, .poker, .blackjack, .roulette] }

    var title: String {
        switch self {
        case .all: return "all"
        case .odds: return "odds"
        case .poker: return "poker"
        case .blackjack: return "blackjack"
        case .roulette: return "roulette"
        }
    }

    var fullName: String {
        switch self {
        case .all: return "All Modes"
        case .odds: return "Odds Trainer"
        case .poker: return "Poker Probability Lab"
        case .blackjack: return "Blackjack Decision Table"
        case .roulette: return "Roulette Risk Analyzer"
        }
    }

    var asset: String {
        switch self {
        case .all: return "icon_odds"
        case .odds: return "icon_odds"
        case .poker: return "icon_poker"
        case .blackjack: return "icon_blackjack"
        case .roulette: return "icon_roulette"
        }
    }

    var icon: String {
        switch self {
        case .all: return "square.grid.2x2.fill"
        case .odds: return "brain.head.profile"
        case .poker: return "suit.spade.fill"
        case .blackjack: return "rectangle.on.rectangle.fill"
        case .roulette: return "circle.circle.fill"
        }
    }

    var modeKey: String? { self == .all ? nil : rawValue }
}
