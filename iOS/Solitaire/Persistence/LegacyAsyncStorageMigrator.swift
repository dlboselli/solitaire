import CryptoKit
import Foundation

/// Reads React Native Async Storage layout: Application Support / bundle id / RCTAsyncLocalStorage_V1 / manifest.json + MD5 files.
enum LegacyAsyncStorageMigrator {
  private static let migrationDoneKey = "Solitaire.migration.asyncStorageV1"

  private static let legacyKeys = [
    ("settings.v1", PersistenceKeys.settingsJSON),
    ("playerProgress.v1", PersistenceKeys.playerProgressJSON),
    ("gameStats.v2", PersistenceKeys.gameStatsJSON),
    ("gameStats.v1", PersistenceKeys.gameStatsLegacyV1JSON),
    ("highScores.v1", PersistenceKeys.highScoresJSON),
    ("achievements.v1", PersistenceKeys.achievementsJSON),
    ("hasLaunchedBefore", PersistenceKeys.hasLaunchedBefore),
  ]

  static func runOnceIfNeeded() {
    let defaults = UserDefaults.standard
    if defaults.bool(forKey: migrationDoneKey) { return }
    guard let reader = LegacyAsyncStorageReader() else {
      defaults.set(true, forKey: migrationDoneKey)
      return
    }
    for (asyncKey, nativeKey) in legacyKeys {
      if defaults.object(forKey: nativeKey) != nil { continue }
      guard let value = reader.value(forKey: asyncKey) else { continue }
      defaults.set(value, forKey: nativeKey)
    }
    defaults.set(true, forKey: migrationDoneKey)
  }
}

private struct LegacyAsyncStorageReader {
  let storageDirectory: URL

  init?() {
    guard let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first,
          let bundleId = Bundle.main.bundleIdentifier
    else { return nil }
    let dir = appSupport.appendingPathComponent(bundleId, isDirectory: true)
      .appendingPathComponent("RCTAsyncLocalStorage_V1", isDirectory: true)
    guard FileManager.default.fileExists(atPath: dir.path) else { return nil }
    self.storageDirectory = dir
  }

  func value(forKey key: String) -> String? {
    let manifestURL = storageDirectory.appendingPathComponent("manifest.json")
    guard let data = try? Data(contentsOf: manifestURL),
          let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let entry = obj[key]
    else { return nil }

    if let s = entry as? String { return s }
    if entry is NSNull {
      let name = Self.md5Hex(key)
      let fileURL = storageDirectory.appendingPathComponent(name)
      return try? String(contentsOf: fileURL, encoding: .utf8)
    }
    return nil
  }

  private static func md5Hex(_ string: String) -> String {
    let digest = Insecure.MD5.hash(data: Data(string.utf8))
    return digest.map { String(format: "%02x", $0) }.joined()
  }
}
