import SwiftUI

private let sections: [(type: CosmeticType, label: String)] = [
  (.cardback, "Card backs"),
  (.table, "Table themes"),
  (.frame, "Profile frames"),
]

struct CustomizeView: View {
  @EnvironmentObject private var session: GameSession
  @State private var progress: PlayerProgress = .default

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 0) {
        ForEach(sections, id: \.type) { section in
          let items = CosmeticDefs.getByType(section.type)
          let selectedKey = getSelectedKey(section.type)

          Text(section.label)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .padding(.top, 20)
            .padding(.bottom, 10)

          LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
            ForEach(items) { item in
              cosmeticCell(item, selectedKey: selectedKey)
            }
          }
        }
      }
      .padding(.horizontal, 16)
      .padding(.bottom, 40)
    }
    .background(CosmeticDefs.getTableTheme(progress.selectedTableTheme).feltColor.ignoresSafeArea())
    .navigationTitle("Customize")
    .navigationBarTitleDisplayMode(.inline)
    .onAppear { progress = ProgressStore.load() }
    .onChange(of: session.dataVersion) { progress = ProgressStore.load() }
  }

  // MARK: - Cell

  private func cosmeticCell(_ item: CosmeticDef, selectedKey: String) -> some View {
    let isUnlocked = progress.unlockedCosmetics.contains(item.id)
    let isSelected = selectedKey == item.id

    return Button {
      guard isUnlocked else { return }
      selectCosmetic(item)
    } label: {
      VStack {
        Spacer()
        previewSwatch(item, locked: !isUnlocked)
          .padding(.bottom, 4)
        Text(item.name)
          .font(.caption2.weight(.semibold))
          .foregroundStyle(isUnlocked ? .white : .white.opacity(0.4))
          .multilineTextAlignment(.center)
          .lineLimit(2)
          .fixedSize(horizontal: false, vertical: true)
        Text("Level \(item.unlockLevel)")
          .font(.system(size: 9, weight: .bold))
          .foregroundStyle(.yellow)
          .opacity(isUnlocked ? 0 : 1)
        Spacer()
      }
      .frame(maxWidth: .infinity)
      .frame(minHeight: 110)
      .padding(8)
      .background(
        Color.white.opacity(isSelected ? 0.15 : 0.08),
        in: RoundedRectangle(cornerRadius: 14)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 14)
          .stroke(isSelected ? .white : .clear, lineWidth: 2)
      )
      .opacity(isUnlocked ? 1 : 0.6)
    }
    .buttonStyle(.plain)
  }

  // MARK: - Selection

  private func getSelectedKey(_ type: CosmeticType) -> String {
    switch type {
    case .cardback: return progress.selectedCardBack
    case .table: return progress.selectedTableTheme
    case .face: return progress.selectedCardFace
    case .frame: return progress.selectedProfileFrame
    }
  }

  private func selectCosmetic(_ c: CosmeticDef) {
    switch c.type {
    case .cardback: progress.selectedCardBack = c.id
    case .table: progress.selectedTableTheme = c.id
    case .face: progress.selectedCardFace = c.id
    case .frame: progress.selectedProfileFrame = c.id
    }
    ProgressStore.save(progress)
    session.notifyDataChanged()
  }

  // MARK: - Preview Swatches

  @ViewBuilder
  private func previewSwatch(_ cosmetic: CosmeticDef, locked: Bool) -> some View {
    switch cosmetic.preview {
    case .cardBack(let p):
      RoundedRectangle(cornerRadius: 4)
        .fill(p.backgroundColor)
        .frame(width: 40, height: 56)
        .overlay(RoundedRectangle(cornerRadius: 4).stroke(p.borderColor, lineWidth: 2))
        .opacity(locked ? 0.4 : 1)

    case .table(let p):
      ZStack(alignment: .topLeading) {
        RoundedRectangle(cornerRadius: 6)
          .fill(p.feltColor)
          .frame(width: 44, height: 32)
        VStack(spacing: 0) {
          Rectangle()
            .fill(p.headerColor)
            .frame(width: 44, height: 8)
          Spacer()
        }
        .frame(width: 44, height: 32)
        .clipShape(RoundedRectangle(cornerRadius: 6))
        RoundedRectangle(cornerRadius: 1.5)
          .fill(p.accentColor)
          .frame(width: 16, height: 3)
          .offset(x: 4, y: 25)
      }
      .opacity(locked ? 0.4 : 1)

    case .cardFace(let p):
      ZStack {
        RoundedRectangle(cornerRadius: 4)
          .fill(p.backgroundColor)
          .frame(width: 40, height: 56)
          .overlay(RoundedRectangle(cornerRadius: 4).stroke(Color.gray.opacity(0.3), lineWidth: 1))
        Text("A\u{2660}")
          .font(.system(size: 16, weight: .bold))
          .foregroundStyle(p.rankColor)
      }
      .opacity(locked ? 0.4 : 1)

    case .frame(let p):
      Circle()
        .stroke(p.borderWidth > 0 ? p.borderColor : Color.white.opacity(0.15),
                lineWidth: max(p.borderWidth, 1))
        .frame(width: 36, height: 36)
        .opacity(locked ? 0.4 : 1)
    }
  }
}
