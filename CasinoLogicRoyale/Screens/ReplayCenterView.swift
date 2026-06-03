import SwiftUI

struct ReplayCenterView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var mistakes: MistakesManager
    @EnvironmentObject var stats: StatsManager

    @State private var filter: ReplayFilter = .all
    @State private var sort: ReplaySort = .newest
    @State private var showClearAlert = false

    // MARK: Filter model
    enum ReplayFilter: String, CaseIterable, Identifiable {
        case all, poker, blackjack, roulette, general
        var id: String { rawValue }

        var title: String {
            switch self {
            case .all: return "All Mistakes"
            case .poker: return "Poker Lab"
            case .blackjack: return "Blackjack"
            case .roulette: return "Roulette"
            case .general: return "General"
            }
        }
        var bucket: String? {
            switch self {
            case .all: return nil
            case .poker: return "poker"
            case .blackjack: return "blackjack"
            case .roulette: return "roulette"
            case .general: return "general"
            }
        }
        var icon: String {
            switch self {
            case .all: return "line.3.horizontal.decrease.circle"
            case .poker: return "suit.spade.fill"
            case .blackjack: return "rectangle.on.rectangle"
            case .roulette: return "circle.circle"
            case .general: return "questionmark.circle"
            }
        }
    }

    enum ReplaySort: String, CaseIterable, Identifiable {
        case newest = "Newest first"
        case oldest = "Oldest first"
        var id: String { rawValue }
    }

    private var visibleMistakes: [Mistake] {
        let list = mistakes.mistakes(filter: filter.bucket)   // newest first
        return sort == .newest ? list : list.reversed()
    }

    var body: some View {
        ZStack {
            ScreenBackground()
            ScrollView(showsIndicators: false) {
                VStack(spacing: 24) {
                    header.padding(.top, 60)

                    if mistakes.mistakes.isEmpty {
                        emptyState
                    } else {
                        VStack(spacing: 24) {
                            sortControl
                            filterCard
                            mistakeList
                        }
                        .padding(.horizontal, 24)
                    }

                    Spacer(minLength: 24)
                }
                .padding(.bottom, 24)
            }
        }
        .navigationBarBackButtonHidden(true)
        .toolbar(.hidden, for: .navigationBar)
        .alert("Clear History?", isPresented: $showClearAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Clear", role: .destructive) {
                SoundsManager.shared.playSoundWithHaptic(.action)
                mistakes.clearAll()
                filter = .all
            }
        } message: {
            Text("This removes all recorded mistakes. Your statistics will not be reset.")
        }
    }

    // MARK: Header — back · title · clear all
    private var header: some View {
        HStack(spacing: 12) {
            CircleIconButton(systemName: "chevron.left") {
                SoundsManager.shared.playSoundWithHaptic(.navigation)
                dismiss()
            }
            Spacer(minLength: 8)
            Text("Mistakes Center")
                .font(.clr(20, .bold))
                .tracking(2)
                .textCase(.uppercase)
                .foregroundColor(Theme.blueLight)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 8)
            Button {
                guard !mistakes.mistakes.isEmpty else { return }
                SoundsManager.shared.playNotificationHaptic(.warning)
                showClearAlert = true
            } label: {
                Text("clear all")
                    .font(.clr(16, .bold))
                    .foregroundColor(mistakes.mistakes.isEmpty ? Theme.textDim : Theme.red)
                    .fixedSize(horizontal: true, vertical: true)
            }
            .disabled(mistakes.mistakes.isEmpty)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Sort dropdown
    private var sortControl: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionLabel(text: "Sort by")
            Menu {
                ForEach(ReplaySort.allCases) { option in
                    Button {
                        SoundsManager.shared.playSoundWithHaptic(.toggle)
                        sort = option
                    } label: {
                        if sort == option { Label(option.rawValue, systemImage: "checkmark") }
                        else { Text(option.rawValue) }
                    }
                }
            } label: {
                HStack {
                    Text(sort.rawValue)
                        .font(.clr(14, .medium))
                        .foregroundColor(Theme.textMuted)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(Theme.textDim)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color.white.opacity(0.05)))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.2), lineWidth: 1))
            }
        }
    }

    // MARK: Filter category card
    private var filterCard: some View {
        CardContainer(padding: 16) {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 8) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Theme.textDim)
                    SectionLabel(text: "Filter Category")
                }
                VStack(spacing: 8) {
                    ForEach(ReplayFilter.allCases) { f in
                        filterRow(f)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func filterRow(_ f: ReplayFilter) -> some View {
        let active = filter == f
        let count: Int = f.bucket == nil ? mistakes.totalMistakes : mistakes.count(forCategory: f.bucket!)
        return Button {
            SoundsManager.shared.playSoundWithHaptic(.toggle)
            filter = f
        } label: {
            HStack(spacing: 12) {
                Image(systemName: f.icon)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(active ? .white : Theme.textMuted)
                Text(f.title)
                    .font(.clr(14, .bold))
                    .foregroundColor(active ? .white : Theme.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 8)
                Text("\(count)")
                    .font(.clr(10, .black))
                    .foregroundColor(active ? .white : Theme.textDim)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(active ? Theme.blue : Theme.chip))
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 14).fill(active ? Theme.blueBright : Theme.card))
            .shadow(color: active ? Color.black.opacity(0.2) : .clear, radius: 10, y: 4)
        }
    }

    // MARK: Mistake list
    private var mistakeList: some View {
        VStack(spacing: 12) {
            if visibleMistakes.isEmpty {
                Text("No mistakes in this category.")
                    .font(.clr(14, .regular))
                    .foregroundColor(Theme.textDim)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                ForEach(visibleMistakes) { mistake in
                    mistakeCard(mistake)
                }
            }
        }
    }

    private func mistakeCard(_ mistake: Mistake) -> some View {
        CardContainer(padding: 24,
                      fill: Theme.blue.opacity(0.05),
                      stroke: Theme.blue.opacity(0.2)) {
            VStack(alignment: .leading, spacing: 12) {
                // Row 1: category pill + date
                HStack(alignment: .center) {
                    HStack(spacing: 8) {
                        Image(systemName: categoryIcon(mistake.category))
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(Color(hex: "FF6467"))
                        Text(mistake.category.uppercased())
                            .font(.clr(12, .bold))
                            .tracking(0.8)
                            .foregroundColor(Color(hex: "FF6467"))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 4)
                            .background(RoundedRectangle(cornerRadius: 4).fill(Color(hex: "FF6467").opacity(0.1)))
                    }
                    Spacer(minLength: 8)
                    Text(dateString(mistake.timestamp))
                        .font(.clr(12, .regular))
                        .foregroundColor(Theme.textPrimary.opacity(0.4))
                        .fixedSize(horizontal: false, vertical: true)
                }

                // Row 2: scenario / board info
                Text(mistake.scenario)
                    .font(.clr(16, .medium))
                    .foregroundColor(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)

                // Row 3: answer comparison
                HStack(alignment: .top, spacing: 16) {
                    answerBox(label: "Your Answer",
                              value: mistake.userAnswer,
                              labelColor: Color(hex: "FF6467"),
                              fill: Theme.red.opacity(0.1),
                              stroke: Theme.red.opacity(0.2))
                    answerBox(label: "Correct Answer",
                              value: mistake.correctAnswer,
                              labelColor: Color(hex: "05DF72"),
                              fill: Theme.green.opacity(0.1),
                              stroke: Theme.green.opacity(0.2))
                }

                // Row 4: explanation (always visible, per design)
                if !mistake.explanation.isEmpty {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: "info.circle")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(Theme.blueLight)
                        Text(mistake.explanation)
                            .font(.clr(14, .regular))
                            .foregroundColor(Theme.textPrimary.opacity(0.6))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.black.opacity(0.2)))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.textPrimary.opacity(0.05), lineWidth: 1))
                }

                // Row 5: action button
                if mistake.retryAvailable, let route = retryRoute(for: mistake) {
                    NavigationLink(value: route) {
                        Text("Retry Challenge")
                            .font(.clr(16, .medium))
                            .foregroundColor(Theme.textSoft)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.strokeLight, lineWidth: 1))
                    }
                    .simultaneousGesture(TapGesture().onEnded {
                        SoundsManager.shared.playSoundWithHaptic(.navigation)
                    })
                } else {
                    Text("Review Mistake")
                        .font(.clr(16, .medium))
                        .foregroundColor(Theme.textDim)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Theme.strokeLight, lineWidth: 1))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func answerBox(label: String, value: String, labelColor: Color,
                           fill: Color, stroke: Color) -> some View {
        VStack(spacing: 4) {
            Text(label)
                .font(.clr(12, .regular))
                .foregroundColor(labelColor)
                .fixedSize(horizontal: false, vertical: true)
            Text(value)
                .font(.clr(14, .bold))
                .foregroundColor(Theme.textPrimary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .padding(.horizontal, 8)
        .background(RoundedRectangle(cornerRadius: 8).fill(fill))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(stroke, lineWidth: 1))
    }

    // MARK: Empty state
    private var emptyState: some View {
        CardContainer(padding: 32,
                      fill: Theme.blue.opacity(0.05),
                      stroke: Theme.blue.opacity(0.2)) {
            VStack(spacing: 12) {
                Image(systemName: "checkmark.seal")
                    .font(.system(size: 44, weight: .regular))
                    .foregroundColor(Theme.textDim)
                Text("No mistakes recorded yet")
                    .font(.clr(16, .bold))
                    .foregroundColor(Theme.textBright)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Text("Start training! Every mistake you make will appear here so you can review and learn from it.")
                    .font(.clr(14, .regular))
                    .foregroundColor(Theme.textMuted)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, 24)
    }

    // MARK: Helpers
    private func categoryIcon(_ bucket: String) -> String {
        switch bucket {
        case "poker": return "suit.spade.fill"
        case "blackjack": return "rectangle.on.rectangle"
        case "roulette": return "circle.circle"
        default: return "questionmark.circle"
        }
    }

    private func retryRoute(for mistake: Mistake) -> Route? {
        switch mistake.mode {
        case "Odds Trainer", "Ranked Arena": return .oddsTrainer
        case "Blackjack Table": return .blackjack
        case "Poker Lab": return .pokerLab
        case "Roulette Analyzer": return .roulette
        default: return nil
        }
    }

    private func dateString(_ date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "dd.MM.yyyy"
        return fmt.string(from: date)
    }
}
