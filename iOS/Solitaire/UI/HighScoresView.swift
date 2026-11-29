import SwiftUI

private enum Period: String, CaseIterable {
  case daily, weekly, all
  var label: String {
    switch self {
    case .daily: return "Today"
    case .weekly: return "This Week"
    case .all: return "All Time"
    }
  }
}

struct HighScoresView: View {
  @EnvironmentObject private var session: GameSession
  @State private var allScores: [HighScoreEntry] = []
  @State private var period: Period = .all
  @State private var feltColor: Color = AppTheme.felt

  private var scores: [HighScoreEntry] {
    filterByPeriod(allScores, period: period)
  }

  var body: some View {
    VStack(spacing: 0) {
      periodTabs
      if scores.isEmpty {
        Spacer()
        Text(period == .all ? "No wins yet — go play!" : "No wins in this period")
          .foregroundStyle(.white.opacity(0.5))
        Spacer()
      } else {
        ScrollView {
          LazyVStack(spacing: 8) {
            ForEach(Array(scores.enumerated()), id: \.element.id) { index, entry in
              scoreRow(entry, rank: index + 1)
            }
          }
          .padding(.horizontal, 16)
          .padding(.bottom, 32)
        }
      }
    }
    .background(feltColor.ignoresSafeArea())
    .navigationTitle("High Scores")
    .navigationBarTitleDisplayMode(.inline)
    .onAppear { reloadData() }
    .onChange(of: session.dataVersion) { reloadData() }
  }

  private func reloadData() {
    allScores = HighScoresStore.load()
    let progress = ProgressStore.load()
    feltColor = CosmeticDefs.getTableTheme(progress.selectedTableTheme).feltColor
  }

  private var periodTabs: some View {
    HStack(spacing: 8) {
      ForEach(Period.allCases, id: \.self) { p in
        Button {
          period = p
        } label: {
          Text(p.label)
            .font(.caption.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
              period == p ? Color.white : Color.white.opacity(0.08),
              in: RoundedRectangle(cornerRadius: 10)
            )
            .foregroundStyle(period == p ? feltColor : .white.opacity(0.6))
        }
      }
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  private func scoreRow(_ entry: HighScoreEntry, rank: Int) -> some View {
    HStack(spacing: 12) {
      ZStack {
        Circle().fill(.white.opacity(0.15))
          .frame(width: 32, height: 32)
        Text("\(rank)")
          .font(.subheadline.weight(.bold))
          .foregroundStyle(.white)
      }

      VStack(alignment: .leading, spacing: 2) {
        Text("\(entry.score) pts")
          .font(.body.weight(.bold))
          .foregroundStyle(.white)
        Text("\(formatTime(entry.elapsedMs)) · \(entry.moves) moves · Draw-\(entry.drawMode)")
          .font(.caption)
          .foregroundStyle(.white.opacity(0.6))
      }

      Spacer()

      Text(formatDate(entry.date))
        .font(.caption)
        .foregroundStyle(.white.opacity(0.5))
    }
    .padding(14)
    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
  }

  // MARK: - Helpers

  private static func parseISO(_ string: String) -> Date? {
    StoredDateFormatting.parseISO(string)
  }

  private func filterByPeriod(_ entries: [HighScoreEntry], period: Period) -> [HighScoreEntry] {
    guard period != .all else { return entries }
    let cal = Calendar.current
    let now = Date()
    let todayStart = cal.startOfDay(for: now)
    if period == .daily {
      return entries.filter {
        guard let d = Self.parseISO($0.date) else { return false }
        return d >= todayStart
      }
    }

    guard let weekAgo = cal.date(byAdding: .day, value: -7, to: todayStart) else { return entries }
    return entries.filter {
      guard let d = Self.parseISO($0.date) else { return false }
      return d >= weekAgo
    }
  }

  private func formatTime(_ ms: Int) -> String {
    let sec = ms / 1000
    return String(format: "%d:%02d", sec / 60, sec % 60)
  }

  private func formatDate(_ iso: String) -> String {
    StoredDateFormatting.shortDisplay(iso) ?? iso
  }
}
