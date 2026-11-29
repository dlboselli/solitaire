import Foundation
import SwiftUI

enum AppThemeChrome {
  // Placeholder for any shared chrome components
}

/// Shared display formatting for persisted ISO-8601 dates. Stored dates come in
/// two shapes: fractional-second strings from the legacy RN AsyncStorage
/// migration (JS `toISOString()`) and whole-second strings from native writes.
enum StoredDateFormatting {
  private static let isoFormatterFrac: ISO8601DateFormatter = {
    let fmt = ISO8601DateFormatter()
    fmt.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    return fmt
  }()
  private static let isoFormatter = ISO8601DateFormatter()

  private static let displayFormatter: DateFormatter = {
    let fmt = DateFormatter()
    fmt.dateFormat = "M/dd/yy"
    return fmt
  }()

  static func parseISO(_ string: String) -> Date? {
    isoFormatterFrac.date(from: string) ?? isoFormatter.date(from: string)
  }

  /// Short display string (`M/dd/yy`), or nil if the stored value is unparseable.
  static func shortDisplay(_ iso: String) -> String? {
    guard let d = parseISO(iso) else { return nil }
    return displayFormatter.string(from: d)
  }
}
