import Foundation

enum PersistenceKeys {
  static let settingsJSON = "Solitaire.ud.settings.v1"
  static let playerProgressJSON = "Solitaire.ud.playerProgress.v1"
  static let gameStatsJSON = "Solitaire.ud.gameStats.v2"
  static let gameStatsLegacyV1JSON = "Solitaire.ud.gameStats.v1.migrated"
  static let highScoresJSON = "Solitaire.ud.highScores.v1"
  static let achievementsJSON = "Solitaire.ud.achievements.v1"
  static let hasLaunchedBefore = "Solitaire.ud.hasLaunchedBefore"
}
