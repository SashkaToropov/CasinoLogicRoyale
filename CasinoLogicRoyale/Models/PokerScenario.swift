import Foundation

struct PlayingCard: Codable, Hashable, Identifiable {
    enum Suit: String, Codable, CaseIterable {
        case spades = "♠", hearts = "♥", diamonds = "♦", clubs = "♣"
        var isRed: Bool { self == .hearts || self == .diamonds }
    }
    // rank value 2...14 (14 = Ace)
    let rank: Int
    let suit: Suit

    var id: String { "\(rank)\(suit.rawValue)" }

    var rankLabel: String {
        switch rank {
        case 14: return "A"
        case 13: return "K"
        case 12: return "Q"
        case 11: return "J"
        default: return "\(rank)"
        }
    }

    var label: String { "\(rankLabel)\(suit.rawValue)" }

    static func fullDeck() -> [PlayingCard] {
        var deck: [PlayingCard] = []
        for s in Suit.allCases {
            for r in 2...14 {
                deck.append(PlayingCard(rank: r, suit: s))
            }
        }
        return deck
    }
}

struct PokerScenario: Identifiable, Codable, Hashable {
    let id: UUID
    let holeCards: [PlayingCard]
    let communityCards: [PlayingCard]
    let currentHand: String
    let drawType: String
    let outs: Int
    let flushChance: Double
    let straightChance: Double
    let pairChance: Double
    let strengthLabel: String
    let winningPotential: String
    let timestamp: Date

    init(id: UUID = UUID(),
         holeCards: [PlayingCard],
         communityCards: [PlayingCard],
         currentHand: String,
         drawType: String,
         outs: Int,
         flushChance: Double,
         straightChance: Double,
         pairChance: Double,
         strengthLabel: String,
         winningPotential: String,
         timestamp: Date = Date()) {
        self.id = id
        self.holeCards = holeCards
        self.communityCards = communityCards
        self.currentHand = currentHand
        self.drawType = drawType
        self.outs = outs
        self.flushChance = flushChance
        self.straightChance = straightChance
        self.pairChance = pairChance
        self.strengthLabel = strengthLabel
        self.winningPotential = winningPotential
        self.timestamp = timestamp
    }
}
