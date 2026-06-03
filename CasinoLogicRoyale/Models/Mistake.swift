import Foundation

struct Mistake: Identifiable, Codable, Hashable {
    let id: UUID
    let category: String        // bucket: poker / blackjack / roulette / general
    let mode: String            // origin module: "Odds Trainer", "Blackjack Table", "Poker Lab"
    let scenario: String        // question text or scenario summary
    let userAnswer: String
    let correctAnswer: String
    let explanation: String
    let timestamp: Date
    let retryAvailable: Bool
    let questionId: Int?        // links back to a TriviaQuestion for retry, if applicable

    init(id: UUID = UUID(),
         category: String,
         mode: String,
         scenario: String,
         userAnswer: String,
         correctAnswer: String,
         explanation: String,
         timestamp: Date = Date(),
         retryAvailable: Bool = true,
         questionId: Int? = nil) {
        self.id = id
        self.category = category
        self.mode = mode
        self.scenario = scenario
        self.userAnswer = userAnswer
        self.correctAnswer = correctAnswer
        self.explanation = explanation
        self.timestamp = timestamp
        self.retryAvailable = retryAvailable
        self.questionId = questionId
    }
}
