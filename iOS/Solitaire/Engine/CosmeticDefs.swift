import SwiftUI

enum CosmeticType: String, CaseIterable {
  case cardback, table, face, frame
}

struct CardBackPreview {
  var backgroundColor: Color
  var borderColor: Color
}

struct TableThemePreview {
  var feltColor: Color
  var headerColor: Color
  var accentColor: Color
}

struct CardFacePreview {
  var style: String
  var rankColor: Color
  var backgroundColor: Color
}

struct FramePreview {
  var borderColor: Color
  var borderWidth: CGFloat
  var glowColor: Color?
}

enum CosmeticPreview {
  case cardBack(CardBackPreview)
  case table(TableThemePreview)
  case cardFace(CardFacePreview)
  case frame(FramePreview)
}

struct CosmeticDef: Identifiable {
  var id: String
  var name: String
  var type: CosmeticType
  var unlockLevel: Int
  var preview: CosmeticPreview
}

// MARK: - Data

private let cardBacks: [CosmeticDef] = [
  CosmeticDef(id: "cardback_classic", name: "Match Theme", type: .cardback, unlockLevel: 0,
              preview: .cardBack(CardBackPreview(backgroundColor: Color(hex: 0x1A6B40), borderColor: Color(hex: 0x86EFAC)))),
  CosmeticDef(id: "cardback_royal", name: "Royal Blue", type: .cardback, unlockLevel: 3,
              preview: .cardBack(CardBackPreview(backgroundColor: Color(hex: 0x1E3A5F), borderColor: Color(hex: 0x60A5FA)))),
  CosmeticDef(id: "cardback_crimson", name: "Crimson", type: .cardback, unlockLevel: 6,
              preview: .cardBack(CardBackPreview(backgroundColor: Color(hex: 0x7F1D1D), borderColor: Color(hex: 0xFCA5A5)))),
  CosmeticDef(id: "cardback_gold", name: "Gold Foil", type: .cardback, unlockLevel: 10,
              preview: .cardBack(CardBackPreview(backgroundColor: Color(hex: 0x78350F), borderColor: Color(hex: 0xFDE68A)))),
  CosmeticDef(id: "cardback_night", name: "Night Sky", type: .cardback, unlockLevel: 15,
              preview: .cardBack(CardBackPreview(backgroundColor: Color(hex: 0x0F172A), borderColor: Color(hex: 0x818CF8)))),
  CosmeticDef(id: "cardback_emerald", name: "Charcoal", type: .cardback, unlockLevel: 20,
              preview: .cardBack(CardBackPreview(backgroundColor: Color(hex: 0x27272A), borderColor: Color(hex: 0xA1A1AA)))),
]

private let tableThemes: [CosmeticDef] = [
  CosmeticDef(id: "table_classic", name: "Classic Green", type: .table, unlockLevel: 0,
              preview: .table(TableThemePreview(feltColor: Color(hex: 0x0F4D2E), headerColor: Color(hex: 0x0D3F25), accentColor: Color(hex: 0x86EFAC)))),
  CosmeticDef(id: "table_navy", name: "Navy", type: .table, unlockLevel: 5,
              preview: .table(TableThemePreview(feltColor: Color(hex: 0x1E293B), headerColor: Color(hex: 0x0F172A), accentColor: Color(hex: 0x93C5FD)))),
  CosmeticDef(id: "table_burgundy", name: "Burgundy", type: .table, unlockLevel: 9,
              preview: .table(TableThemePreview(feltColor: Color(hex: 0x4A1526), headerColor: Color(hex: 0x3B0E1E), accentColor: Color(hex: 0xFCA5A5)))),
  CosmeticDef(id: "table_charcoal", name: "Charcoal", type: .table, unlockLevel: 14,
              preview: .table(TableThemePreview(feltColor: Color(hex: 0x27272A), headerColor: Color(hex: 0x18181B), accentColor: Color(hex: 0xA1A1AA)))),
  CosmeticDef(id: "table_purple", name: "Royal Purple", type: .table, unlockLevel: 19,
              preview: .table(TableThemePreview(feltColor: Color(hex: 0x2E1065), headerColor: Color(hex: 0x1E0A4A), accentColor: Color(hex: 0xC4B5FD)))),
]

