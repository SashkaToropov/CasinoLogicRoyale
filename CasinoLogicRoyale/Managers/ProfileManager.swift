import Foundation
import Combine

struct Rank {
    let name: String
    let threshold: Int   // XP required to reach this rank

    static let ladder: [Rank] = [
        Rank(name: "Novice", threshold: 0),
        Rank(name: "Apprentice", threshold: 500),
        Rank(name: "Skilled", threshold: 1500),
        Rank(name: "Sharp", threshold: 3500),
        Rank(name: "Expert", threshold: 7000),
        Rank(name: "Master", threshold: 12000),
        Rank(name: "Grandmaster", threshold: 20000),
    ]

    static func rank(for xp: Int) -> Rank {
        ladder.last { xp >= $0.threshold } ?? ladder[0]
    }

    static func next(for xp: Int) -> Rank? {
        ladder.first { xp < $0.threshold }
    }
}

final class ProfileManager: ObservableObject {
    @Published var nickname: String { didSet { persist() } }
    @Published var avatarSymbol: String { didSet { persist() } }
    @Published var totalXP: Int { didSet { persist() } }

    private let nickKey = "clr_nickname"
    private let avatarKey = "clr_avatar"
    private let xpKey = "clr_total_xp"

    init() {
        let d = UserDefaults.standard
        self.nickname = d.string(forKey: nickKey) ?? "Player 1"
        self.avatarSymbol = d.string(forKey: avatarKey) ?? "person.fill"
        self.totalXP = d.integer(forKey: xpKey)
    }

    var currentRank: Rank { Rank.rank(for: totalXP) }
    var nextRank: Rank? { Rank.next(for: totalXP) }

    // Progress 0...1 toward the next rank
    var rankProgress: Double {
        let current = currentRank.threshold
        guard let next = nextRank else { return 1.0 }
        let span = Double(next.threshold - current)
        guard span > 0 else { return 1.0 }
        return min(1.0, max(0.0, Double(totalXP - current) / span))
    }

    func addXP(_ amount: Int) {
        guard amount > 0 else { return }
        totalXP += amount
    }

    func resetXP() { totalXP = 0 }

    func resetAll() {
        nickname = "Player 1"
        avatarSymbol = "person.fill"
        totalXP = 0
    }

    private func persist() {
        let d = UserDefaults.standard
        d.set(nickname, forKey: nickKey)
        d.set(avatarSymbol, forKey: avatarKey)
        d.set(totalXP, forKey: xpKey)
    }
}
