import SwiftUI
import Combine

// MARK: - Arena support types

enum ArenaPhase {
    case idle           // lobby, no active match
    case answering      // question shown, awaiting player answer
    case revealed       // round result shown
    case matchOver      // best-of-N finished
}

struct ArenaBot {
    let name: String
    let avatar: String      // SF Symbol
    let skill: Double       // probability of answering correctly (0...1)
    let speed: Double       // simulated answer time in seconds

    static let names = ["Vega", "Ace_X", "Nova", "Riptide", "BluffKing",
                        "Maverick", "Quasar", "Specter", "Falcon", "Zephyr",
                        "Cipher", "Hawkeye", "Onyx", "Phantom", "Cobra"]
    static let avatars = ["bolt.fill", "flame.fill", "hexagon.fill", "diamond.fill",
                          "suit.spade.fill", "crown.fill", "brain.head.profile"]

    static func random() -> ArenaBot {
        ArenaBot(
            name: names.randomElement()!,
            avatar: avatars.randomElement()!,
            skill: Double.random(in: 0.5...0.85),
            speed: Double.random(in: 2...8)
        )
    }
}

struct ArenaLeaderEntry: Identifiable {
    let id = UUID()
    let name: String
    let rank: String
    let xp: Int
    let isPlayer: Bool
}

// MARK: - View model (simulated PvP engine)

final class ArenaViewModel: ObservableObject {
    @Published var phase: ArenaPhase = .idle
    @Published var question = QuestionBank.random()
    @Published var selected: String? = nil

    @Published var bot: ArenaBot = .random()
    @Published var botName = "Waiting"
    @Published var botThinking = false
    @Published var botAnsweredCorrect: Bool? = nil

    @Published var playerScore = 0
    @Published var botScore = 0
    @Published var round = 0
    @Published var timeLeft = 10
    @Published var roundResult = ""          // "You won the round!" etc.
    @Published var matchResultTitle = ""     // "Victory" / "Defeat"
    @Published var isRanked = true
    @Published var winStreak = 0
    @Published var confidenceMultiplier: Double = 1.0

    let totalRounds = 5
    let roundTime = 10

    // session aggregates
    private var sCorrect = 0
    private var sTotal = 0
    private var sStreakMax = 0
    private var sXP = 0
    private var sTimes: [Double] = []
    private var liveStreak = 0
    private var responseSeconds = 0

    private var countdown: Timer?
    private var botWork: DispatchWorkItem?

    // Dependencies injected at call-time (from view's @EnvironmentObject managers)
    var onPlayerCorrect: ((TriviaQuestion, Int) -> Void)?
    var onPlayerWrong: ((TriviaQuestion, String) -> Void)?
    var onSessionEnd: ((Double, Double, Int, Int, Bool) -> Void)?

    var inMatch: Bool { phase == .answering || phase == .revealed }

    // MARK: Start / lobby

    func startMatch(ranked: Bool) {
        isRanked = ranked
        bot = .random()
        botName = bot.name
        playerScore = 0
        botScore = 0
        round = 0
        sCorrect = 0; sTotal = 0; sStreakMax = 0; sXP = 0; sTimes = []
        liveStreak = 0
        beginRound()
    }

    private func beginRound() {
        round += 1
        var next = QuestionBank.random()
        while next.id == question.id { next = QuestionBank.random() }
        question = next
        selected = nil
        botAnsweredCorrect = nil
        botThinking = true
        roundResult = ""
        responseSeconds = 0
        timeLeft = roundTime
        phase = .answering
        startCountdown()
        scheduleBotAnswer()
    }

