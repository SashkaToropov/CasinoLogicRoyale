import Foundation
import Combine

final class MistakesManager: ObservableObject {
    @Published private(set) var mistakes: [Mistake] = []

    private let key = "clr_mistakes_v1"

    init() { load() }

    var totalMistakes: Int { mistakes.count }

    func count(forCategory category: String) -> Int {
        mistakes.filter { $0.category == category }.count
    }

    /// Most common mistake bucket label, or nil if none.
    var mostCommonCategory: String? {
        let grouped = Dictionary(grouping: mistakes, by: { $0.category })
        return grouped.max { $0.value.count < $1.value.count }?.key
    }

    func mistakes(filter category: String?) -> [Mistake] {
        let list = category == nil ? mistakes : mistakes.filter { $0.category == category }
        return list.sorted { $0.timestamp > $1.timestamp }
    }

    func add(_ mistake: Mistake) {
        mistakes.insert(mistake, at: 0)
        save()
    }

    func remove(_ mistake: Mistake) {
        mistakes.removeAll { $0.id == mistake.id }
        save()
    }

    func clearAll() {
        mistakes = []
        save()
    }

    private func save() {
        if let data = try? JSONEncoder().encode(mistakes) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: key),
              let list = try? JSONDecoder().decode([Mistake].self, from: data) else { return }
        mistakes = list
    }
}
