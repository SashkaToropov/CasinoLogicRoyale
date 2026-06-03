import Foundation

struct SessionData: Identifiable, Codable, Hashable {
    let id: UUID
    let mode: String            // "odds" / "blackjack" / "poker" / "roulette" / "arena"
    let accuracy: Double        // 0...1 for this session
    let averageSpeed: Double    // seconds per answer
    let streak: Int             // best streak in session
    let xpEarned: Int
    let timestamp: Date

    init(id: UUID = UUID(),
         mode: String,
         accuracy: Double,
         averageSpeed: Double,
         streak: Int,
         xpEarned: Int,
         timestamp: Date = Date()) {
        self.id = id
        self.mode = mode
        self.accuracy = accuracy
        self.averageSpeed = averageSpeed
        self.streak = streak
        self.xpEarned = xpEarned
        self.timestamp = timestamp
    }
}
