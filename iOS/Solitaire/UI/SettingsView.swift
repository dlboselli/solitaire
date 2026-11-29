import SwiftUI

struct SettingsView: View {
  @EnvironmentObject private var gameSession: GameSession
  @EnvironmentObject private var persistence: PersistenceStore
  @State private var pendingDrawMode: Int? = nil
  @State private var showResetConfirm = false
  @State private var toastMessage: String? = nil
  @State private var toastWorkItem: DispatchWorkItem? = nil
  @State private var feltColor: Color = AppTheme.felt

  var body: some View {
    ScrollView {
      VStack(spacing: 24) {
        VStack(alignment: .leading, spacing: 12) {
          sectionHeader("Draw")

          Picker("Cards per draw", selection: Binding(
            get: { persistence.settings.drawMode },
            set: { newValue in
              guard newValue != persistence.settings.drawMode else { return }
              if gameSession.game.moveCount > 0, !gameSession.isWon {
                pendingDrawMode = newValue
              } else {
                persistence.updateSettings { $0.drawMode = newValue }
                gameSession.newGame(drawMode: newValue)
              }
            }
          )) {
            Text("1").tag(1)
            Text("3").tag(3)
          }
          .pickerStyle(.segmented)
        }

        VStack(spacing: 0) {
          settingsToggle("Sound", isOn: Binding(
            get: { persistence.settings.soundEnabled },
            set: { v in persistence.updateSettings { $0.soundEnabled = v } }
          ))

          Divider().background(.white.opacity(0.1))

          settingsToggle("Haptics", isOn: Binding(
            get: { persistence.settings.hapticsEnabled },
            set: { v in persistence.updateSettings { $0.hapticsEnabled = v } }
          ))

          Divider().background(.white.opacity(0.1))

          settingsToggle("Animations", isOn: Binding(
            get: { persistence.settings.animationsEnabled },
            set: { v in persistence.updateSettings { $0.animationsEnabled = v } }
          ))
        }
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))

        #if DEBUG
        debugSection
        debugRewardsSection
        resetSection
        #endif
      }
      .padding(.horizontal, 24)
      .padding(.vertical, 20)
    }
    .background(feltColor.ignoresSafeArea())
    .navigationTitle("Settings")
    .navigationBarTitleDisplayMode(.inline)
    .alert("Change Draw Mode?", isPresented: Binding(
      get: { pendingDrawMode != nil },
      set: { if !$0 { pendingDrawMode = nil } }
    )) {
      Button("Change", role: .destructive) {
        if let dm = pendingDrawMode {
          if gameSession.game.moveCount > 0 { gameSession.recordLoss() }
          persistence.updateSettings { $0.drawMode = dm }
          gameSession.newGame(drawMode: dm)
        }
        pendingDrawMode = nil
      }
      Button("Cancel", role: .cancel) { pendingDrawMode = nil }
    } message: {
      Text("This will end your current game and count as a loss.")
    }
    .alert("Reset Everything?", isPresented: $showResetConfirm) {
      Button("Reset", role: .destructive) {
        gameSession.debugResetAll()
        showToast("Reset complete")
      }
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("This will erase all XP, levels, achievements, stats, and cosmetics. This cannot be undone.")
    }
    .overlay(alignment: .bottom) {
      if let message = toastMessage {
        Text(message)
          .font(.subheadline.weight(.medium))
          .foregroundStyle(.white)
          .padding(.horizontal, 20)
          .padding(.vertical, 12)
          .background(.ultraThinMaterial, in: Capsule())
          .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
          .padding(.bottom, 32)
          .transition(.move(edge: .bottom).combined(with: .opacity))
      }
    }
    .animation(.easeInOut(duration: 0.25), value: toastMessage)
    .onAppear {
      let progress = ProgressStore.load()
      feltColor = CosmeticDefs.getTableTheme(progress.selectedTableTheme).feltColor
    }
  }

  private func showToast(_ message: String) {
    toastWorkItem?.cancel()
    withAnimation { toastMessage = message }
    let item = DispatchWorkItem {
      withAnimation { toastMessage = nil }
    }
    toastWorkItem = item
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5, execute: item)
    UINotificationFeedbackGenerator().notificationOccurred(.success)
  }

  // MARK: - Debug

  #if DEBUG
  private var debugSection: some View {
    VStack(alignment: .leading, spacing: 12) {
      sectionHeader("Debug")

      VStack(spacing: 0) {
        debugButton("Almost Won") {
          gameSession.loadDebugGame(
            GameEngine.newAlmostWonGame(drawMode: gameSession.game.drawMode)
          )
          showToast("Almost-won game loaded")
        }
        Divider().background(.white.opacity(0.1))
        debugButton("No Moves") {
          gameSession.loadDebugGame(
            GameEngine.newNoMovesGame(drawMode: gameSession.game.drawMode)
          )
          showToast("No-moves game loaded")
        }
      }
      .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
  }

  private var debugRewardsSection: some View {
    VStack(alignment: .leading, spacing: 12) {
      sectionHeader("Debug rewards")

      VStack(spacing: 0) {
        debugButton("Set Level 10") {
          gameSession.debugSetLevel(10)
          showToast("Level set to 10")
        }
        Divider().background(.white.opacity(0.1))
        debugButton("Set Level 35") {
          gameSession.debugSetLevel(35)
          showToast("Level set to 35")
        }
        Divider().background(.white.opacity(0.1))
        debugButton("Set Up Level-Up") {
          gameSession.debugSetUpLevelUp()
          showToast("Ready to level up")
        }
        Divider().background(.white.opacity(0.1))
        debugButton("Grant All Achievements") {
          gameSession.debugGrantAllAchievements()
          showToast("All achievements unlocked")
        }
        Divider().background(.white.opacity(0.1))
        debugButton("Set 5-Win Streak") {
          gameSession.debugSetStreak(5)
          showToast("Streak set to 5")
        }
        Divider().background(.white.opacity(0.1))
        debugButton("Set 25-Win Streak") {
          gameSession.debugSetStreak(25)
          showToast("Streak set to 25")
        }
      }
      .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
  }

  private var resetSection: some View {
    VStack(alignment: .leading, spacing: 12) {
      sectionHeader("Reset")

      Button {
        showResetConfirm = true
      } label: {
        Text("Reset All Rewards")
          .font(.body.weight(.medium))
          .foregroundStyle(.red)
          .frame(maxWidth: .infinity)
          .padding(.vertical, 14)
      }
      .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
  }

  private func debugButton(_ label: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Text(label)
        .font(.body)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
  }
  #endif

  // MARK: - Shared

  private func sectionHeader(_ title: String) -> some View {
    Text(title)
      .font(.caption.weight(.semibold))
      .foregroundStyle(.white)
  }

  private func settingsToggle(_ label: String, isOn: Binding<Bool>) -> some View {
    Toggle(isOn: isOn) {
      Text(label)
        .font(.body)
        .foregroundStyle(.white)
    }
    .tint(AppTheme.accent)
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }
}
