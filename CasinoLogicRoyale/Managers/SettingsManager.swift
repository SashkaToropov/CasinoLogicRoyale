import Foundation
import Combine

final class SettingsManager: ObservableObject {
    @Published var soundEnabled: Bool {
        didSet { UserDefaults.standard.set(soundEnabled, forKey: Self.soundKey) }
    }

    static let soundKey = "sound_enabled"

    init() {
        let d = UserDefaults.standard
        self.soundEnabled = d.object(forKey: Self.soundKey) as? Bool ?? true
    }
}
