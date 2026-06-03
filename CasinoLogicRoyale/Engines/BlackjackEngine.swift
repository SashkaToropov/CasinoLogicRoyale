import Foundation

enum BlackjackAction: String, CaseIterable {
    case hit = "Hit"
    case stand = "Stand"
    case double = "Double"
    case split = "Split"
}

enum BlackjackHandType: String {
    case pair = "Pair"
    case soft = "Soft"
    case hard = "Hard"
}

struct BlackjackHand {
    let playerCards: [PlayingCard]
    let dealerCard: PlayingCard

    // Best player total (Aces as 11 when it doesn't bust)
    var playerTotal: Int { Self.handTotal(playerCards) }
    var isSoft: Bool { Self.handIsSoft(playerCards) }
    var isPair: Bool {
        playerCards.count == 2 && playerCards[0].rank == playerCards[1].rank
    }
    var handType: BlackjackHandType {
        if isPair { return .pair }
        if isSoft { return .soft }
        return .hard
    }

    // Dealer comparison value: face = 10, Ace = 11
    var dealerValue: Int {
        let r = dealerCard.rank
        if r >= 11 && r <= 13 { return 10 }
        if r == 14 { return 11 }
        return r
    }

    var dealerLabel: String { dealerCard.rank == 14 ? "Ace" : "\(dealerValue)" }

    var playerLabel: String {
        if isPair {
            return "Pair of \(playerCards[0].rankLabel)s"
        }
        return "\(handType.rawValue) \(playerTotal)"
    }

    static func cardValue(_ c: PlayingCard) -> Int {
        if c.rank >= 11 && c.rank <= 13 { return 10 }
        if c.rank == 14 { return 11 }
        return c.rank
    }

    static func handTotal(_ cards: [PlayingCard]) -> Int {
        var sum = 0
        var aces = 0
        for c in cards {
            if c.rank == 14 { aces += 1; sum += 11 }
            else { sum += cardValue(c) }
        }
        while sum > 21 && aces > 0 { sum -= 10; aces -= 1 }
        return sum
    }

    static func handIsSoft(_ cards: [PlayingCard]) -> Bool {
        var sum = 0, aces = 0
        for c in cards {
            if c.rank == 14 { aces += 1; sum += 11 }
            else { sum += cardValue(c) }
        }
        // soft if an Ace is still counted as 11 without busting
        var s = sum, a = aces
        while s > 21 && a > 0 { s -= 10; a -= 1 }
        return a > 0
    }
}

enum BlackjackEngine {

    static func deal() -> BlackjackHand {
        var deck = PlayingCard.fullDeck().shuffled()
        let p1 = deck.removeFirst()
        let p2 = deck.removeFirst()
        let d = deck.removeFirst()
        return BlackjackHand(playerCards: [p1, p2], dealerCard: d)
    }

    static func optimalAction(for hand: BlackjackHand) -> BlackjackAction {
        let dv = hand.dealerValue

        // Pair rules
        if hand.isPair {
            let pr = hand.playerCards[0].rank
            let value = BlackjackHand.cardValue(hand.playerCards[0])
            switch true {
            case pr == 14: return .split                 // Aces
            case value == 10: return .stand              // 10/J/Q/K
            case pr == 9: return (2...9).contains(dv) ? .split : .stand
            case pr == 8: return .split
            case pr == 7: return (2...7).contains(dv) ? .split : .hit
            case pr == 6: return (2...6).contains(dv) ? .split : .hit
            case pr == 2 || pr == 3: return (2...7).contains(dv) ? .split : .hit
            default: break  // 4, 5 -> fall through to hard logic
            }
        }

        // Soft rules
        if hand.isSoft {
            let total = hand.playerTotal
            switch total {
            case 20, 19: return .stand
            case 18: return (2...8).contains(dv) ? .stand : .hit
            default: return .hit            // soft 17 or less
            }
        }

        // Hard rules
        let total = hand.playerTotal
        switch total {
        case 17...: return .stand
        case 13...16: return (2...6).contains(dv) ? .stand : .hit
        case 12: return (4...6).contains(dv) ? .stand : .hit
        case 11: return .double
        case 10: return (2...9).contains(dv) ? .double : .hit
        case 9: return (3...6).contains(dv) ? .double : .hit
        default: return .hit               // 8 or less
        }
    }

    // Difficulty + XP for a given hand
    static func difficulty(for hand: BlackjackHand) -> (label: String, xp: Int) {
        if hand.isPair { return ("hard", 220) }
        if hand.isSoft { return ("medium", 150) }
        if hand.playerTotal >= 17 { return ("easy", 100) }
        return ("medium", 150)
    }

    static func insight(for hand: BlackjackHand) -> String {
        let action = optimalAction(for: hand)
        return "Optimal move: \(action.rawValue)"
    }
}
