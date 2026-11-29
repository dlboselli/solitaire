import Foundation

struct GameStats: Codable {
  var gamesPlayed: Int = 0
  var gamesWon: Int = 0
  var currentStreak: Int = 0
  var bestStreak: Int = 0
  var currentLossStreak: Int = 0
  var totalCardsMovedLifetime: Int = 0
  var totalAcesPlacedLifetime: Int = 0
  var totalScoreLifetime: Int = 0
  var bestTime: Int = 0
  var bestMoves: Int = 0
  var bestScore: Int = 0
  var lastWinDate: String = ""
  var dailyStreak: Int = 0
  var bestDailyStreak: Int = 0
  var lastPlayDate: String = ""

  static let `default` = GameStats()
}

struct GameResult {
  var won: Bool
  var score: Int
  var moves: Int
  var elapsedMs: Int
  var undoCount: Int
  var acesPlaced: Int
}

struct HighScoreEntry: Codable, Identifiable {
  var score: Int
  var moves: Int
  var elapsedMs: Int
  var drawMode: Int
  var date: String
  var id: String { "\(date)-\(score)-\(moves)" }
}

struct UnlockedAchievement: Codable {
  var date: String
}

struct AchievementData: Codable {
  var unlocked: [String: UnlockedAchievement] = [:]
  static let `default` = AchievementData()
}

struct PlayerProgress: Codable {
  var totalXP: Int = 0
  var level: Int = 0
  var unlockedCosmetics: [String] = Self.defaultCosmetics
  var selectedCardBack: String = "cardback_classic"
  var selectedTableTheme: String = "table_classic"
  var selectedCardFace: String = "face_simplified"
  var selectedProfileFrame: String = "frame_none"

  static let defaultCosmetics = [
    "cardback_classic", "table_classic", "face_classic",
    "face_simplified", "frame_none",
  ]
  static let `default` = PlayerProgress()
}
