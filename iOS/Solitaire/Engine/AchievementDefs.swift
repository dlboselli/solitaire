import Foundation

enum AchievementCategory: String, CaseIterable {
  case perGame = "per_game"
  case streaks
  case daily
  case milestones
}

struct AchievementDef: Identifiable {
  var id: String
  var name: String
  var description: String
  var icon: String
  var category: AchievementCategory
}

private struct AchievementEntry {
  var def: AchievementDef
  var check: (CheckContext) -> Bool
}

private struct CheckContext {
  var stats: GameStats
  var result: GameResult
  var previousStats: GameStats
  var isFirstWinToday: Bool
}

private let achievements: [AchievementEntry] = {
  var list = [AchievementEntry]()

  // Per-game badges
  list.append(AchievementEntry(
    def: AchievementDef(id: "perfect_game", name: "Perfect Game", description: "Win without using undo", icon: "diamond.fill", category: .perGame),
    check: { $0.result.won && $0.result.undoCount == 0 }
  ))
  list.append(AchievementEntry(
    def: AchievementDef(id: "speed_medal", name: "Speed Demon", description: "Beat your personal best time", icon: "bolt.fill", category: .perGame),
    check: { $0.result.won && $0.previousStats.bestTime > 0 && $0.result.elapsedMs < $0.previousStats.bestTime }
  ))
  list.append(AchievementEntry(
    def: AchievementDef(id: "fewest_moves", name: "Efficiency Expert", description: "Beat your personal best move count", icon: "scope", category: .perGame),
    check: { $0.result.won && $0.previousStats.bestMoves > 0 && $0.result.moves < $0.previousStats.bestMoves }
  ))
  list.append(AchievementEntry(
    def: AchievementDef(id: "top_score", name: "High Roller", description: "Beat your personal best score", icon: "crown.fill", category: .perGame),
    check: { $0.result.won && $0.previousStats.bestScore > 0 && $0.result.score > $0.previousStats.bestScore }
  ))

  // Streaks
  for n in [3, 5, 10, 25, 50] {
    list.append(AchievementEntry(
      def: AchievementDef(
        id: "streak_\(n)", name: "\(n)-Win Streak",
        description: "Win \(n) games in a row",
        icon: n >= 25 ? "flame.fill" : "trophy.fill",
        category: .streaks
      ),
      check: { $0.stats.currentStreak >= n }
    ))
  }

  list.append(AchievementEntry(
    def: AchievementDef(id: "comeback_win", name: "Comeback King", description: "Win after losing 5+ games in a row", icon: "hand.thumbsup.fill", category: .streaks),
    check: { $0.result.won && $0.previousStats.currentLossStreak >= 5 }
  ))

  // Daily
  list.append(AchievementEntry(
    def: AchievementDef(id: "first_win_today", name: "First Win of the Day", description: "Win your first game today", icon: "sun.max.fill", category: .daily),
    check: { $0.result.won && $0.isFirstWinToday }
  ))

  let dailyMilestones: [(Int, String)] = [
    (7, "Week Warrior"), (30, "Monthly Master"), (100, "Century Player"), (365, "Year Champion"),
  ]
  for (n, name) in dailyMilestones {
    list.append(AchievementEntry(
      def: AchievementDef(
        id: "daily_\(n)", name: name,
        description: "Maintain a \(n)-day win streak",
        icon: n >= 100 ? "star.fill" : "calendar",
        category: .daily
      ),
      check: { $0.stats.dailyStreak >= n }
    ))
  }

  // Milestones — Games Won
  for n in [10, 50, 100, 500, 1000] {
    list.append(AchievementEntry(
      def: AchievementDef(
        id: "won_\(n)", name: "\(n) Wins",
        description: "Win \(n) games",
        icon: n >= 500 ? "medal.fill" : "checkmark.circle.fill",
        category: .milestones
      ),
      check: { $0.stats.gamesWon >= n }
    ))
  }

  // Milestones — Games Played
  for n in [10, 50, 100, 500, 1000] {
    list.append(AchievementEntry(
      def: AchievementDef(
        id: "played_\(n)", name: "\(n) Games",
        description: "Play \(n) games",
        icon: "suit.spade.fill",
        category: .milestones
      ),
      check: { $0.stats.gamesPlayed >= n }
    ))
  }

  // Milestones — Cards Moved
  for n in [1000, 5000, 10000, 50000, 100000] {
    let label = n >= 1000 ? "\(n / 1000)K" : "\(n)"
    list.append(AchievementEntry(
      def: AchievementDef(
        id: "cards_\(n)", name: "\(label) Cards",
        description: "Move \(n.formatted()) cards total",
        icon: "rectangle.stack.fill",
        category: .milestones
      ),
      check: { $0.stats.totalCardsMovedLifetime >= n }
    ))
  }

  // Milestones — Aces Placed
  for n in [100, 500, 1000, 5000, 10000] {
    let label = n >= 1000 ? "\(n / 1000)K" : "\(n)"
    list.append(AchievementEntry(
      def: AchievementDef(
        id: "aces_\(n)", name: "\(label) Aces",
        description: "Place \(n.formatted()) aces on foundations",
        icon: "a.circle.fill",
        category: .milestones
      ),
      check: { $0.stats.totalAcesPlacedLifetime >= n }
    ))
  }

  // Milestones — Total Score
  for n in [1000, 5000, 10000, 50000, 100000] {
    let label = n >= 1000 ? "\(n / 1000)K" : "\(n)"
    list.append(AchievementEntry(
      def: AchievementDef(
        id: "score_\(n)", name: "\(label) Points",
        description: "Accumulate \(n.formatted()) total points",
        icon: "dollarsign.circle.fill",
        category: .milestones
      ),
      check: { $0.stats.totalScoreLifetime >= n }
    ))
  }

  return list
}()

enum AchievementDefs {
  static func getAll() -> [AchievementDef] {
    achievements.map(\.def)
  }

  static func getById(_ id: String) -> AchievementDef? {
    achievements.first(where: { $0.def.id == id })?.def
  }

  static func evaluateAchievements(
    previousStats: GameStats,
    currentStats: GameStats,
    result: GameResult,
    alreadyUnlocked: Set<String>
  ) -> [String] {
    let today = todayString()
    let isFirstWinToday = result.won && previousStats.lastWinDate != today

    let ctx = CheckContext(
      stats: currentStats,
      result: result,
      previousStats: previousStats,
      isFirstWinToday: isFirstWinToday
    )

    var newlyEarned = [String]()
    for entry in achievements {
      if alreadyUnlocked.contains(entry.def.id) { continue }
      if entry.check(ctx) {
        newlyEarned.append(entry.def.id)
      }
    }
    return newlyEarned
  }

  static func isFirstWinOfDay(lastWinDate: String) -> Bool {
    lastWinDate != todayString()
  }
}

private func todayString() -> String {
  let d = Date()
  let cal = Calendar.current
  let y = cal.component(.year, from: d)
  let m = cal.component(.month, from: d)
  let day = cal.component(.day, from: d)
  return String(format: "%04d-%02d-%02d", y, m, day)
}
