import SwiftUI

struct GameScreenView: View {
  @EnvironmentObject private var session: GameSession
  @EnvironmentObject private var persistence: PersistenceStore
  @Environment(\.scenePhase) private var scenePhase

  @State private var elapsed: TimeInterval = 0
  @State private var timer: Timer? = nil
  @State private var autoCompleteTimer: Timer? = nil
  @State private var showWinSheet = false
  @State private var showNoMovesAlert = false
  @State private var noMovesShown = false
  @State private var winRewards: WinRewards? = nil
  @State private var achievementToast: String? = nil
  @State private var toastWorkItem: DispatchWorkItem? = nil
  @State private var tableTheme: TableThemePreview = CosmeticDefs.getTableTheme("table_classic")
  @State private var trophyBounce = 0

  var body: some View {
    ZStack(alignment: .bottomTrailing) {
      tableTheme.feltColor.ignoresSafeArea()

      VStack(spacing: 0) {
        statsBar
        ScrollView {
          GameBoardView()
            .padding(.top, 16)
        }
      }

      Button {
        session.undo()
        FeedbackManager.shared.moveUndone()
      } label: {
        Image(systemName: "arrow.uturn.backward")
          .font(.title3.weight(.semibold))
          .foregroundStyle(.white.opacity(0.85))
          .frame(width: 48, height: 48)
      }
      .undoGlassBackground()
      .accessibilityLabel("Undo")
      .disabled(!session.canUndo)
      .opacity(session.canUndo ? 1 : 0.25)
      .padding([.bottom, .trailing], 16)

      if let toast = achievementToast {
        VStack {
          Spacer()
          achievementToastView(toast)
            .padding(.bottom, 100)
        }
        .frame(maxWidth: .infinity)
        .transition(.move(edge: .bottom).combined(with: .opacity))
        .animation(.easeInOut(duration: 0.3), value: achievementToast)
      }
    }
    .onAppear {
      session.resumeTimer()
      startTimer()
      reloadTheme()
      FeedbackManager.shared.soundEnabled = persistence.settings.soundEnabled
      FeedbackManager.shared.hapticsEnabled = persistence.settings.hapticsEnabled
    }
    .onChange(of: persistence.settings.soundEnabled) {
      FeedbackManager.shared.soundEnabled = persistence.settings.soundEnabled
    }
    .onChange(of: persistence.settings.hapticsEnabled) {
      FeedbackManager.shared.hapticsEnabled = persistence.settings.hapticsEnabled
    }
    .onDisappear {
      stopTimers()
      session.pauseTimer()
    }
    .onChange(of: session.game.status) {
      if session.game.status == .won {
        stopTimers()
        FeedbackManager.shared.gameWon()
        let elapsedMs = Int(session.currentElapsedMs)
        let rewards = session.recordWin(elapsedMs: elapsedMs)
        winRewards = rewards
        showAchievementToasts(rewards.newAchievements)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
          showWinSheet = true
        }
      }
    }
    .onChange(of: session.game.moveCount) {
      checkAutoCompleteCondition()
      checkNoMovesCondition()
    }
    .onChange(of: session.dataVersion) { reloadTheme() }
    .onChange(of: scenePhase) {
      switch scenePhase {
      case .active:
        session.resumeTimer()
        startTimer()
      case .inactive, .background:
        stopTimers()
        elapsed = session.currentElapsedMs / 1000
        session.pauseTimer()
      @unknown default:
        break
      }
    }
    .sheet(isPresented: $showWinSheet, onDismiss: {
      session.newGame()
      resetScreenState()
    }) {
      winSheet
    }
    .alert("No Moves Left", isPresented: $showNoMovesAlert) {
      Button("New Game") {
        session.recordLoss()
        session.newGame()
        resetScreenState()
      }
      Button("Continue", role: .cancel) {}
    } message: {
      Text("There are no more available moves.")
    }
    .alert("Abandon Game?", isPresented: $session.showAbandonConfirm) {
      Button("Abandon", role: .destructive) {
        if session.game.moveCount > 0 {
          session.recordLoss()
        }
        session.newGame()
        resetScreenState()
      }
      Button("Cancel", role: .cancel) {}
    } message: {
      Text("Starting a new game will count as a loss. Continue?")
    }
  }

  // MARK: - Stats Bar

  private var statsBar: some View {
    HStack {
      Text("Score: \(session.game.score)")
        .font(.subheadline.weight(.medium).monospacedDigit())
      Spacer()
      Text("Moves: \(session.game.moveCount)")
        .font(.subheadline.weight(.medium).monospacedDigit())
      Spacer()
      Text("Time: \(formatTime(elapsed))")
        .font(.subheadline.weight(.medium).monospacedDigit())
    }
    .foregroundStyle(.white)
    .padding(.horizontal, 16)
    .padding(.vertical, 12)
  }

  // MARK: - Win Sheet

  private var winSheet: some View {
    NavigationStack {
      ScrollView {
        VStack(spacing: 20) {
          Image(systemName: "trophy.fill")
            .font(.system(size: 60))
            .foregroundStyle(.yellow)
            .symbolEffect(.bounce, value: trophyBounce)
            .onAppear { trophyBounce += 1 }

          Text("You Won!")
            .font(.largeTitle.weight(.bold))
            .foregroundStyle(.white)

          VStack(spacing: 8) {
            statRow("Score", "\(session.game.score)")
            statRow("Moves", "\(session.game.moveCount)")
            statRow("Time", formatTime(elapsed))
          }
          .padding(.horizontal, 32)

          if let rewards = winRewards {
            xpSection(rewards)

            if !rewards.newAchievements.isEmpty {
              achievementsSection(rewards.newAchievements)
            }

            if rewards.newLevel > rewards.oldLevel {
              levelUpSection(rewards)
            }
          }

          Button {
            showWinSheet = false
          } label: {
            Text("New Game")
              .font(.body.weight(.semibold))
              .foregroundStyle(tableTheme.feltColor)
              .frame(maxWidth: .infinity)
              .padding(.vertical, 14)
              .background(.white, in: RoundedRectangle(cornerRadius: 12))
          }
          .padding(.horizontal, 16)
        }
        .padding()
      }
      .overlay {
        ConfettiView()
          .ignoresSafeArea()
          .allowsHitTesting(false)
      }
      .background(tableTheme.feltColor.ignoresSafeArea())
      .navigationBarTitleDisplayMode(.inline)
      .toolbarColorScheme(.dark, for: .navigationBar)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Done") { showWinSheet = false }
            .foregroundStyle(.white)
        }
      }
    }
  }

  private func statRow(_ label: String, _ value: String) -> some View {
    HStack {
      Text(label).foregroundStyle(.white.opacity(0.7))
      Spacer()
      Text(value).fontWeight(.semibold).foregroundStyle(.white)
    }
    .font(.body.monospacedDigit())
  }

  private func xpSection(_ rewards: WinRewards) -> some View {
    VStack(spacing: 6) {
      Text("XP Earned")
        .font(.headline)
        .foregroundStyle(.white)

      let xp = rewards.xp
      VStack(spacing: 10) {
        xpRow("Base", xp.base)
        if xp.winBonus > 0 { xpRow("Win Bonus", xp.winBonus) }
        if xp.perfectBonus > 0 { xpRow("No Undo", xp.perfectBonus) }
        if xp.speedBonus > 0 { xpRow("Speed Record", xp.speedBonus) }
        if xp.movesBonus > 0 { xpRow("Moves Record", xp.movesBonus) }
        if xp.scoreBonus > 0 { xpRow("Score Record", xp.scoreBonus) }
        if xp.streakBonus > 0 { xpRow("Streak", xp.streakBonus) }
        if xp.firstWinBonus > 0 { xpRow("First Win Today", xp.firstWinBonus) }
        Divider().background(.white.opacity(0.2))
        xpRow("Total", xp.total, bold: true)
      }
      .font(.subheadline.monospacedDigit())
    }
    .padding()
    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    .padding(.horizontal, 16)
  }

  private func xpRow(_ label: String, _ value: Int, bold: Bool = false) -> some View {
    HStack {
      Text(label)
        .font(bold ? .subheadline.weight(.bold).monospacedDigit() : .subheadline.monospacedDigit())
        .foregroundStyle(bold ? .white : .white.opacity(0.7))
      Spacer()
      Text("+\(value) XP")
        .font(bold ? .subheadline.weight(.bold).monospacedDigit() : .subheadline.monospacedDigit())
        .foregroundStyle(.white)
    }
  }

  private func achievementsSection(_ ids: [String]) -> some View {
    VStack(spacing: 8) {
      Text("Achievements Unlocked")
        .font(.headline)
        .foregroundStyle(.white)

      ForEach(ids, id: \.self) { id in
        if let def = AchievementDefs.getById(id) {
          HStack(spacing: 10) {
            Image(systemName: def.icon)
              .font(.title2)
              .foregroundStyle(.white)
              .frame(width: 36)
            VStack(alignment: .leading) {
              Text(def.name).font(.subheadline.weight(.semibold)).foregroundStyle(.white)
              Text(def.description).font(.caption).foregroundStyle(.white.opacity(0.6))
            }
            Spacer()
          }
          .padding(.horizontal, 8)
        }
      }
    }
    .padding()
    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    .padding(.horizontal, 16)
  }

  private func levelUpSection(_ rewards: WinRewards) -> some View {
    VStack(spacing: 8) {
      Image(systemName: "arrow.up.circle.fill")
        .font(.system(size: 40))
        .foregroundStyle(.yellow)
      Text("Level Up!")
        .font(.title2.weight(.bold))
        .foregroundStyle(.white)
      Text("Level \(rewards.oldLevel) → \(rewards.newLevel)")
        .font(.subheadline)
        .foregroundStyle(.white.opacity(0.6))

      if !rewards.newCosmetics.isEmpty {
        Text("New Unlocks:")
          .font(.caption.weight(.medium))
          .foregroundStyle(.white.opacity(0.6))
        ForEach(rewards.newCosmetics) { c in
          Text(c.name)
            .font(.caption)
            .foregroundStyle(.white)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .background(.white.opacity(0.15), in: Capsule())
        }
      }
    }
    .frame(maxWidth: .infinity)
    .padding()
    .background(.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 12))
    .padding(.horizontal, 16)
  }

  // MARK: - Achievement Toast

  private func achievementToastView(_ text: String) -> some View {
    HStack(spacing: 8) {
      Image(systemName: "trophy.fill")
        .foregroundStyle(.yellow)
      Text(text)
        .font(.subheadline.weight(.medium))
    }
    .padding(.horizontal, 16)
    .padding(.vertical, 10)
    .background(.ultraThinMaterial, in: Capsule())
  }

  private func showAchievementToasts(_ ids: [String]) {
    guard !ids.isEmpty else { return }
    let names = ids.compactMap { AchievementDefs.getById($0)?.name }
    guard !names.isEmpty else { return }

    toastWorkItem?.cancel()
    toastWorkItem = nil

    var delay = 0.0
    for name in names {
      let show = DispatchWorkItem { [self] in
        toastWorkItem?.cancel()
        withAnimation { achievementToast = name }
        let hide = DispatchWorkItem { [self] in
          withAnimation { achievementToast = nil }
        }
        toastWorkItem = hide
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5, execute: hide)
      }
      DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: show)
      delay += 3.0
    }
  }

  // MARK: - Timer

  private func startTimer() {
    timer?.invalidate()
    timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak session] _ in
      guard let session else { return }
      Task { @MainActor in
        guard !session.isWon else { return }
        elapsed = session.currentElapsedMs / 1000
      }
    }
  }

  private func stopTimers() {
    timer?.invalidate()
    timer = nil
    autoCompleteTimer?.invalidate()
    autoCompleteTimer = nil
  }

  private func resetScreenState() {
    elapsed = 0
    noMovesShown = false
    showWinSheet = false
    showNoMovesAlert = false
    winRewards = nil
    stopTimers()
    startTimer()
  }

  // MARK: - Auto-complete

  private func checkAutoCompleteCondition() {
    guard !session.isAutoCompleting, !session.isWon, session.checkAutoComplete() else { return }
    session.isAutoCompleting = true
    autoCompleteTimer?.invalidate()
    autoCompleteTimer = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { _ in
      DispatchQueue.main.async {
        if !session.autoCompleteStep() {
          autoCompleteTimer?.invalidate()
          autoCompleteTimer = nil
          session.isAutoCompleting = false
        }
      }
    }
  }

  // MARK: - No moves

  private func checkNoMovesCondition() {
    guard !session.isWon, !session.isAutoCompleting, !noMovesShown else { return }
    if session.checkNoMoves() {
      noMovesShown = true
      showNoMovesAlert = true
    }
  }

  private func reloadTheme() {
    let progress = ProgressStore.load()
    tableTheme = CosmeticDefs.getTableTheme(progress.selectedTableTheme)
  }

  // MARK: - Formatting

  private func formatTime(_ seconds: TimeInterval) -> String {
    let m = Int(seconds) / 60
    let s = Int(seconds) % 60
    return String(format: "%d:%02d", m, s)
  }
}

