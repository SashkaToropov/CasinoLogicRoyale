import Foundation

struct TriviaQuestion: Identifiable, Codable, Hashable {
    let id: Int
    let category: String      // e.g. "poker probability"
    let difficulty: String    // easy / medium / hard
    let question: String
    let options: [String]
    let correctAnswer: String
    let explanation: String
    let baseXP: Int

    // Coarse category bucket used by the Mistakes Center grouping
    var bucket: String {
        let c = category.lowercased()
        if c.contains("poker") { return "poker" }
        if c.contains("blackjack") { return "blackjack" }
        if c.contains("roulette") { return "roulette" }
        if c.contains("risk") { return "roulette" }
        return "general"
    }
}
