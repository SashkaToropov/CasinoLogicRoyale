import SwiftUI
import Combine

struct OddsTrainerView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var profile: ProfileManager
    @EnvironmentObject var stats: StatsManager
    @EnvironmentObject var mistakes: MistakesManager

    enum Risk: String, CaseIterable {
        case low = "Low Risk", medium = "Medium", high = "High Risk"
        var multiplier: Double {
            switch self { case .low: return 1.0; case .medium: return 1.5; case .high: return 2.5 }
        }
        var label: String {
            switch self { case .low: return "x1.0"; case .medium: return "x1.5"; case .high: return "x2.5" }
        }
    }

    @State private var question = QuestionBank.random()
    @State private var selected: String? = nil
    @State private var answered = false
    @State private var risk: Risk = .low
    @State private var showExplanation = false

    @State private var elapsed = 0
    @State private var streak = 0
    @State private var sessionScore = 0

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
                    questionCard
                    answerGrid
                    riskSelector
                    actionRow
                    if showExplanation { explanationCard }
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
                StatChip(systemIcon: "target", iconColor: Theme.gold, text: "\(streak)")
                StatChip(systemIcon: "clock", iconColor: Theme.blueLight, text: "\(elapsed)s", mono: true)
                Text("Score: \(sessionScore)")
                    .font(.clr(16, .bold))
                    .foregroundColor(Theme.blueLight)
                    .fixedSize(horizontal: true, vertical: true)
            }
        }
        .padding(.top, 60)
    }

    // MARK: Question card
    private var questionCard: some View {
        CardContainer(padding: 24) {
            VStack(spacing: 12) {
                DifficultyBadge(text: question.difficulty)
                Text(question.question)
                    .font(.clr(20, .bold))
                    .foregroundColor(Theme.textBright)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text(question.category.uppercased())
                    .font(.clr(14, .medium))
                    .tracking(1)
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Answer grid (2x2)
    private var answerGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: cols, spacing: 8) {
            ForEach(question.options, id: \.self) { option in
                answerButton(option)
            }
        }
        .padding(.horizontal, 24)
    }

    private func answerButton(_ option: String) -> some View {
        let isCorrect = option == question.correctAnswer
        let isSelected = option == selected
        var bg = Theme.optionBg
        var border = Theme.stroke
        var fg = Theme.textBright
        if answered {
            if isCorrect { bg = Theme.green.opacity(0.18); border = Theme.green; fg = Theme.green }
            else if isSelected { bg = Theme.red.opacity(0.18); border = Theme.red; fg = Theme.red }
            else { fg = Theme.textMuted }
        }
        return Button { selectAnswer(option) } label: {
            Text(option)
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

    // MARK: Risk selector
    private var riskSelector: some View {
        VStack(spacing: 8) {
            SectionLabel(text: "Set Your Confidence")
            HStack(spacing: 8) {
                ForEach(Risk.allCases, id: \.self) { r in
                    riskButton(r)
                }
            }
            .padding(4)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.cardSolid))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.stroke, lineWidth: 1))
        }
        .padding(.horizontal, 24)
    }

    private func riskButton(_ r: Risk) -> some View {
        let active = risk == r
        return Button {
            if !answered { risk = r; SoundsManager.shared.playHaptic() }
        } label: {
            VStack(spacing: 2) {
                Text(r.rawValue.uppercased())
                    .font(.clr(10, .black))
                Text(r.label)
                    .font(.clr(14, .bold))
            }
            .foregroundColor(active ? .white : Theme.textDim)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .background(RoundedRectangle(cornerRadius: 10).fill(active ? Theme.blueBright : .clear))
        }
        .disabled(answered)
    }

    // MARK: Action row
    private var actionRow: some View {
        HStack(spacing: 16) {
            OutlineButton(title: "Explain Odds", enabled: answered) {
                showExplanation.toggle()
            }
            PrimaryButton(title: "Next Round", systemIcon: "arrow.right", enabled: answered) {
                nextRound()
            }
        }
        .padding(.horizontal, 24)
    }

    private var explanationCard: some View {
        CardContainer(padding: 16, fill: Theme.statCard, stroke: Theme.strokeLight) {
            VStack(alignment: .leading, spacing: 6) {
                Text("WHY")
                    .font(.clr(11, .black)).tracking(1).foregroundColor(Theme.gold)
                Text(question.explanation)
                    .font(.clr(15, .regular))
                    .foregroundColor(Theme.textSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Logic
    private func selectAnswer(_ option: String) {
        guard !answered else { return }
        selected = option
        answered = true
        let correct = option == question.correctAnswer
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
            let gained = Int(Double(question.baseXP) * risk.multiplier)
            sessionScore += gained
            sXP += gained
            sCorrect += 1
            profile.addXP(gained)
        } else {
            SoundsManager.shared.playSound(.wrong)
            SoundsManager.shared.playNotificationHaptic(.error)
            streak = 0
            mistakes.add(Mistake(
                category: question.bucket,
                mode: "Odds Trainer",
                scenario: question.question,
                userAnswer: option,
                correctAnswer: question.correctAnswer,
                explanation: question.explanation,
                questionId: question.id
            ))
        }
    }

    private func nextRound() {
        SoundsManager.shared.playSoundWithHaptic(.navigation)
        var next = QuestionBank.random()
        while next.id == question.id { next = QuestionBank.random() }
        question = next
        selected = nil
        answered = false
        showExplanation = false
        elapsed = 0
    }

    private func endSession() {
        guard sTotal > 0 else { return }
        let acc = Double(sCorrect) / Double(sTotal)
        let avg = sTimes.isEmpty ? 0 : sTimes.reduce(0, +) / Double(sTimes.count)
        stats.endSession(SessionData(mode: "odds", accuracy: acc, averageSpeed: avg,
                                     streak: sStreakMax, xpEarned: sXP))
    }
}
