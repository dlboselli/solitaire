import SwiftUI

private let columnSpacing: CGFloat = 3
private let topRowSpacing: CGFloat = 4
private let boardHPadding: CGFloat = 6

struct PileFrameKey: PreferenceKey {
  static var defaultValue: [String: CGRect] = [:]
  static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
    value.merge(nextValue()) { $1 }
  }
}

struct GameBoardView: View {
  @EnvironmentObject private var session: GameSession
  @EnvironmentObject private var persistence: PersistenceStore

  @State private var dragSource: MoveSource? = nil
  @State private var dragOffset: CGSize = .zero
  @State private var dragAnchor: CGPoint = .zero
  @State private var dragCards: [Card] = []
  @State private var pileFrames: [String: CGRect] = [:]

  @State private var progress: PlayerProgress = .default

  private var disabled: Bool { session.isAutoCompleting }
  private var cardFace: CardFacePreview { CosmeticDefs.getCardFace(progress.selectedCardFace) }
  private var cardBack: CardBackPreview { CosmeticDefs.getCardBack(progress.selectedCardBack) }

  var body: some View {
    GeometryReader { geo in
      let cardW = (geo.size.width - boardHPadding * 2 - columnSpacing * 6) / 7
      let cardH = cardW * cardAspect
      let tableauOffset = cardH * 0.28

      ZStack {
        VStack(spacing: 10) {
          topRow(cardW: cardW, cardH: cardH)
          tableauArea(cardW: cardW, cardH: cardH, tableauOffset: tableauOffset)
        }
        .padding(.horizontal, boardHPadding)
        .coordinateSpace(name: "board")

        dragOverlay(cardW: cardW, cardH: cardH, tableauOffset: tableauOffset)
      }
      .onPreferenceChange(PileFrameKey.self) { pileFrames = $0 }
    }
    .onAppear { progress = ProgressStore.load() }
    .onChange(of: session.dataVersion) { progress = ProgressStore.load() }
  }

  // MARK: - Top Row

  private func topRow(cardW: CGFloat, cardH: CGFloat) -> some View {
    HStack(spacing: topRowSpacing) {
      ForEach(0..<4, id: \.self) { i in
        foundationSlot(index: i, cardW: cardW)
      }
      Spacer(minLength: 0)
      wasteSlot(cardW: cardW)
      stockSlot(cardW: cardW)
    }
  }

  private func foundationSlot(index: Int, cardW: CGFloat) -> some View {
    let pile = session.game.foundations[index]
    return ZStack {
      EmptyPileView(width: cardW)
      if let top = pile.last {
        NativeCardView(card: top, width: cardW, faceStyle: cardFace, backStyle: cardBack)
          .onTapGesture { tapCard(source: MoveSource(pile: .foundation, index: index, cardIndex: pile.count - 1)) }
      }
    }
    .accessibilityElement(children: .combine)
    .accessibilityLabel(pile.isEmpty ? "Foundation \(index + 1), empty" : "Foundation \(index + 1), \(pile.last!.accessibilityName)")
    .background(
      GeometryReader { g in
        Color.clear.preference(key: PileFrameKey.self, value: ["f\(index)": g.frame(in: .named("board"))])
      }
    )
  }