private let cardFaces: [CosmeticDef] = [
  CosmeticDef(id: "face_simplified", name: "Simplified", type: .face, unlockLevel: 0,
              preview: .cardFace(CardFacePreview(style: "simplified", rankColor: Color(hex: 0x111827), backgroundColor: .white))),
]

private let profileFrames: [CosmeticDef] = [
  CosmeticDef(id: "frame_none", name: "None", type: .frame, unlockLevel: 0,
              preview: .frame(FramePreview(borderColor: .clear, borderWidth: 0))),
  CosmeticDef(id: "frame_bronze", name: "Bronze", type: .frame, unlockLevel: 8,
              preview: .frame(FramePreview(borderColor: Color(hex: 0xCD7F32), borderWidth: 3, glowColor: Color(hex: 0xCD7F32).opacity(0.3)))),
  CosmeticDef(id: "frame_silver", name: "Silver", type: .frame, unlockLevel: 18,
              preview: .frame(FramePreview(borderColor: Color(hex: 0xC0C0C0), borderWidth: 3, glowColor: Color(hex: 0xC0C0C0).opacity(0.3)))),
  CosmeticDef(id: "frame_gold", name: "Gold", type: .frame, unlockLevel: 24,
              preview: .frame(FramePreview(borderColor: Color(hex: 0xFFD700), borderWidth: 3, glowColor: Color(hex: 0xFFD700).opacity(0.4)))),
  CosmeticDef(id: "frame_diamond", name: "Diamond", type: .frame, unlockLevel: 35,
              preview: .frame(FramePreview(borderColor: Color(hex: 0xB9F2FF), borderWidth: 4, glowColor: Color(hex: 0xB9F2FF).opacity(0.5)))),
]

private let allCosmetics: [CosmeticDef] =
  cardBacks + tableThemes + cardFaces + profileFrames

// MARK: - Public API

enum CosmeticDefs {
  static func getAll() -> [CosmeticDef] { allCosmetics }

  static func getByType(_ type: CosmeticType) -> [CosmeticDef] {
    allCosmetics.filter { $0.type == type }
  }

  static func getById(_ id: String) -> CosmeticDef? {
    allCosmetics.first { $0.id == id }
  }

  static func getNewUnlocksForLevel(oldLevel: Int, newLevel: Int) -> [CosmeticDef] {
    allCosmetics.filter { $0.unlockLevel > oldLevel && $0.unlockLevel <= newLevel }
  }

  static func getTableTheme(_ id: String) -> TableThemePreview {
    if case .table(let t) = tableThemes.first(where: { $0.id == id })?.preview { return t }
    if case .table(let t) = tableThemes[0].preview { return t }
    return TableThemePreview(feltColor: Color(hex: 0x0F4D2E), headerColor: Color(hex: 0x0D3F25), accentColor: Color(hex: 0x86EFAC))
  }

  static func getCardBack(_ id: String) -> CardBackPreview {
    if case .cardBack(let p) = cardBacks.first(where: { $0.id == id })?.preview { return p }
    if case .cardBack(let p) = cardBacks[0].preview { return p }
    return CardBackPreview(backgroundColor: Color(hex: 0x1A6B40), borderColor: Color(hex: 0x86EFAC))
  }

  static func getCardFace(_ id: String) -> CardFacePreview {
    if case .cardFace(let p) = cardFaces.first(where: { $0.id == id })?.preview { return p }
    if case .cardFace(let p) = cardFaces[0].preview { return p }
    return CardFacePreview(style: "simplified", rankColor: Color(hex: 0x111827), backgroundColor: .white)
  }

  static func getProfileFrame(_ id: String) -> FramePreview {
    if case .frame(let p) = profileFrames.first(where: { $0.id == id })?.preview { return p }
    return FramePreview(borderColor: .clear, borderWidth: 0)
  }
}

// MARK: - Color hex helper

extension Color {
  init(hex: UInt32, opacity: Double = 1.0) {
    let r = Double((hex >> 16) & 0xFF) / 255
    let g = Double((hex >> 8) & 0xFF) / 255
    let b = Double(hex & 0xFF) / 255
    self.init(.sRGB, red: r, green: g, blue: b, opacity: opacity)
  }
}
