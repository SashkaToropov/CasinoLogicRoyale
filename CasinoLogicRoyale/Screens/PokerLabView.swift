import SwiftUI

struct PokerLabView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var scenarios: PokerScenarioManager

    // Hand state
    @State private var hole: [PlayingCard] = []        // up to 2
    @State private var community: [PlayingCard] = []   // up to 5
    @State private var analysis: PokerAnalysis? = nil
    @State private var saved = false

    // Card picker
    @State private var pickerTarget: PokerLabSlot? = nil

    private var allCards: [PlayingCard] { hole + community }
    private var canAnalyze: Bool { allCards.count >= 2 }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header
                    tableCard
                    actionRow
                    analysisCard
                    Spacer(minLength: 24)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $pickerTarget) { target in
            PokerLabCardPicker(used: allCards) { card in
                place(card, at: target)
            }
        }
    }

    // MARK: - Header
    private var header: some View {
        ModeHeader(onBack: {
            SoundsManager.shared.playSoundWithHaptic(.navigation)
            dismiss()
        }) {
            HStack(spacing: 12) {
                if let a = analysis {
                    StatChip(systemIcon: "bolt.fill", iconColor: strengthColor(a),
                             text: a.strengthLabel, textColor: strengthColor(a))
                } else {
                    StatChip(systemIcon: "bolt.fill", iconColor: Theme.textDim,
                             text: "Awaiting", textColor: Theme.textDim)
                }
                StatChip(systemIcon: "chart.bar.fill", iconColor: Theme.blueLight,
                         text: "\(scenarios.scenarioCounter)", mono: true)
            }
        }
        .padding(.top, 60)
    }

    // MARK: - Poker table card
    private var tableCard: some View {
        ZStack {
            // Wood rail
            RoundedRectangle(cornerRadius: 100)
                .strokeBorder(Color(hex: "2C1D12"), lineWidth: 11)
                .padding(8)
            // Felt
            RoundedRectangle(cornerRadius: 90)
                .fill(
                    RadialGradient(
                        colors: [Color(hex: "165234"), Color(hex: "0F241A")],
                        center: .center, startRadius: 20, endRadius: 220)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 90)
                        .strokeBorder(Color.white.opacity(0.05), lineWidth: 1.3)
                        .padding(34)
                )
                .padding(14)

            VStack(spacing: 28) {
                // Community row
                VStack(spacing: 12) {
                    Text("COMMUNITY CARDS")
                        .font(.clr(10, .black)).tracking(2)
                        .foregroundColor(Color.white.opacity(0.3))
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) {
                        ForEach(0..<5, id: \.self) { i in
                            PokerLabCardSlot(
                                card: i < community.count ? community[i] : nil,
                                width: 50, height: 72,
                                onTap: {
                                    if i == community.count {
                                        pickerTarget = .community
                                        SoundsManager.shared.playHaptic()
                                    }
                                })
                        }
                    }
                }
                // Hole row
                VStack(spacing: 12) {
                    Text("YOUR HAND")
                        .font(.clr(10, .black)).tracking(2)
                        .foregroundColor(Theme.blueLight.opacity(0.5))
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 16) {
                        ForEach(0..<2, id: \.self) { i in
                            PokerLabCardSlot(
                                card: i < hole.count ? hole[i] : nil,
                                width: 72, height: 100,
                                onTap: {
                                    if i == hole.count {
                                        pickerTarget = .hole
                                        SoundsManager.shared.playHaptic()
                                    }
                                })
                        }
                    }
                }
            }
            .padding(.vertical, 36)
        }
        .frame(height: 400)
        .padding(.horizontal, 24)
    }

    // MARK: - Action row
    private var actionRow: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                OutlineButton(title: "Reset", enabled: !allCards.isEmpty) {
                    reset()
                }
                .frame(width: 110)

                PrimaryButton(title: "Quick Scenario", systemIcon: "shuffle",
                              fill: Theme.gold) {
                    quickScenario()
                }
            }
            PrimaryButton(title: "Analyze Hand", enabled: canAnalyze, fill: Theme.blueBright) {
                analyzeHand()
            }
            if saved {
                Text("Scenario saved to your vault")
                    .font(.clr(12, .semibold))
                    .foregroundColor(Theme.green)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Analysis card
    @ViewBuilder
    private var analysisCard: some View {
        if let a = analysis {
            resultPanel(a)
        } else {
            emptyPanel
        }
    }

    private var emptyPanel: some View {
        CardContainer(padding: 32, fill: Theme.blue.opacity(0.05),
                      stroke: Theme.blue.opacity(0.2)) {
            VStack(spacing: 12) {
                Image(systemName: "wand.and.stars")
                    .font(.system(size: 40, weight: .light))
                    .foregroundColor(Theme.textDim.opacity(0.4))
                Text("Awaiting Data")
                    .font(.clr(18, .bold))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Select your cards and community cards to start the probability analysis engine.")
                    .font(.clr(14, .regular))
                    .foregroundColor(Theme.textDim)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24)
    }

    private func resultPanel(_ a: PokerAnalysis) -> some View {
        let potentialColor = winColor(a.winningPotential)
        return CardContainer(padding: 20, fill: Theme.blue.opacity(0.05),
                             stroke: Theme.blue.opacity(0.2)) {
            VStack(alignment: .leading, spacing: 16) {
                // Title + potential
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(a.currentHand)
                            .font(.clr(22, .black))
                            .foregroundColor(Theme.textPrimary)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(a.strengthLabel)
                            .font(.clr(12, .bold))
                            .foregroundColor(Theme.blueLight)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("POTENTIAL")
                            .font(.clr(9, .black)).tracking(1)
                            .foregroundColor(Theme.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(a.winningPotential)
                            .font(.clr(18, .black))
                            .foregroundColor(potentialColor)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }

                // Stat items: Outs / Draw type
                HStack(spacing: 12) {
                    statItem(label: "Outs Available", value: "\(a.outs)")
                    statItem(label: "Draw Type", value: a.drawType)
                }

                // Probabilities block
                VStack(alignment: .leading, spacing: 12) {
                    Text("PROBABILITIES")
                        .font(.clr(11, .black)).tracking(1)
                        .foregroundColor(Theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, 2)
                    probRow("Flush Chance", a.flushChance)
                    probRow("Straight Chance", a.straightChance)
                    probRow("Pair Chance", a.pairChance)
                }
                .padding(.top, 4)
                .overlay(Rectangle().fill(Theme.stroke).frame(height: 1), alignment: .top)

                // Outs caption
                Text("\(a.outs) outs available")
                    .font(.clr(13, .medium))
                    .foregroundColor(Theme.textDim)
                    .fixedSize(horizontal: false, vertical: true)

                OutlineButton(title: saved ? "Saved" : "Save Scenario",
                              systemIcon: "bookmark.fill", enabled: !saved) {
                    saveScenario(a)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 24)
    }

    private func statItem(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(.clr(9, .black)).tracking(1)
                .foregroundColor(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.clr(16, .bold))
                .foregroundColor(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(RoundedRectangle(cornerRadius: 14).fill(Theme.statCard))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Theme.stroke, lineWidth: 1))
    }

    private func probRow(_ label: String, _ value: Double) -> some View {
        HStack {
            Text(label)
                .font(.clr(14, .regular))
                .foregroundColor(Theme.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Text(pct(value))
                .font(.clrMono(14, .bold))
                .foregroundColor(Theme.textPrimary)
                .fixedSize(horizontal: true, vertical: true)
        }
    }

    // MARK: - Logic
    private func place(_ card: PlayingCard, at target: PokerLabSlot) {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) {
            switch target {
            case .hole:
                if hole.count < 2 { hole.append(card) }
            case .community:
                if community.count < 5 { community.append(card) }
            }
        }
        saved = false
        SoundsManager.shared.playSound(.action)
    }

    private func analyzeHand() {
        guard canAnalyze else { return }
        SoundsManager.shared.playSoundWithHaptic(.action)
        withAnimation(.easeInOut(duration: 0.25)) {
            analysis = PokerEngine.analyze(hole: hole, community: community)
        }
        saved = false
    }

    private func quickScenario() {
        SoundsManager.shared.playSound(.spin)
        SoundsManager.shared.playHaptic()
        let hand = PokerEngine.quickHand()
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) {
            hole = hand.hole
            community = hand.community
            analysis = PokerEngine.analyze(hole: hand.hole, community: hand.community)
        }
        scenarios.incrementCounter()
        saved = false
    }

    private func saveScenario(_ a: PokerAnalysis) {
        SoundsManager.shared.playSoundWithHaptic(.save)
        let scenario = PokerScenario(
            holeCards: hole,
            communityCards: community,
            currentHand: a.currentHand,
            drawType: a.drawType,
            outs: a.outs,
            flushChance: a.flushChance,
            straightChance: a.straightChance,
            pairChance: a.pairChance,
            strengthLabel: a.strengthLabel,
            winningPotential: a.winningPotential
        )
        scenarios.save(scenario)
        withAnimation { saved = true }
    }

    private func reset() {
        SoundsManager.shared.playSoundWithHaptic(.navigation)
        withAnimation(.easeInOut(duration: 0.25)) {
            hole = []
            community = []
            analysis = nil
            saved = false
        }
    }

    // MARK: - Helpers
    private func pct(_ v: Double) -> String { "\(Int(v.rounded()))%" }

    private func winColor(_ s: String) -> Color {
        switch s {
        case "High": return Theme.green
        case "Medium": return Theme.gold
        default: return Theme.red
        }
    }

    private func strengthColor(_ a: PokerAnalysis) -> Color {
        switch a.handScore {
        case ...30: return Theme.textMuted
        case 31...65: return Theme.gold
        default: return Theme.green
        }
    }
}

// MARK: - Slot target
private enum PokerLabSlot: String, Identifiable {
    case hole, community
    var id: String { rawValue }
}

// MARK: - Card slot view
private struct PokerLabCardSlot: View {
    let card: PlayingCard?
    let width: CGFloat
    let height: CGFloat
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack {
                if let card = card {
                    PokerLabCardFace(card: card)
                        .transition(.scale.combined(with: .opacity))
                } else {
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(style: StrokeStyle(lineWidth: 1.3, dash: [3, 2]))
                        .foregroundColor(Color.white.opacity(0.22))
                        .overlay(
                            Text("+")
                                .font(.clr(20, .black))
                                .foregroundColor(Color.white.opacity(0.25))
                        )
                }
            }
            .frame(width: width, height: height)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Card face (rendered with shapes)
private struct PokerLabCardFace: View {
    let card: PlayingCard

    private var color: Color { card.suit.isRed ? Theme.red : Color(hex: "0F172B") }

    var body: some View {
        RoundedRectangle(cornerRadius: 10)
            .fill(Color.white)
            .overlay(
                VStack {
                    HStack {
                        VStack(spacing: 0) {
                            Text(card.rankLabel)
                                .font(.clr(15, .black))
                            Text(card.suit.rawValue)
                                .font(.system(size: 12))
                        }
                        .foregroundColor(color)
                        Spacer(minLength: 0)
                    }
                    Spacer(minLength: 0)
                    Text(card.suit.rawValue)
                        .font(.system(size: 22))
                        .foregroundColor(color)
                    Spacer(minLength: 0)
                }
                .padding(6)
            )
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.black.opacity(0.15), lineWidth: 1))
            .shadow(color: .black.opacity(0.3), radius: 4, x: 0, y: 2)
    }
}

