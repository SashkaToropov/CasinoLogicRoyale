import Foundation
import AVFoundation
import UIKit

final class SoundsManager {
    static let shared = SoundsManager()

    enum SoundEffect: String {
        case navigation
        case correct
        case wrong
        case toggle
        case launch
        case action
        case save
        case spin
    }

    private init() {
        setupAudioSession()
    }

    private func setupAudioSession() {
        do {
            try AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default)
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("Audio session error: \(error)")
        }
    }

    private var isSoundEnabled: Bool {
        UserDefaults.standard.object(forKey: "sound_enabled") as? Bool ?? true
    }

    func playSound(_ sound: SoundEffect) {
        guard isSoundEnabled else { return }
        switch sound {
        case .navigation: playSystemSound(1104)
        case .correct:    playSystemSound(1025)
        case .wrong:      playSystemSound(1053)
        case .toggle:     playSystemSound(1104)
        case .launch:     playSystemSound(1113)
        case .action:     playSystemSound(1113)
        case .save:       playSystemSound(1105)
        case .spin:       playSystemSound(1157)
        }
    }

    func playHaptic(style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        guard isSoundEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    func playNotificationHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard isSoundEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }

    func playSoundWithHaptic(_ sound: SoundEffect,
                             style: UIImpactFeedbackGenerator.FeedbackStyle = .light) {
        playSound(sound)
        playHaptic(style: style)
    }

    private func playSystemSound(_ soundID: SystemSoundID) {
        AudioServicesPlaySystemSound(soundID)
    }
}
