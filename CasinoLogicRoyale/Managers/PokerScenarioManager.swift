import Foundation
import Combine

final class PokerScenarioManager: ObservableObject {
    @Published private(set) var scenarios: [PokerScenario] = []
    @Published var scenarioCounter: Int = 0

    private let key = "clr_poker_scenarios_v1"
    private let counterKey = "clr_poker_counter"
    private let maxScenarios = 50

    init() {
        load()
        scenarioCounter = UserDefaults.standard.integer(forKey: counterKey)
    }

    func save(_ scenario: PokerScenario) {
        scenarios.insert(scenario, at: 0)
        if scenarios.count > maxScenarios {
            scenarios = Array(scenarios.prefix(maxScenarios))
        }
        persist()
    }

    func incrementCounter() {
        scenarioCounter += 1
        UserDefaults.standard.set(scenarioCounter, forKey: counterKey)
    }

    func clearAll() {
        scenarios = []
        persist()
    }

    private func persist() {
        if let data = try? JSONEncoder().encode(scenarios) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([PokerScenario].self, from: data) else { return }
        scenarios = list
    }
}
