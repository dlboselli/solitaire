import SwiftUI

struct AchievementsView: View {
  @EnvironmentObject private var session: GameSession
  @State private var achievementData: AchievementData = .default
  @State private var feltColor: Color = AppTheme.felt

  private let allDefs = AchievementDefs.getAll()
  private let categoryOrder: [AchievementCategory] = [.perGame, .streaks, .daily, .milestones]
  private let categoryLabels: [AchievementCategory: String] = [
    .perGame: "Per-game badges",
    .streaks: "Streaks",
    .daily: "Daily",
    .milestones: "Milestones",
  ]

  private var totalUnlocked: Int {
    achievementData.unlocked.count
  }

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        ForEach(categoryOrder, id: \.self) { cat in
          let items = allDefs.filter { $0.category == cat }
          if !items.isEmpty {
            Text(categoryLabels[cat] ?? cat.rawValue)
              .font(.caption.weight(.bold))
              .foregroundStyle(.white)
              .padding(.top, 20)
              .padding(.bottom, 10)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
              ForEach(items) { item in
                let isUnlocked = achievementData.unlocked[item.id] != nil
                badgeCell(item, unlocked: isUnlocked)
              }
            }
          }
        }
      }
      .padding(.horizontal, 16)
      .padding(.bottom, 40)
    }
    .background(feltColor.ignoresSafeArea())
    .navigationTitle("Achievements")
    .navigationBarTitleDisplayMode(.inline)
    .toolbar {
      ToolbarItem(placement: .topBarTrailing) {
        Text("\(totalUnlocked)/\(allDefs.count)")
          .font(.caption.weight(.semibold))
          .foregroundStyle(.white)
      }
    }
    .onAppear { reloadData() }
    .onChange(of: session.dataVersion) { reloadData() }
  }

  private func reloadData() {
    achievementData = AchievementsStore.load()
    let progress = ProgressStore.load()
    feltColor = CosmeticDefs.getTableTheme(progress.selectedTableTheme).feltColor
  }

  private func badgeCell(_ def: AchievementDef, unlocked: Bool) -> some View {
    VStack(spacing: 6) {
      Image(systemName: unlocked ? def.icon : "lock.fill")
        .font(.title)
        .foregroundStyle(unlocked ? .white : .white.opacity(0.3))

      Text(def.name)
        .font(.caption.weight(.bold))
        .foregroundStyle(unlocked ? .white : .white.opacity(0.4))
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)

      Text(def.description)
        .font(.caption2)
        .foregroundStyle(unlocked ? .white.opacity(0.6) : .white.opacity(0.25))
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)

      Spacer(minLength: 0)

      if unlocked, let entry = achievementData.unlocked[def.id],
        let dateText = formatDate(entry.date)
      {
        Text(dateText)
          .font(.caption2)
          .foregroundStyle(.white.opacity(0.5))
      }
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    .padding(14)
    .background(
      (unlocked ? Color.white.opacity(0.1) : Color.white.opacity(0.04)),
      in: RoundedRectangle(cornerRadius: 14)
    )
  }

  // MARK: - Helpers

  private func formatDate(_ iso: String) -> String? {
    StoredDateFormatting.shortDisplay(iso)
  }
}