// MARK: - Confetti

private struct ConfettiPiece {
  let color: Color
  let size: CGFloat
  let angle: Double
  let radius: CGFloat
  let gravity: CGFloat
  let delay: Double
  let duration: Double
  let spin: Double
}

private struct ConfettiView: View {
  @State private var startDate: Date?

  private let pieces: [ConfettiPiece]

  init() {
    let colors: [Color] = [.yellow, .orange, .white, .pink, .cyan, .mint, .red]
    pieces = (0..<300).map { i in
      ConfettiPiece(
        color: colors[i % colors.count],
        size: CGFloat.random(in: 4...7),
        angle: Double.random(in: 0...(2 * .pi)),
        radius: CGFloat.random(in: 200...500),
        gravity: CGFloat.random(in: 100...300),
        delay: Double.random(in: 0...0.3),
        duration: Double.random(in: 1.5...3.0),
        spin: Double.random(in: 360...1080) * (i.isMultiple(of: 2) ? 1 : -1)
      )
    }
  }

  var body: some View {
    TimelineView(.animation) { timeline in
      Canvas { context, size in
        let cx = size.width / 2
        let cy = size.height * 0.32 - 200
        let now = timeline.date
        guard let start = startDate else { return }
        let elapsed = now.timeIntervalSince(start)

        for p in pieces {
          let t = elapsed - p.delay
          guard t > 0 else { continue }
          let progress = min(t / p.duration, 1.0)
          let ease = 1 - pow(1 - progress, 2)

          let x = cx + cos(p.angle) * p.radius * ease
          let y = cy + sin(p.angle) * p.radius * ease + p.gravity * ease
          let alpha = 1 - progress
          let rotation = Angle.degrees(p.spin * ease)

          context.opacity = alpha
          context.translateBy(x: x, y: y)
          context.rotate(by: rotation)
          let rect = CGRect(x: -p.size / 2, y: -p.size * 0.7, width: p.size, height: p.size * 1.4)
          context.fill(Path(roundedRect: rect, cornerRadius: 1), with: .color(p.color))
          context.rotate(by: -rotation)
          context.translateBy(x: -x, y: -y)
          context.opacity = 1
        }
      }
    }
    .onAppear { startDate = Date() }
  }
}

// MARK: - Glass Background

private extension View {
  /// Matches the Liquid Glass treatment the system gives toolbar buttons on iOS 26,
  /// falling back to a translucent material on earlier releases.
  @ViewBuilder
  func undoGlassBackground() -> some View {
    if #available(iOS 26.0, *) {
      glassEffect(.regular.interactive(), in: .circle)
    } else {
      background(
        Circle()
          .fill(.ultraThinMaterial)
          .overlay(Circle().strokeBorder(.white.opacity(0.15), lineWidth: 1))
      )
    }
  }
}
