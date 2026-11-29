import SwiftUI

struct SolitaireRootView: View {
  @EnvironmentObject private var gameSession: GameSession
  @EnvironmentObject private var persistence: PersistenceStore

  var body: some View {
    NavigationStack {
      GameScreenView()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
          ToolbarItem(placement: .topBarLeading) {
            Button {
              gameSession.requestNewGame()
            } label: {
              Image(systemName: "plus")
            }
            .accessibilityLabel("New Game")
          }
          ToolbarItem(placement: .topBarTrailing) {
            NavigationLink {
              ProfileView()
            } label: {
              LevelRingView(progress: ProgressStore.load(), version: gameSession.dataVersion)
            }
            .accessibilityLabel("Profile")
          }
        }
    }
    .tint(.white)
  }
}

// MARK: - Level Progress Ring

private struct LevelRingView: View {
  let progress: PlayerProgress
  let version: Int

  private var levelInfo: LevelInfo {
    XPEngine.getLevelFromTotalXP(progress.totalXP)
  }

  private var fraction: Double {
    let info = levelInfo
    guard info.nextLevelXP > 0 else { return 0 }
    return Double(info.currentLevelXP) / Double(info.nextLevelXP)
  }

  var body: some View {
    let info = levelInfo
    ZStack {
      Circle()
        .stroke(.white.opacity(0.25), lineWidth: 3)

      Circle()
        .trim(from: 0, to: fraction)
        .stroke(.white, style: StrokeStyle(lineWidth: 3, lineCap: .round))
        .rotationEffect(.degrees(-90))

      Text("\(info.level)")
        .font(.system(size: 12, weight: .bold, design: .rounded))
        .foregroundStyle(.white)
    }
    .frame(width: 28, height: 28)
  }
}

#Preview {
  SolitaireRootView()
    .environmentObject(PersistenceStore())
    .environmentObject(GameSession())
}