    private func startCountdown() {
        countdown?.invalidate()
        countdown = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            guard let self else { return }
            guard self.phase == .answering else { return }
            self.responseSeconds += 1
            if self.timeLeft > 0 { self.timeLeft -= 1 }
            if self.timeLeft <= 0 {
                self.handlePlayerAnswer(nil)   // time out = no answer
            }
        }
    }

    private func scheduleBotAnswer() {
        botWork?.cancel()
        let work = DispatchWorkItem { [weak self] in
            guard let self else { return }
            guard self.phase == .answering else { return }
            self.botThinking = false
            self.botAnsweredCorrect = Double.random(in: 0...1) < self.bot.skill
        }
        botWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + bot.speed, execute: work)
    }

    // MARK: Answering

    func selectAnswer(_ option: String) {
        guard phase == .answering else { return }
        handlePlayerAnswer(option)
    }

    private func handlePlayerAnswer(_ option: String?) {
        guard phase == .answering else { return }
        countdown?.invalidate()
        selected = option
        let playerCorrect = option == question.correctAnswer
        let elapsed = Double(max(responseSeconds, 1))

        sTotal += 1
        sTimes.append(elapsed)

        // Resolve the bot if it hadn't "answered" yet (player was faster).
        let botFinishedFirst = botAnsweredCorrect != nil
        if botAnsweredCorrect == nil {
            botAnsweredCorrect = Double.random(in: 0...1) < bot.skill
        }
        botThinking = false
        let botCorrect = botAnsweredCorrect ?? false

        // Scoring: award round to whoever is correct; if both correct, faster wins;
        // if both wrong, no point.
        if playerCorrect && botCorrect {
            if botFinishedFirst {
                botScore += 1
                roundResult = "\(bot.name) was faster — round lost."
            } else {
                playerScore += 1
                roundResult = "Both correct — you were faster!"
            }
        } else if playerCorrect {
            playerScore += 1
            roundResult = "Round won!"
        } else if botCorrect {
            botScore += 1
            roundResult = "\(bot.name) took the round."
        } else {
            roundResult = "Both missed — no point."
        }

        // Player stat tracking + XP + mistakes.
        if playerCorrect {
            SoundsManager.shared.playSound(.correct)
            SoundsManager.shared.playNotificationHaptic(.success)
            liveStreak += 1
            sStreakMax = max(sStreakMax, liveStreak)
            sCorrect += 1
            let gained = Int(Double(question.baseXP) * confidenceMultiplier)
            sXP += gained
            onPlayerCorrect?(question, gained)
        } else {
            SoundsManager.shared.playSound(.wrong)
            SoundsManager.shared.playNotificationHaptic(.error)
            liveStreak = 0
            onPlayerWrong?(question, option ?? "No answer")
        }

        phase = .revealed
    }

    // MARK: Advance

    func next() {
        SoundsManager.shared.playSoundWithHaptic(.navigation)
        if round >= totalRounds {
            finishMatch()
        } else {
            beginRound()
        }
    }

    private func finishMatch() {
        countdown?.invalidate()
        botWork?.cancel()
        let won = playerScore > botScore
        matchResultTitle = won ? "Victory" : (playerScore == botScore ? "Draw" : "Defeat")
        if isRanked {
            if won { winStreak += 1 } else if playerScore < botScore { winStreak = 0 }
            SoundsManager.shared.playNotificationHaptic(won ? .success : .error)
        }
        let acc = sTotal > 0 ? Double(sCorrect) / Double(sTotal) : 0
        let avg = sTimes.isEmpty ? 0 : sTimes.reduce(0, +) / Double(sTimes.count)
        onSessionEnd?(acc, avg, sStreakMax, sXP, isRanked)
        phase = .matchOver
    }

    func returnToLobby() {
        SoundsManager.shared.playSoundWithHaptic(.navigation)
        countdown?.invalidate()
        botWork?.cancel()
        phase = .idle
        botName = "Waiting"
        playerScore = 0
        botScore = 0
        round = 0
    }

    deinit {
        countdown?.invalidate()
        botWork?.cancel()
    }
}

// MARK: - View

struct RankedArenaView: View {
    @EnvironmentObject var profile: ProfileManager
    @EnvironmentObject var stats: StatsManager
    @EnvironmentObject var mistakes: MistakesManager

    @StateObject private var vm = ArenaViewModel()
    @State private var showLeaderboard = false
    @State private var risk: ArenaRisk = .low