  private func wasteSlot(cardW: CGFloat) -> some View {
    let waste = session.game.waste
    let drawMode = session.game.drawMode
    let fanCount = drawMode == 1 ? 1 : min(3, waste.count)
    let fanOffset = cardW * 0.3
    let totalWidth = cardW + CGFloat(max(fanCount - 1, 0)) * fanOffset

    return ZStack(alignment: .leading) {
      Color.clear
        .frame(width: totalWidth, height: cardW * cardAspect)

      if !waste.isEmpty {
        let visible = Array(waste.suffix(fanCount))
        let isDragging = dragSource?.pile == .waste

        ForEach(Array(visible.enumerated()), id: \.element.id) { i, card in
          let isTop = i == visible.count - 1
          NativeCardView(card: card, width: cardW, faceStyle: cardFace, backStyle: cardBack)
            .offset(x: CGFloat(i) * fanOffset)
            .zIndex(Double(i))
            .opacity(isTop && isDragging ? 0 : 1)
            .allowsHitTesting(isTop)
            .onTapGesture {
              guard isTop else { return }
              tapCard(source: MoveSource(pile: .waste, index: 0, cardIndex: waste.count - 1))
            }
            .gesture(isTop ? cardDragGesture(
              source: MoveSource(pile: .waste, index: 0, cardIndex: waste.count - 1),
              cards: [card]
            ) : nil)
        }
      }
    }
    .frame(width: totalWidth, alignment: .leading)
    .background(
      GeometryReader { g in
        Color.clear.preference(key: PileFrameKey.self, value: ["w0": g.frame(in: .named("board"))])
      }
    )
  }

  private func stockSlot(cardW: CGFloat) -> some View {
    let stock = session.game.stock
    return ZStack {
      EmptyPileView(width: cardW, label: stock.isEmpty && session.game.waste.isEmpty ? "" : "↻")
      if !stock.isEmpty {
        NativeCardView(card: Card(suit: .spades, rank: .A, faceUp: false), width: cardW, backStyle: cardBack)
      }
    }
    .accessibilityElement(children: .ignore)
    .accessibilityLabel(stock.isEmpty ? "Stock, empty. Tap to recycle waste" : "Stock, \(stock.count) cards. Tap to draw")
    .accessibilityAddTraits(.isButton)
    .onTapGesture {
      guard !disabled else { return }
      let wasEmpty = session.game.stock.isEmpty
      session.drawFromStock()
      if wasEmpty {
        FeedbackManager.shared.stockRecycled()
      } else {
        FeedbackManager.shared.cardDrawn()
      }
    }
  }

  // MARK: - Tableau

  private func tableauArea(cardW: CGFloat, cardH: CGFloat, tableauOffset: CGFloat) -> some View {
    HStack(alignment: .top, spacing: columnSpacing) {
      ForEach(0..<7, id: \.self) { col in
        tableauColumn(col: col, cardW: cardW, cardH: cardH, tableauOffset: tableauOffset)
      }
    }
  }

  private func tableauColumn(col: Int, cardW: CGFloat, cardH: CGFloat, tableauOffset: CGFloat) -> some View {
    let pile = session.game.tableau[col]
    let totalHeight = pile.isEmpty ? cardH : cardH + CGFloat(pile.count - 1) * tableauOffset

    return ZStack(alignment: .top) {
      Color.clear
        .frame(width: cardW, height: cardH)
        .background(
          GeometryReader { g in
            Color.clear.preference(key: PileFrameKey.self, value: ["t\(col)": g.frame(in: .named("board"))])
          }
        )

      ForEach(Array(pile.enumerated()), id: \.element.id) { ci, card in
        let isDraggedAway = isCardBeingDragged(pile: .tableau, colIndex: col, cardIndex: ci)
        NativeCardView(card: card, width: cardW, faceStyle: cardFace, backStyle: cardBack)
          .offset(y: CGFloat(ci) * tableauOffset)
          .animation(cardAnimation, value: session.game.tableau[col].count)
          .opacity(isDraggedAway ? 0 : 1)
          .zIndex(Double(ci))
          .allowsHitTesting(card.faceUp && !disabled)
          .onTapGesture {
            guard card.faceUp else { return }
            tapCard(source: MoveSource(pile: .tableau, index: col, cardIndex: ci))
          }
          .gesture(card.faceUp ? cardDragGesture(
            source: MoveSource(pile: .tableau, index: col, cardIndex: ci),
            cards: Array(pile.suffix(from: ci))
          ) : nil)
      }
    }
    .frame(width: cardW, height: totalHeight, alignment: .top)
  }

  // MARK: - Drag overlay

