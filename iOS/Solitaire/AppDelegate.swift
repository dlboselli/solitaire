import SwiftUI

@main
struct SolitaireNativeApp: App {
  @StateObject private var persistence = PersistenceStore()
  @StateObject private var gameSession = GameSession()

  var body: some Scene {
    WindowGroup {
      SolitaireRootView()
        .environmentObject(persistence)
        .environmentObject(gameSession)
    }
  }
}