    enum ArenaRisk: String, CaseIterable {
        case low = "Low Risk", medium = "Medium", high = "High Risk"
        var multiplier: Double {
            switch self { case .low: return 1.0; case .medium: return 1.5; case .high: return 2.5 }
        }
        var label: String {
            switch self { case .low: return "x1.0"; case .medium: return "x1.5"; case .high: return "x2.5" }
        }
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header.padding(.top, 60)
                    scoreboard.padding(.horizontal, 24)
                    arenaCard.padding(.horizontal, 24)
                    if vm.inMatch {
                        answerGrid.padding(.horizontal, 24)
                    }
                    if vm.phase == .answering {
                        riskSelector.padding(.horizontal, 24)
                    }
                    if vm.phase == .revealed {
                        roundResultCard.padding(.horizontal, 24)
                    }
                    if vm.phase == .matchOver {
                        matchResultCard.padding(.horizontal, 24)
                    }
                    actionPanel.padding(.horizontal, 24)
                    Spacer(minLength: 110)
                }
                .padding(.bottom, 24)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .onAppear { wireCallbacks() }
        .sheet(isPresented: $showLeaderboard) {
            ArenaLeaderboardSheet(playerName: profile.nickname,
                                  playerRank: profile.currentRank.name,
                                  playerXP: profile.totalXP)
        }
    }

    // MARK: Header
    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("RANKED ARENA")
                    .font(.clr(20, .bold))
                    .tracking(2)
                    .foregroundColor(Theme.blueLight)
                    .fixedSize(horizontal: false, vertical: true)
                Text(matchmakingStatus)
                    .font(.clr(12, .medium))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 6) {
                StatChip(systemIcon: "rosette", iconColor: Theme.gold,
                         text: profile.currentRank.name)
                StatChip(systemIcon: "flame.fill", iconColor: Theme.red,
                         text: "\(vm.winStreak)")
            }
        }
        .padding(.horizontal, 24)
    }

    private var matchmakingStatus: String {
        switch vm.phase {
        case .idle: return "Tap Start Duel to find an opponent"
        case .answering: return "Round \(vm.round) of \(vm.totalRounds) • \(vm.isRanked ? "Ranked" : "Practice")"
        case .revealed: return "Round \(vm.round) of \(vm.totalRounds) • Result"
        case .matchOver: return vm.isRanked ? "Match complete • Ranked" : "Match complete • Practice"
        }
    }

    // MARK: Scoreboard (You vs Opponent)
    private var scoreboard: some View {
        HStack(spacing: 32) {
            playerColumn(name: "You", color: Theme.blueBright, score: vm.playerScore)
            Text("VS")
                .font(.clrMono(30, .bold))
                .foregroundColor(Theme.red)
                .fixedSize(horizontal: true, vertical: true)
            playerColumn(name: vm.inMatch || vm.phase == .matchOver ? vm.botName : "Gst",
                         color: Color(hex: "E7000B"),
                         score: vm.botScore)
        }
        .frame(maxWidth: .infinity)
    }

    private func playerColumn(name: String, color: Color, score: Int) -> some View {
        VStack(spacing: 8) {
            Text(name)
                .font(.clr(20, .bold))
                .foregroundColor(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.4)
                .padding(6)
                .frame(width: 64, height: 64)
                .background(RoundedRectangle(cornerRadius: 80).fill(color))
            Text("Score: \(score)")
                .font(.clr(14, .bold))
                .foregroundColor(Color(hex: "FFB900"))
                .fixedSize(horizontal: true, vertical: true)
        }
    }

    // MARK: Confidence selector (Low / Medium / High) — mirrors Odds Trainer
    private var riskSelector: some View {
        VStack(spacing: 8) {
            SectionLabel(text: "Set Your Confidence")
            HStack(spacing: 8) {
                ForEach(ArenaRisk.allCases, id: \.self) { r in
                    riskButton(r)
                }
            }
            .padding(4)
            .background(RoundedRectangle(cornerRadius: 14).fill(Theme.cardSolid))
            .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.stroke, lineWidth: 1))
        }
    }

    private func riskButton(_ r: ArenaRisk) -> some View {
        let active = risk == r
        return Button {
            risk = r
            vm.confidenceMultiplier = r.multiplier
            SoundsManager.shared.playHaptic()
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
    }

    // MARK: Arena card (question + timer + opponent state)
    private var arenaCard: some View {
        CardContainer(padding: 24) {
            VStack(spacing: 16) {
                if vm.inMatch {
                    DifficultyBadge(text: vm.question.difficulty)
                    Text(vm.question.question)
                        .font(.clr(20, .bold))
                        .foregroundColor(Theme.textBright)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(vm.question.category.uppercased())
                        .font(.clr(14, .medium))
                        .tracking(1)
                        .foregroundColor(Theme.textDim)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 12) {
                        timerPill
                        opponentPill
                    }
                } else {
                    Image(systemName: "trophy.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(Theme.gold)
                    Text("Best of \(vm.totalRounds) rounds")
                        .font(.clr(18, .bold))
                        .foregroundColor(Theme.textBright)
                        .fixedSize(horizontal: false, vertical: true)
                    Text("Outduel a live opponent. Answer fast and correct to take each round.")
                        .font(.clr(14, .regular))
                        .foregroundColor(Theme.textMuted)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private var timerPill: some View {
        HStack(spacing: 8) {
            Image(systemName: "clock")
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(vm.timeLeft <= 3 ? Theme.red : Theme.blueLight)
            Text("\(vm.timeLeft)s")
                .font(.clrMono(16, .regular))
                .foregroundColor(vm.timeLeft <= 3 ? Theme.red : Theme.textBright)
                .fixedSize(horizontal: true, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 48).fill(Theme.chip))
        .overlay(RoundedRectangle(cornerRadius: 48).stroke(Theme.strokeLight, lineWidth: 1))
    }

    private var opponentPill: some View {
        HStack(spacing: 8) {
            Image(systemName: vm.bot.avatar)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(Theme.red)
            Text(opponentStateText)
                .font(.clr(13, .semibold))
                .foregroundColor(Theme.textMuted)
                .fixedSize(horizontal: true, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 4)
        .background(RoundedRectangle(cornerRadius: 48).fill(Theme.chip))
        .overlay(RoundedRectangle(cornerRadius: 48).stroke(Theme.strokeLight, lineWidth: 1))
    }

    private var opponentStateText: String {
        if vm.phase == .revealed {
            return (vm.botAnsweredCorrect ?? false) ? "Answered correct" : "Answered wrong"
        }
        return vm.botThinking ? "Thinking…" : "Locked in"
    }

    // MARK: Answer grid
    private var answerGrid: some View {
        let cols = [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)]
        return LazyVGrid(columns: cols, spacing: 8) {
            ForEach(vm.question.options, id: \.self) { option in
                answerButton(option)
            }
        }
    }

    private func answerButton(_ option: String) -> some View {
        let revealed = vm.phase == .revealed
        let isCorrect = option == vm.question.correctAnswer
        let isSelected = option == vm.selected
        var bg = Theme.optionBg
        var border = Theme.stroke
        var fg = Theme.textBright
        if revealed {
            if isCorrect { bg = Theme.green.opacity(0.18); border = Theme.green; fg = Theme.green }
            else if isSelected { bg = Theme.red.opacity(0.18); border = Theme.red; fg = Theme.red }
            else { fg = Theme.textMuted }
        }
        return Button { vm.selectAnswer(option) } label: {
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
        .disabled(revealed)
    }

    // MARK: Round result
    private var roundResultCard: some View {
        CardContainer(padding: 16, fill: Theme.statCard, stroke: Theme.strokeLight) {
            VStack(alignment: .leading, spacing: 8) {
                Text(vm.roundResult)
                    .font(.clr(16, .bold))
                    .foregroundColor(Theme.textBright)
                    .fixedSize(horizontal: false, vertical: true)
                Text(vm.question.explanation)
                    .font(.clr(14, .regular))
                    .foregroundColor(Theme.textSoft)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: Match result
    private var matchResultCard: some View {
        let won = vm.matchResultTitle == "Victory"
        let accent = won ? Theme.green : (vm.matchResultTitle == "Draw" ? Theme.gold : Theme.red)
        return CardContainer(padding: 20) {
            VStack(spacing: 10) {
                Image(systemName: won ? "crown.fill" : "shield.lefthalf.filled")
                    .font(.system(size: 40, weight: .bold))
                    .foregroundColor(accent)
                Text(vm.matchResultTitle.uppercased())
                    .font(.clr(24, .black))
                    .tracking(2)
                    .foregroundColor(accent)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Final score  \(vm.playerScore) – \(vm.botScore)")
                    .font(.clrMono(16, .bold))
                    .foregroundColor(Theme.textBright)
                    .fixedSize(horizontal: true, vertical: true)
                if vm.isRanked {
                    Text("Win streak: \(vm.winStreak)")
                        .font(.clr(13, .medium))
                        .foregroundColor(Theme.textMuted)
                        .fixedSize(horizontal: true, vertical: true)
                }
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: Action panel
    private var actionPanel: some View {
        VStack(spacing: 12) {
            switch vm.phase {
            case .idle:
                HStack(spacing: 16) {
                    OutlineButton(title: "Practice Match") {
                        SoundsManager.shared.playSoundWithHaptic(.action)
                        risk = .low; vm.confidenceMultiplier = 1.0
                        vm.startMatch(ranked: false)
                    }
                    PrimaryButton(title: "Start Duel", systemIcon: "chevron.right") {
                        SoundsManager.shared.playSoundWithHaptic(.action)
                        risk = .low; vm.confidenceMultiplier = 1.0
                        vm.startMatch(ranked: true)
                    }
                }
            case .answering:
                OutlineButton(title: "Waiting for your answer…", enabled: false) {}
            case .revealed:
                PrimaryButton(title: vm.round >= vm.totalRounds ? "See Result" : "Next Round",
                              systemIcon: "arrow.right") {
                    vm.next()
                }
            case .matchOver:
                PrimaryButton(title: "Play Again", systemIcon: "arrow.clockwise") {
                    SoundsManager.shared.playSoundWithHaptic(.action)
                    vm.startMatch(ranked: vm.isRanked)
                }
                OutlineButton(title: "Back to Lobby") {
                    vm.returnToLobby()
                }
            }
            OutlineButton(title: "Leaderboard", systemIcon: "list.number") {
                SoundsManager.shared.playSoundWithHaptic(.navigation)
                showLeaderboard = true
            }
        }
    }

    // MARK: Wiring (inject manager side-effects into the view model)
    private func wireCallbacks() {
        vm.onPlayerCorrect = { _, gained in
            profile.addXP(gained)
            stats.recordAnswer(correct: true, responseTime: 1)
        }
        vm.onPlayerWrong = { q, chosen in
            stats.recordAnswer(correct: false, responseTime: 1)
            mistakes.add(Mistake(
                category: q.bucket,
                mode: "Ranked Arena",
                scenario: q.question,
                userAnswer: chosen,
                correctAnswer: q.correctAnswer,
                explanation: q.explanation,
                questionId: q.id
            ))
        }
        vm.onSessionEnd = { acc, avg, streak, xp, ranked in
            stats.updateBestStreak(streak)
            stats.endSession(SessionData(mode: "arena", accuracy: acc,
                                         averageSpeed: avg, streak: streak, xpEarned: xp))
        }
    }
}

// MARK: - Leaderboard sheet

struct ArenaLeaderboardSheet: View {
    let playerName: String
    let playerRank: String
    let playerXP: Int
    @Environment(\.dismiss) private var dismiss

    private var entries: [ArenaLeaderEntry] {
        var list: [ArenaLeaderEntry] = [
            ArenaLeaderEntry(name: "Vega", rank: "Grandmaster", xp: 21450, isPlayer: false),
            ArenaLeaderEntry(name: "Maverick", rank: "Master", xp: 14200, isPlayer: false),
            ArenaLeaderEntry(name: "Nova", rank: "Master", xp: 12800, isPlayer: false),
            ArenaLeaderEntry(name: "Riptide", rank: "Expert", xp: 8900, isPlayer: false),
            ArenaLeaderEntry(name: "BluffKing", rank: "Expert", xp: 7300, isPlayer: false),
            ArenaLeaderEntry(name: "Cipher", rank: "Sharp", xp: 4100, isPlayer: false),
            ArenaLeaderEntry(name: "Hawkeye", rank: "Skilled", xp: 1800, isPlayer: false),
            ArenaLeaderEntry(name: "Onyx", rank: "Apprentice", xp: 720, isPlayer: false)
        ]
        list.append(ArenaLeaderEntry(name: playerName, rank: playerRank, xp: playerXP, isPlayer: true))
        return list.sorted { $0.xp > $1.xp }
    }

    var body: some View {
        ZStack {
            Theme.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Text("LEADERBOARD")
                        .font(.clr(18, .black))
                        .tracking(2)
                        .foregroundColor(Theme.blueLight)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Theme.textBright)
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 20)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 8) {
                        let ranked = Array(entries.enumerated())
                        ForEach(ranked, id: \.element.id) { idx, entry in
                            leaderRow(position: idx + 1, entry: entry)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 24)
                }
            }
        }
    }

    private func leaderRow(position: Int, entry: ArenaLeaderEntry) -> some View {
        let fill = entry.isPlayer ? Theme.blueBright.opacity(0.18) : Theme.card
        let border = entry.isPlayer ? Theme.blue : Theme.stroke
        return HStack(spacing: 12) {
            Text("\(position)")
                .font(.clrMono(16, .bold))
                .foregroundColor(position <= 3 ? Theme.gold : Theme.textDim)
                .frame(width: 28, alignment: .center)
            VStack(alignment: .leading, spacing: 2) {
                Text(entry.name)
                    .font(.clr(16, .bold))
                    .foregroundColor(entry.isPlayer ? Theme.blueLight : Theme.textBright)
                    .fixedSize(horizontal: false, vertical: true)
                Text(entry.rank.uppercased())
                    .font(.clr(11, .medium))
                    .tracking(1)
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Text("\(entry.xp) XP")
                .font(.clrMono(14, .bold))
                .foregroundColor(Theme.gold)
                .fixedSize(horizontal: true, vertical: true)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .background(RoundedRectangle(cornerRadius: 14).fill(fill))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(border, lineWidth: 1))
    }
}
