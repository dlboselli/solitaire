import AudioToolbox
import UIKit

@MainActor
final class FeedbackManager {
  static let shared = FeedbackManager()

  var soundEnabled: Bool = true
  var hapticsEnabled: Bool = true

  private let lightImpact = UIImpactFeedbackGenerator(style: .light)
  private let mediumImpact = UIImpactFeedbackGenerator(style: .medium)
  private let rigidImpact = UIImpactFeedbackGenerator(style: .rigid)
  private let notification = UINotificationFeedbackGenerator()

  private init() {
    lightImpact.prepare()
    mediumImpact.prepare()
    rigidImpact.prepare()
    notification.prepare()
  }

  private func playSystemSound(_ id: SystemSoundID) {
    guard soundEnabled else { return }
    AudioServicesPlaySystemSound(id)
  }

  // MARK: - Public API

  func cardPlaced() {
    playSystemSound(1104)
    if hapticsEnabled { mediumImpact.impactOccurred() }
  }

  func cardFlipped() {
    playSystemSound(1103)
    if hapticsEnabled { lightImpact.impactOccurred() }
  }

  func cardDrawn() {
    playSystemSound(1103)
    if hapticsEnabled { lightImpact.impactOccurred() }
  }

  func stockRecycled() {
    playSystemSound(1105)
    if hapticsEnabled { rigidImpact.impactOccurred() }
  }

  func moveUndone() {
    playSystemSound(1100)
    if hapticsEnabled { lightImpact.impactOccurred() }
  }

  func invalidMove() {
    if hapticsEnabled { notification.notificationOccurred(.error) }
  }

  func gameWon() {
    playSystemSound(1335)
    if hapticsEnabled { notification.notificationOccurred(.success) }
  }
}