  @ViewBuilder
  private func dragOverlay(cardW: CGFloat, cardH: CGFloat, tableauOffset: CGFloat) -> some View {
    if let _ = dragSource, !dragCards.isEmpty {
      ZStack(alignment: .top) {
        ForEach(Array(dragCards.enumerated()), id: \.element.id) { i, card in
          NativeCardView(card: card, width: cardW, faceStyle: cardFace, backStyle: cardBack)
            .offset(y: CGFloat(i) * tableauOffset)
        }
      }
      .position(x: dragAnchor.x + dragOffset.width,
                y: dragAnchor.y + dragOffset.height)
      .allowsHitTesting(false)
      .zIndex(1000)
    }
  }

  // MARK: - Tap

  private func tapCard(source: MoveSource) {
    guard !disabled else { return }
    guard let target = GameEngine.getSmartMoveTarget(session.game, source: source) else {
      FeedbackManager.shared.invalidMove()
      return
    }
    session.applyMove(source: source, target: target)
    FeedbackManager.shared.cardPlaced()
  }

  // MARK: - Drag

  private func cardDragGesture(source: MoveSource, cards: [Card]) -> some Gesture {
    DragGesture(coordinateSpace: .named("board"))
      .onChanged { value in
        guard !disabled else { return }
        if dragSource == nil {
          dragSource = source
          dragCards = cards
          dragAnchor = value.startLocation
        }
        dragOffset = value.translation
      }
      .onEnded { value in
        guard !disabled, let src = dragSource else {
          resetDrag()
          return
        }
        let dropPoint = value.location
        if let target = findDropTarget(at: dropPoint, source: src) {
          session.applyMove(source: src, target: target)
          FeedbackManager.shared.cardPlaced()
        }
        resetDrag()
      }
  }

  private var cardAnimation: Animation? {
    persistence.settings.animationsEnabled ? .easeInOut(duration: 0.2) : nil
  }

  private func resetDrag() {
    dragSource = nil
    dragOffset = .zero
    dragAnchor = .zero
    dragCards = []
  }

  private func isCardBeingDragged(pile: PileKind, colIndex: Int, cardIndex: Int) -> Bool {
    guard let src = dragSource else { return false }
    if src.pile != pile { return false }
    if pile == .waste { return true }
    if pile == .tableau { return src.index == colIndex && cardIndex >= src.cardIndex }
    return false
  }

  private func findDropTarget(at point: CGPoint, source: MoveSource) -> MoveTarget? {
    var best: (target: MoveTarget, dist: CGFloat)?

    for f in 0..<4 {
      guard let frame = pileFrames["f\(f)"] else { continue }
      let center = CGPoint(x: frame.midX, y: frame.midY)
      let d = hypot(point.x - center.x, point.y - center.y)
      let threshold = max(frame.width, frame.height) * 1.5
      guard d < threshold else { continue }
      let tgt = MoveTarget(pile: .foundation, index: f)
      guard GameEngine.isLegalMove(session.game, source: source, target: tgt) else { continue }
      if best == nil || d < best!.dist { best = (tgt, d) }
    }

    for t in 0..<7 {
      guard let frame = pileFrames["t\(t)"] else { continue }
      let expandedFrame = CGRect(
        x: frame.origin.x,
        y: frame.origin.y,
        width: frame.width,
        height: max(frame.height, frame.width * cardAspect + CGFloat(session.game.tableau[t].count) * frame.width * cardAspect * 0.28)
      )
      let center = CGPoint(x: expandedFrame.midX, y: expandedFrame.midY)
      let d = hypot(point.x - center.x, point.y - center.y)
      let threshold = max(expandedFrame.width, expandedFrame.height) * 1.2
      guard d < threshold else { continue }
      if source.pile == .tableau && source.index == t { continue }
      let tgt = MoveTarget(pile: .tableau, index: t)
      guard GameEngine.isLegalMove(session.game, source: source, target: tgt) else { continue }
      if best == nil || d < best!.dist { best = (tgt, d) }
    }

    return best?.target
  }
}
