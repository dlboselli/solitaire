import SwiftUI

struct ProfileView: View {
  @EnvironmentObject private var session: GameSession
  @State private var progress: PlayerProgress = .default
  @State private var stats: GameStats = .default
  @State private var levelInfo: LevelInfo = LevelInfo(level: 0, currentLevelXP: 0, nextLevelXP: 100)
  @State private var firstWinAvailable = false
  @State private var feltColor: Color = AppTheme.felt

  var body: some View {
    ScrollView {
      VStack(spacing: 0) {
        badgeSection
        streakSection
        quickStats
        navLinks

        HStack(spacing: 4) {
          Text("Made with")
          Image(systemName: "heart.fill")
        }
        .font(.footnote)
        .foregroundStyle(.white.opacity(0.45))
        .padding(.top, 32)
      }
      .padding(.vertical, 20)
    }
    .background(feltColor.ignoresSafeArea())
    .navigationTitle("Profile")
    .navigationBarTitleDisplayMode(.inline)
    .onAppear(perform: reload)
    .onChange(of: session.dataVersion) { reload() }
  }

  func reload() {
    progress = ProgressStore.load()
    stats = StatsStore.load()
    levelInfo = XPEngine.getLevelFromTotalXP(progress.totalXP)
    firstWinAvailable = AchievementDefs.isFirstWinOfDay(lastWinDate: stats.lastWinDate)
    feltColor = CosmeticDefs.getTableTheme(progress.selectedTableTheme).feltColor
  }

  // MARK: - Badge

  private var frameStyle: FramePreview {
    CosmeticDefs.getProfileFrame(progress.selectedProfileFrame)
  }

  private var xpFraction: Double {
    guard levelInfo.nextLevelXP > 0 else { return 0 }
    return min(Double(levelInfo.currentLevelXP) / Double(levelInfo.nextLevelXP), 1.0)
  }

  private var badgeSection: some View {
    let frame = frameStyle
    let ringSize: CGFloat = 88
    let trackWidth: CGFloat = 5
    let hasFrame = frame.borderWidth > 0
    let ringColor: Color = hasFrame ? frame.borderColor : .white

    return VStack(spacing: 16) {
      ZStack {
        Circle()
          .stroke(ringColor.opacity(0.25), lineWidth: trackWidth)
          .frame(width: ringSize, height: ringSize)

        Circle()
          .trim(from: 0, to: xpFraction)
          .stroke(ringColor, style: StrokeStyle(lineWidth: trackWidth, lineCap: .round))
          .rotationEffect(.degrees(-90))
          .frame(width: ringSize, height: ringSize)

        Text("\(levelInfo.level)")
          .font(.system(size: 28, weight: .bold, design: .rounded))
          .foregroundStyle(.white)
      }

      VStack(spacing: 8) {
        Text("Level \(levelInfo.level)")
          .font(.subheadline.weight(.semibold))
          .foregroundStyle(.white)

        Text("\(levelInfo.currentLevelXP) / \(levelInfo.nextLevelXP) XP")
          .font(.caption2)
          .foregroundStyle(.white)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel("Level \(levelInfo.level), \(levelInfo.currentLevelXP) of \(levelInfo.nextLevelXP) XP to next level")
    .padding(.bottom, 24)
  }

  // MARK: - Streak

  private var streakSection: some View {
    VStack(spacing: 8) {
      if stats.dailyStreak > 0 {
        HStack(spacing: 4) {
          Image(systemName: "flame.fill")
            .foregroundStyle(.yellow)
          Text("\(stats.dailyStreak) day streak")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.yellow)
        }
      } else {
        Text("No active streak")
          .font(.subheadline)
          .foregroundStyle(.white.opacity(0.35))
      }

      if firstWinAvailable {
        HStack(spacing: 8) {
          Circle()
            .fill(.yellow)
            .frame(width: 8, height: 8)
          Text("First Win Available!")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.yellow)
        }
      }
    }
    .padding(.bottom, 28)
  }

  // MARK: - Quick stats

  private var quickStats: some View {
    let winPct = stats.gamesPlayed > 0
      ? Int(round(Double(stats.gamesWon) / Double(stats.gamesPlayed) * 100)) : 0

    return HStack(spacing: 12) {
      statBox(value: "\(stats.gamesWon)", label: "Won")
      statBox(value: "\(winPct)%", label: "Win %")
      statBox(value: "\(stats.bestStreak)", label: "Best Streak")
    }
    .padding(.horizontal, 24)
    .padding(.bottom, 32)
  }

  private func statBox(value: String, label: String) -> some View {
    VStack(spacing: 4) {
      Text(value)
        .font(.system(size: 28, weight: .bold).monospacedDigit())
        .foregroundStyle(.white)
      Text(label)
        .font(.caption2.weight(.semibold))
        .foregroundStyle(.white.opacity(0.6))
        .textCase(.uppercase)
    }
    .frame(maxWidth: .infinity)
    .padding(.vertical, 18)
    .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
  }

  // MARK: - Nav links

  private var navLinks: some View {
    VStack(spacing: 10) {
      NavigationLink(destination: AchievementsView()) {
        navButton("Achievements")
      }
      NavigationLink(destination: CustomizeView()) {
        navButton("Customize")
      }
      NavigationLink(destination: StatsView()) {
        navButton("Statistics")
      }
      NavigationLink(destination: HighScoresView()) {
        navButton("High Scores")
      }
      NavigationLink(destination: SettingsView()) {
        navButton("Settings")
      }
    }
    .padding(.horizontal, 24)
  }

  private func navButton(_ title: String) -> some View {
    Text(title)
      .font(.body.weight(.medium))
      .foregroundStyle(.white)
      .frame(maxWidth: .infinity)
      .padding(.vertical, 14)
      .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))
      .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.2), lineWidth: 1))
  }
}
