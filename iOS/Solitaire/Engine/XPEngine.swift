import Foundation

struct XPBreakdown {
  var base: Int = 10
  var winBonus: Int = 0
  var perfectBonus: Int = 0
  var speedBonus: Int = 0
  var movesBonus: Int = 0
  var scoreBonus: Int = 0
  var streakBonus: Int = 0
  var firstWinBonus: Int = 0
  var total: Int = 0
}

struct LevelInfo {
  var level: Int
  var currentLevelXP: Int
  var nextLevelXP: Int
}

enum XPEngine {
  static func calculateXP(
    result: GameResult,
    stats: GameStats,
    previousStats: GameStats,
    isFirstWinToday: Bool
  ) -> XPBreakdown {
    var b = XPBreakdown()

    if result.won {
      b.winBonus = 25

      if result.undoCount == 0 {
        b.perfectBonus = 15
      }
      if previousStats.bestTime > 0, result.elapsedMs < previousStats.bestTime {
        b.speedBonus = 10
      }
      if previousStats.bestMoves > 0, result.moves < previousStats.bestMoves {
        b.movesBonus = 10
      }
      if previousStats.bestScore > 0, result.score > previousStats.bestScore {
        b.scoreBonus = 10
      }
      b.streakBonus = min(stats.currentStreak * 2, 50)
      if isFirstWinToday {
        b.firstWinBonus = 50
      }
    }

    b.total = b.base + b.winBonus + b.perfectBonus
      + b.speedBonus + b.movesBonus + b.scoreBonus
      + b.streakBonus + b.firstWinBonus
    return b
  }

  static func xpForLevel(_ level: Int) -> Int {
    level * 100
  }

  static func totalXPForLevel(_ level: Int) -> Int {
    guard level >= 1 else { return 0 }
    var total = 0
    for i in 1...level { total += xpForLevel(i) }
    return total
  }

  static func getLevelFromTotalXP(_ totalXP: Int) -> LevelInfo {
    var level = 0
    var remaining = totalXP
    while true {
      let needed = xpForLevel(level + 1)
      if remaining < needed {
        return LevelInfo(level: level, currentLevelXP: remaining, nextLevelXP: needed)
      }
      remaining -= needed
      level += 1
    }
  }
}
