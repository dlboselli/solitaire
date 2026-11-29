import Combine
import Foundation
import SwiftUI

struct WinRewards {
  var xp: XPBreakdown
  var newAchievements: [String]
  var oldLevel: Int
  var newLevel: Int
  var newCosmetics: [CosmeticDef]
}

@MainActor
final class GameSession: ObservableObject {
  @Published private(set) var game: GameState
  @Published private(set) var history: [Move] = []
  @Published var isAutoCompleting: Bool = false
  @Published private(set) var undoCount: Int = 0
  @Published var showAbandonConfirm: Bool = false
  @Published private(set) var dataVersion: Int = 0

  var canUndo: Bool { !history.isEmpty }
  var isWon: Bool { game.status == .won }

  func requestNewGame() {
    if game.moveCount > 0, !isWon {
      showAbandonConfirm = true
    } else {
      newGame()
    }
  }

  init() {
    let boot = PersistenceStore.loadSettingsForBootstrap()
    game = GameEngine.newGame(drawMode: boot.drawMode)
  }

  func newGame(drawMode: Int? = nil) {
    let dm = drawMode ?? game.drawMode
    game = GameEngine.newGame(drawMode: dm)
    history = []
    isAutoCompleting = false
    undoCount = 0
  }

  /// Draw from stock; runs auto-2->Ace chain like the RN store.
  @discardableResult
  func drawFromStock() -> (played: Bool, autoMoves: Int) {
    guard let result = GameEngine.drawFromStock(game) else {
      return (false, 0)
    }
    let next = touchStartTime(result.state)
    game = next
    history.append(result.move)
    let auto = runAutoDeuceOntoAceChain()
    return (true, auto)
  }

  /// Apply a move; returns extra moves from auto-2->Ace chain.
  @discardableResult
  func applyMove(source: MoveSource, target: MoveTarget) -> Int {
    guard let result = GameEngine.applyMove(game, source: source, target: target) else {
      return 0
    }
    var next = result.state
    if game.startTime != 0 {
      next.startTime = game.startTime
    } else {
      next = touchStartTime(next)
    }
    game = next
    history.append(result.move)
    return 1 + runAutoDeuceOntoAceChain()
  }

  func undo() {
    guard let last = history.last else { return }
    history.removeLast()
    game = GameEngine.undoMove(game, move: last)
    undoCount += 1
  }

  func hint() -> (source: MoveSource, target: MoveTarget)? {
    GameEngine.getHint(game)
  }

  func checkAutoComplete() -> Bool {
    GameEngine.canAutoComplete(game)
  }

  func checkNoMoves() -> Bool {
    !GameEngine.hasAvailableMoves(game)
  }

  /// Single auto-complete step: move one card to foundation. Returns false when done.
  func autoCompleteStep() -> Bool {
    guard let mv = GameEngine.getAutoCompleteMove(game),
          let r = GameEngine.applyMove(game, source: mv.source, target: mv.target)
    else { return false }
    var st = r.state
    st.startTime = game.startTime
    game = st
    history.append(r.move)
    return true
  }

  // MARK: - Win / Loss recording

  func recordWin(elapsedMs: Int) -> WinRewards {
    let acesPlaced = game.foundations.reduce(0) { $0 + $1.count }
    let result = GameResult(
      won: true, score: game.score, moves: game.moveCount,
      elapsedMs: elapsedMs, undoCount: undoCount, acesPlaced: acesPlaced
    )

    let previousStats = StatsStore.load()
    let currentStats = StatsStore.recordGameResult(result)

    let isFirstWin = AchievementDefs.isFirstWinOfDay(lastWinDate: previousStats.lastWinDate)
    let xp = XPEngine.calculateXP(result: result, stats: currentStats,
                                   previousStats: previousStats, isFirstWinToday: isFirstWin)

    let unlocked = AchievementsStore.getUnlockedSet()
    let newAchievements = AchievementDefs.evaluateAchievements(
      previousStats: previousStats, currentStats: currentStats,
      result: result, alreadyUnlocked: unlocked
    )
    if !newAchievements.isEmpty {
      AchievementsStore.unlock(newAchievements)
    }

    var progress = ProgressStore.load()
    let oldLevel = progress.level
    progress.totalXP += xp.total
    let levelInfo = XPEngine.getLevelFromTotalXP(progress.totalXP)
    progress.level = levelInfo.level
    let newCosmetics = CosmeticDefs.getNewUnlocksForLevel(oldLevel: oldLevel, newLevel: levelInfo.level)
    for c in newCosmetics {
      if !progress.unlockedCosmetics.contains(c.id) {
        progress.unlockedCosmetics.append(c.id)
      }
    }
    ProgressStore.save(progress)

    HighScoresStore.save(HighScoreEntry(
      score: game.score, moves: game.moveCount,
      elapsedMs: elapsedMs, drawMode: game.drawMode,
      date: ISO8601DateFormatter().string(from: Date())
    ))

    dataVersion += 1

    return WinRewards(
      xp: xp, newAchievements: newAchievements,
      oldLevel: oldLevel, newLevel: levelInfo.level,
      newCosmetics: newCosmetics
    )
  }

