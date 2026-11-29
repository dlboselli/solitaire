import Foundation
import os.log

private let persistLog = Logger(subsystem: "com.solitaire.forsavannah", category: "Persistence")

// MARK: - Shared helpers

private func loadJSON<T: Decodable>(_ type: T.Type, key: String) -> T? {
  let defaults = UserDefaults.standard
  if let data = defaults.data(forKey: key) {
    do {
      return try JSONDecoder().decode(T.self, from: data)
    } catch {
      persistLog.error("Failed to decode \(key, privacy: .public) from Data: \(error.localizedDescription, privacy: .public)")
    }
  }
  if let str = defaults.string(forKey: key), let data = str.data(using: .utf8) {
    do {
      return try JSONDecoder().decode(T.self, from: data)
    } catch {
      persistLog.error("Failed to decode \(key, privacy: .public) from String: \(error.localizedDescription, privacy: .public)")
    }
  }
  return nil
}

private func saveJSON<T: Encodable>(_ value: T, key: String) {
  do {
    let data = try JSONEncoder().encode(value)
    UserDefaults.standard.set(data, forKey: key)
  } catch {
    persistLog.error("Failed to encode \(key, privacy: .public): \(error.localizedDescription, privacy: .public)")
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

private func isConsecutiveDay(prev: String, current: String) -> Bool {
  guard !prev.isEmpty else { return false }
  let fmt = DateFormatter()
  fmt.dateFormat = "yyyy-MM-dd"
  fmt.timeZone = TimeZone.current
  guard let p = fmt.date(from: prev), let c = fmt.date(from: current) else { return false }
  let cal = Calendar.current
  guard let nextDay = cal.date(byAdding: .day, value: 1, to: p) else { return false }
  return cal.isDate(nextDay, inSameDayAs: c)
}

// MARK: - StatsStore

enum StatsStore {
  static func load() -> GameStats {
    if let s: GameStats = loadJSON(GameStats.self, key: PersistenceKeys.gameStatsJSON) {
      return s
    }
    if let s: GameStats = loadJSON(GameStats.self, key: PersistenceKeys.gameStatsLegacyV1JSON) {
      return s
    }
    return .default
  }

  static func save(_ stats: GameStats) {
    saveJSON(stats, key: PersistenceKeys.gameStatsJSON)
  }

  @discardableResult
  static func recordGameResult(_ result: GameResult) -> GameStats {
    var stats = load()
    let today = todayString()

    stats.gamesPlayed += 1
    stats.totalCardsMovedLifetime += result.moves
    stats.totalScoreLifetime += result.score
    stats.totalAcesPlacedLifetime += result.acesPlaced
    stats.lastPlayDate = today

    if result.won {
      stats.gamesWon += 1
      stats.currentStreak += 1
      stats.bestStreak = max(stats.bestStreak, stats.currentStreak)
      stats.currentLossStreak = 0

      if stats.bestScore == 0 || result.score > stats.bestScore {
        stats.bestScore = result.score
      }
      if stats.bestTime == 0 || result.elapsedMs < stats.bestTime {
        stats.bestTime = result.elapsedMs
      }
      if stats.bestMoves == 0 || result.moves < stats.bestMoves {
        stats.bestMoves = result.moves
      }

      if stats.lastWinDate != today {
        if isConsecutiveDay(prev: stats.lastWinDate, current: today) || stats.lastWinDate.isEmpty {
          stats.dailyStreak += 1
        } else {
          stats.dailyStreak = 1
        }
        stats.bestDailyStreak = max(stats.bestDailyStreak, stats.dailyStreak)
      }
      stats.lastWinDate = today
    } else {
      stats.currentStreak = 0
      stats.currentLossStreak += 1
    }

    save(stats)
    return stats
  }
}

// MARK: - HighScoresStore

enum HighScoresStore {
  private static let maxEntries = 20

  static func load() -> [HighScoreEntry] {
    struct Wrapper: Codable { var entries: [HighScoreEntry] }
    if let w: Wrapper = loadJSON(Wrapper.self, key: PersistenceKeys.highScoresJSON) {
      return w.entries
    }
    return []
  }

  @discardableResult
  static func save(_ entry: HighScoreEntry) -> [HighScoreEntry] {
    var entries = load()
    entries.append(entry)
    entries.sort { a, b in
      if a.score != b.score { return a.score > b.score }
      if a.elapsedMs != b.elapsedMs { return a.elapsedMs < b.elapsedMs }
      return a.moves < b.moves
    }
    let trimmed = Array(entries.prefix(maxEntries))
    struct Wrapper: Codable { var entries: [HighScoreEntry] }
    saveJSON(Wrapper(entries: trimmed), key: PersistenceKeys.highScoresJSON)
    return trimmed
  }
}

// MARK: - AchievementsStore

enum AchievementsStore {
  static func load() -> AchievementData {
    loadJSON(AchievementData.self, key: PersistenceKeys.achievementsJSON) ?? .default
  }

  @discardableResult
  static func unlock(_ ids: [String]) -> AchievementData {
    var data = load()
    let now = ISO8601DateFormatter().string(from: Date())
    for id in ids {
      if data.unlocked[id] == nil {
        data.unlocked[id] = UnlockedAchievement(date: now)
      }
    }
    saveJSON(data, key: PersistenceKeys.achievementsJSON)
    return data
  }

  static func getUnlockedSet() -> Set<String> {
    Set(load().unlocked.keys)
  }
}

// MARK: - ProgressStore

enum ProgressStore {
  static func load() -> PlayerProgress {
    loadJSON(PlayerProgress.self, key: PersistenceKeys.playerProgressJSON) ?? .default
  }

  static func save(_ progress: PlayerProgress) {
    saveJSON(progress, key: PersistenceKeys.playerProgressJSON)
  }
}
