import SwiftUI

struct StatsView: View {
  @EnvironmentObject private var session: GameSession
  @State private var stats: GameStats = .default
  @State private var level: Int = 0
  @State private var feltColor: Color = AppTheme.felt

  var body: some View {
    ScrollView {
      VStack(spacing: 20) {
        section("Overview") {
          statRow("Level", "\(level)")
          statRow("Games Played", "\(stats.gamesPlayed)")
          statRow("Games Won", "\(stats.gamesWon)")
          statRow("Win %", "\(winPct)%")
        }

        section("Streaks") {
          statRow("Current Streak", "\(stats.currentStreak)")
          statRow("Best Streak", "\(stats.bestStreak)")
          statRow("Daily Streak", "\(stats.dailyStreak)")
        }

        section("Personal bests") {
          statRow("Best Time", formatTime(stats.bestTime))
          statRow("Best Moves", stats.bestMoves > 0 ? "\(stats.bestMoves)" : "--")
          statRow("Best Score", stats.bestScore > 0 ? "\(stats.bestScore)" : "--")
        }

        section("Lifetime totals") {
          statRow("Cards Moved", formatNumber(stats.totalCardsMovedLifetime))
          statRow("Aces Placed", formatNumber(stats.totalAcesPlacedLifetime))
          statRow("Total Score", formatNumber(stats.totalScoreLifetime))
        }
      }
      .padding(.horizontal, 16)
      .padding(.vertical, 20)
    }
    .background(feltColor.ignoresSafeArea())
    .navigationTitle("Statistics")
    .navigationBarTitleDisplayMode(.inline)
    .onAppear(perform: reload)
    .onChange(of: session.dataVersion) { reload() }
  }

  private func reload() {
    stats = StatsStore.load()
    let progress = ProgressStore.load()
    level = XPEngine.getLevelFromTotalXP(progress.totalXP).level
    feltColor = CosmeticDefs.getTableTheme(progress.selectedTableTheme).feltColor
  }

  private var winPct: Int {
    stats.gamesPlayed > 0
      ? Int(round(Double(stats.gamesWon) / Double(stats.gamesPlayed) * 100)) : 0
  }

  private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
    VStack(alignment: .leading, spacing: 0) {
      Text(title)
        .font(.caption.weight(.bold))
        .foregroundStyle(.white)
        .padding(.leading, 4)
        .padding(.bottom, 8)

      VStack(spacing: 0) {
        content()
      }
      .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
    }
  }

  private func statRow(_ label: String, _ value: String) -> some View {
    HStack {
      Text(label)
        .foregroundStyle(.white.opacity(0.7))
      Spacer()
      Text(value)
        .fontWeight(.bold)
        .foregroundStyle(.white)
    }
    .font(.body)
    .padding(.horizontal, 16)
    .padding(.vertical, 14)
  }

  private func formatTime(_ ms: Int) -> String {
    guard ms > 0 else { return "--" }
    let sec = ms / 1000
    let m = sec / 60
    let s = sec % 60
    return String(format: "%d:%02d", m, s)
  }

  private func formatNumber(_ n: Int) -> String {
    if n >= 1000 { return String(format: "%.1fK", Double(n) / 1000) }
    return "\(n)"
  }
}
