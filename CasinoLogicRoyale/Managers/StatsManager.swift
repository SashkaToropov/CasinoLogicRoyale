import Foundation
import Combine

final class StatsManager: ObservableObject {
    @Published private(set) var sessions: [SessionData] = []
    @Published private(set) var correctAnswers: Int = 0
    @Published private(set) var totalAnswers: Int = 0
    @Published private(set) var bestStreak: Int = 0
    @Published private(set) var gamesPlayed: Int = 0
    @Published private(set) var responseTimes: [Double] = []   // seconds per answer

    private let key = "clr_stats_v1"

    struct Snapshot: Codable {
        var sessions: [SessionData]
        var correctAnswers: Int
        var totalAnswers: Int
        var bestStreak: Int
        var gamesPlayed: Int
        var responseTimes: [Double]
    }

    init() { load() }

    // MARK: Derived metrics
    var accuracy: Double {
        guard totalAnswers > 0 else { return 0 }
        return Double(correctAnswers) / Double(totalAnswers)
    }

    var accuracyPercent: Double { accuracy * 100 }

    var averageSpeed: Double {
        guard !responseTimes.isEmpty else { return 0 }
        return responseTimes.reduce(0, +) / Double(responseTimes.count)
    }

    // Speed score: faster = higher (0...100). 1.5s -> ~100, 15s -> ~0
    var speedScore: Double {
        guard averageSpeed > 0 else { return 0 }
        let score = (15.0 - averageSpeed) / 13.5 * 100.0
        return min(100, max(0, score))
    }

    // Overall single rating per spec: accuracy*0.4 + streak*0.3 + speedScore*0.3
    var overallScore: Double {
        (accuracyPercent * 0.4) + (Double(bestStreak) * 0.3) + (speedScore * 0.3)
    }

    // MARK: Recording
    /// Call once per answered question.
    func recordAnswer(correct: Bool, responseTime: Double) {
        totalAnswers += 1
        if correct { correctAnswers += 1 }
        responseTimes.append(responseTime)
        save()
    }

    func updateBestStreak(_ streak: Int) {
        if streak > bestStreak { bestStreak = streak }
        save()
    }

    /// Call when a mode session ends.
    func endSession(_ session: SessionData) {
        sessions.insert(session, at: 0)
        gamesPlayed += 1
        if session.streak > bestStreak { bestStreak = session.streak }
        save()
    }

    func sessions(forMode mode: String) -> [SessionData] {
        sessions.filter { $0.mode == mode }
    }

    func reset() {
        sessions = []
        correctAnswers = 0
        totalAnswers = 0
        bestStreak = 0
        gamesPlayed = 0
        responseTimes = []
        save()
    }

    // MARK: Persistence
    private func save() {
        let snap = Snapshot(sessions: sessions, correctAnswers: correctAnswers,
                            totalAnswers: totalAnswers, bestStreak: bestStreak,
                            gamesPlayed: gamesPlayed, responseTimes: responseTimes)
        if let data = try? JSONEncoder().encode(snap) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let snap = try? JSONDecoder().decode(Snapshot.self, from: data) else { return }
        sessions = snap.sessions
        correctAnswers = snap.correctAnswers
        totalAnswers = snap.totalAnswers
        bestStreak = snap.bestStreak
        gamesPlayed = snap.gamesPlayed
        responseTimes = snap.responseTimes
    }
}