  func recordLoss() {
    let acesPlaced = game.foundations.reduce(0) { $0 + $1.count }
    let elapsedMs: Int
    if game.startTime > 0 {
      let currentSegment = Date().timeIntervalSince1970 * 1000 - game.startTime
      elapsedMs = Int(game.accumulatedMs + currentSegment)
    } else {
      elapsedMs = Int(game.accumulatedMs)
    }
    let result = GameResult(
      won: false, score: game.score, moves: game.moveCount,
      elapsedMs: elapsedMs, undoCount: undoCount, acesPlaced: acesPlaced
    )
    StatsStore.recordGameResult(result)
    dataVersion += 1
  }

  func notifyDataChanged() {
    dataVersion += 1
  }

  // MARK: - Debug

  func loadDebugGame(_ state: GameState) {
    game = state
    history = []
    isAutoCompleting = false
    undoCount = 0
  }

  func debugSetLevel(_ targetLevel: Int) {
    var progress = ProgressStore.load()
    progress.totalXP = XPEngine.totalXPForLevel(targetLevel)
    progress.level = targetLevel
    let cosmetics = CosmeticDefs.getAll().filter { $0.unlockLevel <= targetLevel }
    for c in cosmetics where !progress.unlockedCosmetics.contains(c.id) {
      progress.unlockedCosmetics.append(c.id)
    }
    ProgressStore.save(progress)
    dataVersion += 1
  }

  func debugSetUpLevelUp() {
    var progress = ProgressStore.load()
    let nextLevel = progress.level + 1
    let xpNeeded = XPEngine.totalXPForLevel(nextLevel) - 5
    progress.totalXP = max(progress.totalXP, xpNeeded)
    let info = XPEngine.getLevelFromTotalXP(progress.totalXP)
    progress.level = info.level
    ProgressStore.save(progress)
    dataVersion += 1
  }

  func debugGrantAllAchievements() {
    let all = AchievementDefs.getAll().map(\.id)
    AchievementsStore.unlock(all)
    dataVersion += 1
  }

  func debugSetStreak(_ value: Int) {
    var stats = StatsStore.load()
    stats.currentStreak = value
    stats.bestStreak = max(stats.bestStreak, value)
    StatsStore.save(stats)
    dataVersion += 1
  }

  func debugResetAll() {
    ProgressStore.save(.default)
    StatsStore.save(.default)
    let emptyAchievements = AchievementData()
    if let data = try? JSONEncoder().encode(emptyAchievements) {
      UserDefaults.standard.set(data, forKey: PersistenceKeys.achievementsJSON)
    }
    dataVersion += 1
  }

  // MARK: - Timer pause / resume

  /// Total elapsed game time in milliseconds, excluding background time.
  var currentElapsedMs: TimeInterval {
    if game.startTime > 0 {
      let now = Date().timeIntervalSince1970 * 1000
      return game.accumulatedMs + (now - game.startTime)
    }
    return game.accumulatedMs
  }

  /// Flush the current timing segment into accumulatedMs and clear startTime.
  func pauseTimer() {
    guard game.startTime > 0 else { return }
    let now = Date().timeIntervalSince1970 * 1000
    game.accumulatedMs += now - game.startTime
    game.startTime = 0
  }

  /// Begin a new timing segment after returning from background.
  func resumeTimer() {
    guard game.status == .playing, game.accumulatedMs > 0 || game.moveCount > 0 else { return }
    if game.startTime == 0, game.moveCount > 0 {
      game.startTime = Date().timeIntervalSince1970 * 1000
    }
  }

  // MARK: - Private

  private func touchStartTime(_ state: GameState) -> GameState {
    var s = state
    if s.startTime == 0 {
      s.startTime = Date().timeIntervalSince1970 * 1000
    }
    return s
  }

  @discardableResult
  private func runAutoDeuceOntoAceChain() -> Int {
    var n = 0
    for _ in 0..<GameEngine.autoDeuceCap {
      guard let m = GameEngine.getAutoDeuceOntoAceMove(game),
            let r = GameEngine.applyMove(game, source: m.source, target: m.target)
      else { break }
      var st = r.state
      st.startTime = game.startTime
      game = st
      history.append(r.move)
      n += 1
    }
    return n
  }
}
