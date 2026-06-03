import SwiftUI
import Combine

struct BlackjackView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var profile: ProfileManager
    @EnvironmentObject var stats: StatsManager
    @EnvironmentObject var mistakes: MistakesManager

    @State private var hand = BlackjackEngine.deal()
    @State private var selected: BlackjackAction? = nil
    @State private var answered = false
    @State private var lastCorrect = false
    @State private var showInsight = false

    @State private var elapsed = 0
    @State private var streak = 0

    // session aggregates
    @State private var sCorrect = 0
    @State private var sTotal = 0
    @State private var sStreakMax = 0
    @State private var sXP = 0
    @State private var sTimes: [Double] = []

    private let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header
                    tableCard
                    decisionGrid
                    if answered { feedbackBanner }
                    actionRow
                    if showInsight { insightCard }
                    Spacer(minLength: 24)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .onReceive(timer) { _ in if !answered { elapsed += 1 } }
        .onDisappear(perform: endSession)
    }

    // MARK: Header
    private var header: some View {
        ModeHeader(onBack: {
            SoundsManager.shared.playSoundWithHaptic(.navigation)
            dismiss()
        }) {
            HStack(spacing: 12) {
                StatChip(systemIcon: "flame.fill", iconColor: Theme.gold, text: "\(streak)")
                StatChip(systemIcon: "checkmark.seal.fill", iconColor: Theme.green, text: accuracyText)
                StatChip(systemIcon: "clock", iconColor: Theme.blueLight, text: "\(elapsed)s", mono: true)
            }
        }
        .padding(.top, 60)
    }

    private var accuracyText: String {
        guard sTotal > 0 else { return "0%" }
        return "\(Int((Double(sCorrect) / Double(sTotal)) * 100))%"
    }

    // MARK: Table card (dealer up-card + player hand + total)
    private var tableCard: some View {
        CardContainer(padding: 24, fill: Theme.cardSolid) {
            VStack(spacing: 24) {
                // Dealer
                VStack(spacing: 12) {
                    SectionLabel(text: "Dealer Up-Card", color: Theme.textDim)
                    HStack(spacing: 8) {
                        BlackjackCardFace(card: hand.dealerCard)
                        BlackjackCardBack()
                    }
                }

                // Player
                VStack(spacing: 12) {
                    HStack(spacing: 16) {
                        ForEach(hand.playerCards) { card in
                            BlackjackCardFace(card: card)
                        }
                    }
                    VStack(spacing: 0) {
                        SectionLabel(text: "Your Hand Value", color: Theme.blueLight)
                        Text("\(hand.playerTotal)")
                            .font(.clr(36, .black))
                            .foregroundColor(.white)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(hand.playerLabel.uppercased())
                            .font(.clr(11, .bold))
                            .tracking(1)
                            .foregroundColor(Theme.textDim)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Decision buttons (2x2)
    private var decisionGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: cols, spacing: 8) {
            ForEach(BlackjackAction.allCases, id: \.self) { action in
                decisionButton(action)
            }
        }
        .padding(.horizontal, 24)
    }

    private func decisionButton(_ action: BlackjackAction) -> some View {
        let optimal = BlackjackEngine.optimalAction(for: hand)
        let isOptimal = action == optimal
        let isSelected = action == selected
        var bg = Theme.optionBg
        var border = Theme.stroke
        var fg = Theme.textBright
        if answered {
            if isOptimal {
                bg = Theme.green.opacity(0.18); border = Theme.green; fg = Theme.green
            } else if isSelected {
                bg = Theme.red.opacity(0.18); border = Theme.red; fg = Theme.red
            } else {
                fg = Theme.textMuted
            }
        }
        return Button { decide(action) } label: {
            Text(action.rawValue)
                .font(.clr(18, .bold))
                .foregroundColor(fg)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
                .background(RoundedRectangle(cornerRadius: 14).fill(bg))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(border, lineWidth: 1))
        }
        .disabled(answered)
    }

    // MARK: Feedback banner
    private var feedbackBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: lastCorrect ? "checkmark.circle.fill" : "xmark.circle.fill")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(lastCorrect ? Theme.green : Theme.red)
            Text(lastCorrect ? "Correct Decision!" : "Incorrect Decision!")
                .font(.clr(15, .semibold))
                .foregroundColor(Theme.textSoft)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(RoundedRectangle(cornerRadius: 10).fill(Theme.navBar))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.strokeLight, lineWidth: 1.5))
        .padding(.horizontal, 24)
    }

    // MARK: Action row
    private var actionRow: some View {
        HStack(spacing: 16) {
            OutlineButton(title: "Show Insight", systemIcon: "lightbulb", enabled: answered) {
                showInsight.toggle()
            }
            PrimaryButton(title: "Next Hand", systemIcon: "arrow.right", enabled: answered) {
                nextHand()
            }
        }
        .padding(.horizontal, 24)
    }

    // MARK: Insight card
    private var insightCard: some View {
        CardContainer(padding: 16, fill: Theme.statCard, stroke: Theme.strokeLight) {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SITUATION")
                        .font(.clr(11, .black)).tracking(1).foregroundColor(Theme.blueLight)
                    Text("You have: \(hand.playerLabel) vs Dealer \(hand.dealerLabel)")
                        .font(.clr(15, .regular))
                        .foregroundColor(Theme.textSoft)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text("CORRECT ACTION")
                        .font(.clr(11, .black)).tracking(1).foregroundColor(Theme.gold)
                    Text(BlackjackEngine.insight(for: hand))
                        .font(.clr(15, .semibold))
                        .foregroundColor(Theme.green)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Logic
    private func decide(_ action: BlackjackAction) {
        guard !answered else { return }
        selected = action
        answered = true
        let optimal = BlackjackEngine.optimalAction(for: hand)
        let correct = action == optimal
        lastCorrect = correct
        let time = Double(max(elapsed, 1))
        sTimes.append(time)
        sTotal += 1
        stats.recordAnswer(correct: correct, responseTime: time)

        if correct {
            SoundsManager.shared.playSound(.correct)
            SoundsManager.shared.playNotificationHaptic(.success)
            streak += 1
            sStreakMax = max(sStreakMax, streak)
            stats.updateBestStreak(streak)

            let base = BlackjackEngine.difficulty(for: hand).xp
            let gained = Int(Double(base) * streakMultiplier(streak))
            sXP += gained
            sCorrect += 1
            profile.addXP(gained)
        } else {
            SoundsManager.shared.playSound(.wrong)
            SoundsManager.shared.playNotificationHaptic(.error)
            streak = 0
            mistakes.add(Mistake(
                category: "blackjack",
                mode: "Blackjack Table",
                scenario: "\(hand.playerLabel) vs Dealer \(hand.dealerLabel)",
                userAnswer: action.rawValue,
                correctAnswer: optimal.rawValue,
                explanation: "\(BlackjackEngine.insight(for: hand)). \(reason(for: hand))"
            ))
        }
    }

    private func streakMultiplier(_ s: Int) -> Double {
        if s >= 10 { return 1.5 }
        if s >= 5 { return 1.25 }
        if s >= 3 { return 1.1 }
        return 1.0
    }

    private func reason(for hand: BlackjackHand) -> String {
        switch hand.handType {
        case .pair:
            return "Pair strategy depends on the dealer's up card and split value."
        case .soft:
            return "Soft hands can't bust on a hit, so they play more aggressively."
        case .hard:
            return "Hard totals weigh your bust risk against the dealer's likely outcome."
        }
    }

    private func nextHand() {
        SoundsManager.shared.playSound(.spin)
        SoundsManager.shared.playHaptic()
        hand = BlackjackEngine.deal()
        selected = nil
        answered = false
        showInsight = false
        elapsed = 0
    }

    private func endSession() {
        guard sTotal > 0 else { return }
        let acc = Double(sCorrect) / Double(sTotal)
        let avg = sTimes.isEmpty ? 0 : sTimes.reduce(0, +) / Double(sTimes.count)
        stats.endSession(SessionData(mode: "blackjack", accuracy: acc, averageSpeed: avg,
                                     streak: sStreakMax, xpEarned: sXP))
    }
}

// MARK: - Card faces (drawn with shapes, no image assets)

private struct BlackjackCardFace: View {
    let card: PlayingCard

    private var suitColor: Color { card.suit.isRed ? Theme.red : Color(hex: "0F172B") }

    var body: some View {
        VStack(spacing: 2) {
            Text(card.rankLabel)
                .font(.clr(24, .black))
                .foregroundColor(suitColor)
                .fixedSize(horizontal: false, vertical: true)
            Text(card.suit.rawValue)
                .font(.clr(30, .black))
                .foregroundColor(suitColor)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(width: 67, height: 96)
        .background(RoundedRectangle(cornerRadius: 10).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.6), lineWidth: 1))
    }
}

private struct BlackjackCardBack: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(Theme.chip)
            .frame(width: 67, height: 96)
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.strokeLight, lineWidth: 1))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(Theme.strokeLight.opacity(0.5), lineWidth: 1)
                    .frame(width: 32, height: 48)
            )
    }
}
