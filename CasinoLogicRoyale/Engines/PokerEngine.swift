import Foundation

struct PokerAnalysis {
    var currentHand: String
    var handRank: Int          // 1...9
    var drawType: String       // "Flush draw" / "Straight draw" / "Pair draw" / "No draw"
    var outs: Int
    var flushChance: Double     // percent 0...100
    var straightChance: Double
    var pairChance: Double
    var handScore: Int         // 0...100
    var strengthLabel: String
    var winningPotential: String   // Low / Medium / High
    var winningPotentialValue: Double
}

enum PokerEngine {

    // MARK: - Public
    static func analyze(hole: [PlayingCard], community: [PlayingCard]) -> PokerAnalysis {
        let cards = hole + community
        let (handName, rank) = evaluate(cards)

        // STEP 2 — outs
        let flushOuts = flushDrawOuts(cards)
        let straightOuts = straightDrawOuts(cards)
        let pairOuts = pairImprovementOuts(hole: hole, all: cards, rank: rank)

        // Determine primary draw
        let drawType: String
        let primaryOuts: Int
        if flushOuts > 0 {
            drawType = "Flush draw"; primaryOuts = flushOuts
        } else if straightOuts > 0 {
            drawType = "Straight draw"; primaryOuts = straightOuts
        } else if pairOuts > 0 && rank < 2 {
            drawType = "Pair draw"; primaryOuts = pairOuts
        } else {
            drawType = "No draw"; primaryOuts = max(flushOuts, max(straightOuts, pairOuts))
        }

        // STEP 3 — probabilities
        let flushChance = improveProbability(outs: flushOuts, community: community)
        let straightChance = improveProbability(outs: straightOuts, community: community)
        let pairChance = improveProbability(outs: pairOuts, community: community)

        // STEP 4 — hand score (0...100)
        let positionBonus: Int
        switch community.count {
        case ...3: positionBonus = 5
        case 4: positionBonus = 2
        default: positionBonus = 0
        }
        let rawScore = (rank * 10) + (primaryOuts * 2) + positionBonus
        let handScore = min(100, max(0, rawScore))
        let strengthLabel = strength(for: handScore)

        // STEP 5 — winning potential
        let wpRaw = (Double(handScore) * 0.7) + (Double(primaryOuts) * 1.5)
        let wp = min(100, max(0, wpRaw))
        let wpLabel: String
        switch wp {
        case ..<41: wpLabel = "Low"
        case 41..<71: wpLabel = "Medium"
        default: wpLabel = "High"
        }

        return PokerAnalysis(
            currentHand: handName,
            handRank: rank,
            drawType: drawType,
            outs: primaryOuts,
            flushChance: flushChance,
            straightChance: straightChance,
            pairChance: pairChance,
            handScore: handScore,
            strengthLabel: strengthLabel,
            winningPotential: wpLabel,
            winningPotentialValue: wp
        )
    }

    static func quickHand() -> (hole: [PlayingCard], community: [PlayingCard]) {
        var deck = PlayingCard.fullDeck().shuffled()
        let hole = Array(deck.prefix(2)); deck.removeFirst(2)
        let communityCount = Int.random(in: 0...5)
        let community = Array(deck.prefix(communityCount))
        return (hole, community)
    }

