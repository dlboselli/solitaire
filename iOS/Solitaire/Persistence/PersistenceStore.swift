import Combine
import Foundation
import os.log

struct AppSettings: Codable, Equatable {
  var drawMode: Int
  var soundEnabled: Bool
  var hapticsEnabled: Bool
  var animationsEnabled: Bool

  static let `default` = AppSettings(drawMode: 3, soundEnabled: false, hapticsEnabled: true, animationsEnabled: true)
}

@MainActor
final class PersistenceStore: ObservableObject {
  @Published private(set) var settings: AppSettings

  private let defaults = UserDefaults.standard

  init() {
    LegacyAsyncStorageMigrator.runOnceIfNeeded()
    settings = Self.loadSettings(from: UserDefaults.standard)
  }

  /// Shared path for `GameSession` bootstrap before any `PersistenceStore` instance exists.
  static func loadSettingsForBootstrap() -> AppSettings {
    LegacyAsyncStorageMigrator.runOnceIfNeeded()
    return loadSettings(from: UserDefaults.standard)
  }

  func updateSettings(_ block: (inout AppSettings) -> Void) {
    var s = settings
    block(&s)
    if s.drawMode != 1 { s.drawMode = 3 }
    settings = s
    Self.saveSettings(s, to: defaults)
  }

  private static let log = Logger(subsystem: "com.solitaire.forsavannah", category: "PersistenceStore")

  private static func loadSettings(from defaults: UserDefaults) -> AppSettings {
    if let data = defaults.data(forKey: PersistenceKeys.settingsJSON) {
      do {
        return normalize(try JSONDecoder().decode(AppSettings.self, from: data))
      } catch {
        log.error("Failed to decode settings from Data: \(error.localizedDescription, privacy: .public)")
      }
    }
    if let str = defaults.string(forKey: PersistenceKeys.settingsJSON),
       let data = str.data(using: .utf8) {
      do {
        return normalize(try JSONDecoder().decode(AppSettings.self, from: data))
      } catch {
        log.error("Failed to decode settings from String: \(error.localizedDescription, privacy: .public)")
      }
    }
    return .default
  }

  private static func normalize(_ s: AppSettings) -> AppSettings {
    var o = s
    if o.drawMode != 1 { o.drawMode = 3 }
    return o
  }

  private static func saveSettings(_ s: AppSettings, to defaults: UserDefaults) {
    do {
      let data = try JSONEncoder().encode(s)
      defaults.set(data, forKey: PersistenceKeys.settingsJSON)
    } catch {
      log.error("Failed to encode settings: \(error.localizedDescription, privacy: .public)")
    }
  }
}