// MARK: - Card picker sheet
private struct PokerLabCardPicker: View {
    @Environment(\.dismiss) private var dismiss
    let used: [PlayingCard]
    let onPick: (PlayingCard) -> Void

    private let suits: [PlayingCard.Suit] = [.spades, .hearts, .diamonds, .clubs]
    private let ranks = Array((2...14).reversed())

    var body: some View {
        ZStack {
            ScreenBackground()
            VStack(spacing: 16) {
                HStack {
                    Text("Select a Card")
                        .font(.clr(20, .bold))
                        .foregroundColor(Theme.textBright)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    CircleIconButton(systemName: "xmark") { dismiss() }
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)

                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        ForEach(suits, id: \.self) { suit in
                            VStack(alignment: .leading, spacing: 8) {
                                Text("\(suit.rawValue) \(suitName(suit))")
                                    .font(.clr(12, .black)).tracking(1)
                                    .foregroundColor(suit.isRed ? Theme.red : Theme.textSoft)
                                    .fixedSize(horizontal: false, vertical: true)
                                let cols = [GridItem(.adaptive(minimum: 48), spacing: 8)]
                                LazyVGrid(columns: cols, spacing: 8) {
                                    ForEach(ranks, id: \.self) { rank in
                                        let card = PlayingCard(rank: rank, suit: suit)
                                        let isUsed = used.contains(card)
                                        Button {
                                            onPick(card)
                                            dismiss()
                                        } label: {
                                            pickerCell(card)
                                                .opacity(isUsed ? 0.25 : 1)
                                        }
                                        .disabled(isUsed)
                                    }
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                    .padding(.bottom, 32)
                }
            }
        }
    }

    private func pickerCell(_ card: PlayingCard) -> some View {
        let c = card.suit.isRed ? Theme.red : Color(hex: "0F172B")
        return VStack(spacing: 0) {
            Text(card.rankLabel).font(.clr(15, .black))
            Text(card.suit.rawValue).font(.system(size: 11))
        }
        .foregroundColor(c)
        .frame(width: 48, height: 60)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.strokeLight, lineWidth: 1))
    }

    private func suitName(_ s: PlayingCard.Suit) -> String {
        switch s {
        case .spades: return "SPADES"
        case .hearts: return "HEARTS"
        case .diamonds: return "DIAMONDS"
        case .clubs: return "CLUBS"
        }
    }
}