    // MARK: - Hand evaluation
    static func evaluate(_ cards: [PlayingCard]) -> (name: String, rank: Int) {
        guard !cards.isEmpty else { return ("No cards", 0) }

        let rankCounts = Dictionary(grouping: cards, by: { $0.rank }).mapValues { $0.count }
        let suitCounts = Dictionary(grouping: cards, by: { $0.suit }).mapValues { $0.count }

        let hasFlush = suitCounts.values.contains { $0 >= 5 }
        let flushSuit = suitCounts.first { $0.value >= 5 }?.key
        let straightHigh = bestStraightHigh(ranks: Set(cards.map { $0.rank }))
        let hasStraight = straightHigh != nil

        var straightFlush = false
        if let fs = flushSuit {
            let suited = Set(cards.filter { $0.suit == fs }.map { $0.rank })
            straightFlush = bestStraightHigh(ranks: suited) != nil
        }

        let counts = rankCounts.values.sorted(by: >)
        let hasFour = counts.contains(4)
        let trips = counts.filter { $0 == 3 }.count
        let pairs = counts.filter { $0 == 2 }.count

        if straightFlush { return ("Straight Flush", 9) }
        if hasFour { return ("Four of a Kind", 8) }
        if trips >= 1 && (pairs >= 1 || trips >= 2) { return ("Full House", 7) }
        if hasFlush { return ("Flush", 6) }
        if hasStraight { return ("Straight", 5) }
        if trips >= 1 { return ("Three of a Kind", 4) }
        if pairs >= 2 { return ("Two Pair", 3) }
        if pairs == 1 { return ("Pair", 2) }
        return ("High Card", 1)
    }

    // Highest card that completes a 5-card straight, considering Ace as 1 or 14
    private static func bestStraightHigh(ranks: Set<Int>) -> Int? {
        var present = ranks
        if present.contains(14) { present.insert(1) }   // Ace low
        var best: Int? = nil
        for high in 5...14 {
            let needed = (high - 4 ... high)
            if needed.allSatisfy({ present.contains($0) }) {
                best = high
            }
        }
        return best
    }

    // MARK: - Outs
    private static func flushDrawOuts(_ cards: [PlayingCard]) -> Int {
        let suitCounts = Dictionary(grouping: cards, by: { $0.suit }).mapValues { $0.count }
        // Already made flush -> no draw needed
        if suitCounts.values.contains(where: { $0 >= 5 }) { return 0 }
        if suitCounts.values.contains(4) { return 13 - 4 } // 9 outs
        return 0
    }

    private static func straightDrawOuts(_ cards: [PlayingCard]) -> Int {
        var present = Set(cards.map { $0.rank })
        if present.contains(14) { present.insert(1) }
        if bestStraightHigh(ranks: Set(cards.map { $0.rank })) != nil { return 0 } // made

        // Count distinct ranks that complete a straight if added
        var completing = Set<Int>()
        for candidate in 1...14 {
            if present.contains(candidate) { continue }
            var test = present; test.insert(candidate)
            if bestStraightHigh(ranks: test) != nil {
                completing.insert(candidate == 1 ? 14 : candidate)
            }
        }
        // open-ended completes on 2 ranks (8 outs), gutshot on 1 rank (4 outs)
        if completing.count >= 2 { return 8 }
        if completing.count == 1 { return 4 }
        return 0
    }

    private static func pairImprovementOuts(hole: [PlayingCard], all: [PlayingCard], rank: Int) -> Int {
        // Only meaningful when we don't yet have a pair or better
        guard rank < 2 else { return 0 }
        let allCounts = Dictionary(grouping: all, by: { $0.rank }).mapValues { $0.count }
        var outs = 0
        for c in Set(hole.map { $0.rank }) {
            let have = allCounts[c] ?? 0
            outs += max(0, 4 - have)
        }
        return outs
    }

    // MARK: - Probability
    private static func improveProbability(outs: Int, community: [PlayingCard]) -> Double {
        guard outs > 0 else { return 0 }
        switch community.count {
        case ...3: // flop or earlier -> two cards to come
            let p = 1.0 - ((47.0 - Double(outs)) / 47.0) * ((46.0 - Double(outs)) / 46.0)
            return p * 100.0
        case 4: // turn -> one card
            return (Double(outs) / 46.0) * 100.0
        default: // river -> no cards
            return 0
        }
    }

    private static func strength(for score: Int) -> String {
        switch score {
        case ...20: return "Weak Position"
        case 21...40: return "Low Outs"
        case 41...65: return "Medium Draw"
        case 66...85: return "Strong Draw"
        default: return "Premium Hand"
        }
    }
}
