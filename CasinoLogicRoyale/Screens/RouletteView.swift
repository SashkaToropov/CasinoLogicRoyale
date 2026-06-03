import SwiftUI

struct RouletteView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var profile: ProfileManager
    @EnvironmentObject var stats: StatsManager

    // MARK: Bet selection model
    enum RouletteBetKind: String, CaseIterable, Hashable {
        case red = "Red"
        case black = "Black"
        case odd = "Odd"
        case even = "Even"
        case dozen = "Dozen"
        case single = "Single Num"
        case section = "Section"
    }

    // MARK: State
    @State private var betKind: RouletteBetKind = .red
    @State private var dozenIndex = 1          // 1...3
    @State private var singleNumber = 0        // 0...36
    @State private var balance = 1000

    @State private var wins = 0
    @State private var losses = 0

    @State private var wheelAngle: Double = 0
    @State private var spinning = false
    @State private var lastResult: RouletteSpinResult? = nil
    @State private var outcomeText: String? = nil

    @State private var sessionSpins = 20
    @State private var sessionResult: RouletteSessionResult? = nil
    @State private var showExplain = false

    private let spinOptions = [10, 25, 50, 100]

    // Wheel calibration: clockwise pocket order on the artwork starting at 0,
    // and the angle of pocket 0 clockwise from the top pointer at rest.
    private let wheelOrder: [Int] = [0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,
                                     5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
    private let zeroOffset: Double = 33.0   // measured from roulette_wheel.png

    // MARK: Derived bet
    private var bet: RouletteBet {
        switch betKind {
        case .red: return .red
        case .black: return .black
        case .odd: return .odd
        case .even: return .even
        case .dozen: return .dozen(dozenIndex)
        case .single: return .single(singleNumber)
        case .section: return .section
        }
    }

    private var risk: RouletteRisk { RouletteEngine.risk(for: bet) }
    private var riskColor: Color { Color(hex: risk.color) }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header
                    wheelCard
                    configCard
                    statsRow
                    actionColumn
                    if showExplain { explainCard }
                    Spacer(minLength: 24)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
    }

    // MARK: Header
    private var header: some View {
        ModeHeader(onBack: {
            SoundsManager.shared.playSoundWithHaptic(.navigation)
            dismiss()
        }) {
            HStack(spacing: 12) {
                StatChip(systemIcon: "dollarsign.circle",
                         iconColor: Theme.green,
                         text: "\(balance)",
                         textColor: Theme.green,
                         mono: true)
                StatChip(systemIcon: "exclamationmark.triangle.fill",
                         iconColor: riskColor,
                         text: risk.rawValue,
                         textColor: riskColor)
            }
        }
        .padding(.top, 60)
    }

    // MARK: Wheel card
    private var wheelCard: some View {
        CardContainer(padding: 24, fill: Theme.cardSolid) {
            VStack(spacing: 16) {
                ZStack(alignment: .top) {
                    Image("roulette_wheel")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 240, height: 240)
                        .rotationEffect(.degrees(wheelAngle))

                    Image(systemName: "arrowtriangle.down.fill")
                        .font(.system(size: 22))
                        .foregroundColor(Theme.gold)
                        .offset(y: -6)
                }
                .frame(width: 240, height: 240)

                if let result = lastResult {
                    VStack(spacing: 6) {
                        Text("\(result.number)")
                            .font(.clrMono(40, .black))
                            .foregroundColor(resultColor(for: result))
                            .fixedSize(horizontal: false, vertical: true)
                        if let outcome = outcomeText {
                            Text(outcome)
                                .font(.clr(15, .bold))
                                .foregroundColor(result.won ? Theme.green : Theme.red)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                } else {
                    Text("Spin the wheel to analyze your bet")
                        .font(.clr(14, .medium))
                        .foregroundColor(Theme.textDim)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24)
    }

    private func resultColor(for result: RouletteSpinResult) -> Color {
        if result.isGreen { return Theme.green }
        if result.isRed { return Theme.red }
        return Theme.textBright
    }

    // MARK: Configuration card
    private var configCard: some View {
        CardContainer(padding: 20, fill: Theme.cardSolid) {
            VStack(alignment: .leading, spacing: 18) {
                SectionLabel(text: "Strategy Configuration")

                // Bet type picker
                VStack(alignment: .leading, spacing: 6) {
                    SectionLabel(text: "Bet Type", color: Theme.textDim)
                    Menu {
                        ForEach(RouletteBetKind.allCases, id: \.self) { kind in
                            Button(menuTitle(for: kind)) { selectBetKind(kind) }
                        }
                    } label: {
                        menuLabel(text: menuTitle(for: betKind))
                    }
                }

                if betKind == .dozen {
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Dozen", color: Theme.textDim)
                        Menu {
                            ForEach(1...3, id: \.self) { d in
                                Button(dozenTitle(d)) { dozenIndex = d; configChanged() }
                            }
                        } label: {
                            menuLabel(text: dozenTitle(dozenIndex))
                        }
                    }
                }

                if betKind == .single {
                    VStack(alignment: .leading, spacing: 6) {
                        SectionLabel(text: "Number", color: Theme.textDim)
                        Menu {
                            ForEach(0...36, id: \.self) { n in
                                Button("\(n)") { singleNumber = n; configChanged() }
                            }
                        } label: {
                            menuLabel(text: "\(singleNumber)")
                        }
                    }
                }

                infoPanel
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    private var infoPanel: some View {
        HStack(spacing: 12) {
            infoCell(label: "Win Chance",
                     value: String(format: "%.1f%%", bet.winChance),
                     color: Theme.blueLight)
            infoCell(label: "Payout",
                     value: bet.payoutLabel,
                     color: Theme.green)
            infoCell(label: "Risk Index",
                     value: "\(Int(RouletteEngine.riskIndex(for: bet).rounded()))",
                     color: riskColor)
        }
    }

    private func infoCell(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.clr(12, .regular))
                .foregroundColor(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.clrMono(18, .bold))
                .foregroundColor(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.05)))
    }

    // MARK: Wins / Losses / Hit Rate
    private var statsRow: some View {
        let total = wins + losses
        let hitRate = total > 0 ? Double(wins) / Double(total) * 100.0 : 0
        return CardContainer(padding: 17, fill: Theme.cardSolid) {
            HStack {
                statColumn(label: "Wins", value: "\(wins)", color: Theme.green)
                Spacer(minLength: 12)
                statColumn(label: "Losses", value: "\(losses)", color: Theme.red)
                Spacer(minLength: 12)
                statColumn(label: "Hit Rate",
                           value: String(format: "%.0f%%", hitRate),
                           color: Theme.blueLight)
            }
        }
        .padding(.horizontal, 24)
    }

    private func statColumn(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(label.uppercased())
                .font(.clr(8, .black))
                .tracking(1)
                .foregroundColor(Theme.textDim)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.clr(16, .black))
                .foregroundColor(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Actions
    private var actionColumn: some View {
        VStack(spacing: 12) {
            PrimaryButton(title: "Simulate Round",
                          systemIcon: "arrow.triangle.2.circlepath",
                          enabled: !spinning) {
                simulateRound()
            }
            HStack(spacing: 8) {
                Menu {
                    ForEach(spinOptions, id: \.self) { count in
                        Button("Run \(count) Spins") { runSession(count) }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chart.bar.fill")
                            .font(.system(size: 14, weight: .semibold))
                        Text("Run Session (\(sessionSpins)x)")
                            .font(.clr(16, .medium))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.green))
                }
                OutlineButton(title: "Explain Risk", systemIcon: "info.circle") {
                    SoundsManager.shared.playSoundWithHaptic(.action)
                    withAnimation { showExplain.toggle() }
                }
            }

            if let s = sessionResult {
                sessionSummary(s)
            }
        }
        .padding(.horizontal, 24)
    }

    private func sessionSummary(_ s: RouletteSessionResult) -> some View {
        CardContainer(padding: 16, fill: Theme.statCard, stroke: Theme.strokeLight) {
            VStack(alignment: .leading, spacing: 8) {
                Text("SESSION RESULT — \(s.spins) SPINS")
                    .font(.clr(11, .black)).tracking(1).foregroundColor(Theme.gold)
                    .fixedSize(horizontal: false, vertical: true)
                HStack {
                    sessionStat("Wins", "\(s.wins)", Theme.green)
                    Spacer(minLength: 8)
                    sessionStat("Losses", "\(s.losses)", Theme.red)
                    Spacer(minLength: 8)
                    sessionStat("Net", "\(s.finalBalance >= 0 ? "+" : "")\(s.finalBalance)",
                                s.finalBalance >= 0 ? Theme.green : Theme.red)
                    Spacer(minLength: 8)
                    sessionStat("Win Rate", String(format: "%.0f%%", s.winRate), Theme.blueLight)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func sessionStat(_ label: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label.uppercased())
                .font(.clr(9, .black)).foregroundColor(Theme.textDim)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.clrMono(15, .bold)).foregroundColor(color)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
    }

    // MARK: Explain card
    private var explainCard: some View {
        CardContainer(padding: 16, fill: Theme.statCard, stroke: Theme.strokeLight) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("CHANCE")
                        .font(.clr(11, .black)).tracking(1).foregroundColor(Theme.blueLight)
                    Text(String(format: "Win probability: %.1f%%", bet.winChance))
                        .font(.clr(15, .regular)).foregroundColor(Theme.textSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("PAYOUT")
                        .font(.clr(11, .black)).tracking(1).foregroundColor(Theme.gold)
                    Text("Payout: \(bet.payoutLabel)")
                        .font(.clr(15, .regular)).foregroundColor(Theme.textSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Menu helpers
    private func menuTitle(for kind: RouletteBetKind) -> String {
        switch kind {
        case .red: return "Red"
        case .black: return "Black"
        case .odd: return "Odd"
        case .even: return "Even"
        case .dozen: return "Dozen 1 / 2 / 3"
        case .single: return "Single Number"
        case .section: return "6-Number Section"
        }
    }

    private func dozenTitle(_ d: Int) -> String {
        switch d {
        case 1: return "Dozen 1 (1–12)"
        case 2: return "Dozen 2 (13–24)"
        default: return "Dozen 3 (25–36)"
        }
    }

    private func menuLabel(text: String) -> some View {
        HStack {
            Text(text)
                .font(.clr(15, .semibold))
                .foregroundColor(Theme.textBright)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(Theme.textDim)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 12).fill(Theme.optionBg))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Theme.stroke, lineWidth: 1))
    }

    // MARK: Logic
    private func selectBetKind(_ kind: RouletteBetKind) {
        betKind = kind
        configChanged()
    }

    private func configChanged() {
        SoundsManager.shared.playHaptic()
        lastResult = nil
        outcomeText = nil
    }

    private func simulateRound() {
        guard !spinning else { return }
        SoundsManager.shared.playSound(.spin)
        spinning = true
        let result = RouletteEngine.spin(bet: bet)

        // Rotate so the fixed top pointer lands on the drawn result number.
        let step = 360.0 / 37.0
        let i = Double(wheelOrder.firstIndex(of: result.number) ?? 0)
        let targetMod = -(zeroOffset + i * step)                 // final angle (mod 360) that puts pocket i under the pointer
        let minAngle = wheelAngle + 360.0 * 4                    // spin at least 4 full turns forward
        let k = ((minAngle - targetMod) / 360.0).rounded(.up)
        let newAngle = targetMod + k * 360.0
        withAnimation(.easeOut(duration: 1.1)) {
            wheelAngle = newAngle
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.1) {
            lastResult = result
            if result.won {
                wins += 1
                balance += bet.payout
                outcomeText = "WIN +\(bet.payout)"
                SoundsManager.shared.playNotificationHaptic(.success)
            } else {
                losses += 1
                balance -= 1
                outcomeText = "LOSS -1"
            }
            spinning = false
        }
    }

    private func runSession(_ count: Int) {
        sessionSpins = count
        SoundsManager.shared.playSound(.spin)
        let result = RouletteEngine.runSession(bet: bet, spins: count)
        withAnimation { sessionResult = result }

        wins += result.wins
        losses += result.losses
        balance += result.finalBalance

        stats.endSession(SessionData(mode: "roulette",
                                     accuracy: result.winRate / 100.0,
                                     averageSpeed: 0,
                                     streak: 0,
                                     xpEarned: 0))
    }
}

