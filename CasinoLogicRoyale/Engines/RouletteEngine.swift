import Foundation

enum RouletteBet: Hashable {
    case red
    case black
    case odd
    case even
    case dozen(Int)        // 1, 2, 3
    case single(Int)       // 0...36
    case section           // example 6-number section

    var title: String {
        switch self {
        case .red: return "Red"
        case .black: return "Black"
        case .odd: return "Odd"
        case .even: return "Even"
        case .dozen(let d): return "Dozen \(d)"
        case .single(let n): return "Number \(n)"
        case .section: return "6-Number Section"
        }
    }

    // winning numbers count out of 37
    var winningCount: Int {
        switch self {
        case .red, .black, .odd, .even: return 18
        case .dozen: return 12
        case .single: return 1
        case .section: return 6
        }
    }

    var winChance: Double { Double(winningCount) / 37.0 * 100.0 }   // percent

    var payout: Int {
        switch self {
        case .red, .black, .odd, .even: return 1   // 1:1
        case .dozen: return 2                       // 2:1
        case .single: return 35                     // 35:1
        case .section: return 5                     // 5:1
        }
    }

    var payoutLabel: String { "\(payout):1" }
}

enum RouletteRisk: String {
    case low = "Low Risk"
    case medium = "Medium Risk"
    case high = "High Risk"
    case extreme = "Extreme Volatility"

    var color: String {
        switch self {
        case .low: return "00C950"
        case .medium: return "F0B100"
        case .high: return "FF6900"
        case .extreme: return "FB2C36"
        }
    }
}

struct RouletteSpinResult {
    let number: Int
    let isRed: Bool
    let isGreen: Bool
    let won: Bool
}

struct RouletteSessionResult {
    let spins: Int
    let wins: Int
    let losses: Int
    let finalBalance: Int      // net relative to a 0 start (unit stake)
    var winRate: Double { spins > 0 ? Double(wins) / Double(spins) * 100.0 : 0 }
}

enum RouletteEngine {
    // European roulette red numbers
    static let redNumbers: Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]

    static func isRed(_ n: Int) -> Bool { redNumbers.contains(n) }
    static func isGreen(_ n: Int) -> Bool { n == 0 }

    // Default 6-number section used for the "section" bet
    static let sectionNumbers: Set<Int> = [1,2,3,4,5,6]

    static func riskIndex(for bet: RouletteBet) -> Double {
        100.0 - (bet.winChance * 2.0)
    }

    static func risk(for bet: RouletteBet) -> RouletteRisk {
        let idx = riskIndex(for: bet)
        switch idx {
        case 70...: return .low
        case 40..<70: return .medium
        case 15..<40: return .high
        default: return .extreme
        }
    }

    static func isWin(bet: RouletteBet, number: Int) -> Bool {
        switch bet {
        case .red: return isRed(number)
        case .black: return number != 0 && !isRed(number)
        case .odd: return number != 0 && number % 2 == 1
        case .even: return number != 0 && number % 2 == 0
        case .dozen(let d):
            switch d {
            case 1: return (1...12).contains(number)
            case 2: return (13...24).contains(number)
            default: return (25...36).contains(number)
            }
        case .single(let n): return number == n
        case .section: return sectionNumbers.contains(number)
        }
    }

    static func spin(bet: RouletteBet) -> RouletteSpinResult {
        let number = Int.random(in: 0...36)
        return RouletteSpinResult(
            number: number,
            isRed: isRed(number),
            isGreen: isGreen(number),
            won: isWin(bet: bet, number: number)
        )
    }

    static func runSession(bet: RouletteBet, spins: Int) -> RouletteSessionResult {
        var wins = 0, losses = 0, balance = 0
        for _ in 0..<spins {
            let n = Int.random(in: 0...36)
            if isWin(bet: bet, number: n) {
                wins += 1
                balance += bet.payout       // net gain = payout (stake returned + winnings simplified)
            } else {
                losses += 1
                balance -= 1                // lose 1 unit stake
            }
        }
        return RouletteSessionResult(spins: spins, wins: wins, losses: losses, finalBalance: balance)
    }
}
