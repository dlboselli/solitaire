import Foundation

private let suitsOrdered: [Suit] = [.hearts, .diamonds, .clubs, .spades]

enum GameEngine {
  static let autoDeuceCap = 8

  static func newGame(drawMode: Int = 3) -> GameState {
    var deck = Deck.createDeck()
    Deck.shuffle(&deck)
    return deal(deck: deck, drawMode: drawMode)
  }

  /// Deterministic deal using `Deck.createDeck()` order (tests / golden parity).
  static func newGameUnshuffledForTesting(drawMode: Int = 1) -> GameState {
    deal(deck: Deck.createDeck(), drawMode: drawMode)
  }

  private static func deal(deck: [Card], drawMode: Int) -> GameState {
    var tableau: [[Card]] = []
    var idx = 0
    for col in 0..<7 {
      var pile: [Card] = []
      for row in 0...col {
        var card = deck[idx]
        idx += 1
        card.faceUp = row == col
        pile.append(card)
      }
      tableau.append(pile)
    }
    let stock = deck[idx...].map { c -> Card in
      var x = c
      x.faceUp = false
      return x
    }
    return GameState(
      tableau: tableau,
      foundations: [[], [], [], []],
      stock: Array(stock),
      waste: [],
      drawMode: drawMode == 1 ? 1 : 3,
      moveCount: 0,
      score: 0,
      startTime: 0,
      accumulatedMs: 0,
      status: .playing
    )
  }

  /// Foundations A–Q per suit; K on tableau; quick win for debugging.
  static func newAlmostWonGame(drawMode: Int = 3) -> GameState {
    let foundations: [[Card]] = suitsOrdered.map { suit in
      Rank.ordered.dropLast().map { rank in
        Card(suit: suit, rank: rank, faceUp: true)
      }
    }
    var tableau: [[Card]] = suitsOrdered.map { suit in
      [Card(suit: suit, rank: .K, faceUp: true)]
    }
    for _ in 4..<7 {
      tableau.append([])
    }
    return GameState(
      tableau: tableau,
      foundations: foundations,
      stock: [],
      waste: [],
      drawMode: drawMode == 1 ? 1 : 3,
      moveCount: 42,
      score: 600,
      startTime: Date().timeIntervalSince1970 * 1000,
      accumulatedMs: 0,
      status: .playing
    )
  }

  /// No stock/waste; all tableau face-down — no legal moves.
  static func newNoMovesGame(drawMode: Int = 3) -> GameState {
    let deck = Deck.createDeck()
    var tableau: [[Card]] = []
    var idx = 0
    for col in 0..<7 {
      var pile: [Card] = []
      for _ in 0...col {
        var c = deck[idx]
        idx += 1
        c.faceUp = false
        pile.append(c)
      }
      tableau.append(pile)
    }
    return GameState(
      tableau: tableau,
      foundations: [[], [], [], []],
      stock: [],
      waste: [],
      drawMode: drawMode == 1 ? 1 : 3,
      moveCount: 20,
      score: 100,
      startTime: Date().timeIntervalSince1970 * 1000,
      accumulatedMs: 0,
      status: .playing
    )
  }

  static func topCard(_ pile: [Card]) -> Card? {
    pile.last
  }

  // MARK: - Validation

  private static func canPlaceOnTableau(_ card: Card, targetPile: [Card]) -> Bool {
    if targetPile.isEmpty {
      return card.rank.rankValue == 13
    }
    guard let top = topCard(targetPile), top.faceUp else { return false }
    return card.suit.colorKind != top.suit.colorKind && card.rank.rankValue == top.rank.rankValue - 1
  }

  private static func canPlaceOnFoundation(_ card: Card, foundationPile: [Card]) -> Bool {
    if foundationPile.isEmpty {
      return card.rank.rankValue == 1
    }
    guard let top = topCard(foundationPile) else { return false }
    return card.suit == top.suit && card.rank.rankValue == top.rank.rankValue + 1
  }

  static func isLegalMove(_ state: GameState, source: MoveSource, target: MoveTarget) -> Bool {
    if source.pile == .stock {
      return false
    }
    if source.pile == .foundation {
      guard source.index >= 0, source.index < state.foundations.count else { return false }
      guard target.pile != .tableau || (target.index >= 0 && target.index < state.tableau.count) else { return false }
      let fPile = state.foundations[source.index]
      guard let card = topCard(fPile) else { return false }
      if target.pile == .tableau {
        return canPlaceOnTableau(card, targetPile: state.tableau[target.index])
      }
      return false
    }
    if source.pile == .waste {
      guard let card = topCard(state.waste) else { return false }
      if target.pile == .tableau {
        guard target.index >= 0, target.index < state.tableau.count else { return false }
        return canPlaceOnTableau(card, targetPile: state.tableau[target.index])
      }
      if target.pile == .foundation {
        guard target.index >= 0, target.index < state.foundations.count else { return false }
        return canPlaceOnFoundation(card, foundationPile: state.foundations[target.index])
      }
      return false
    }
    if source.pile == .tableau {
      guard source.index >= 0, source.index < state.tableau.count else { return false }
      let srcPile = state.tableau[source.index]
      let cardIdx = source.cardIndex
      guard cardIdx >= 0, cardIdx < srcPile.count else { return false }
      let card = srcPile[cardIdx]
      guard card.faceUp else { return false }
      if target.pile == .foundation {
        guard target.index >= 0, target.index < state.foundations.count else { return false }
        guard cardIdx == srcPile.count - 1 else { return false }
        return canPlaceOnFoundation(card, foundationPile: state.foundations[target.index])
      }
      if target.pile == .tableau {
        guard target.index >= 0, target.index < state.tableau.count else { return false }
        guard source.index != target.index else { return false }
        return canPlaceOnTableau(card, targetPile: state.tableau[target.index])
      }
    }
    return false
  }

  private static func scoreForMove(source: MoveSource, target: MoveTarget, flipped: Bool) -> Int {
    var pts = 0
    if target.pile == .foundation { pts += 10 }
    if source.pile == .waste && target.pile == .tableau { pts += 5 }
    if source.pile == .tableau && target.pile == .tableau && flipped { pts += 5 }
    if source.pile == .foundation && target.pile == .tableau { pts -= 15 }
    return pts
  }

  // MARK: - Apply

  static func drawFromStock(_ state: GameState) -> (state: GameState, move: Move)? {
    if state.stock.isEmpty && state.waste.isEmpty { return nil }
    var s = cloneState(state)

    if s.stock.isEmpty {
      s.stock = s.waste.reversed().map { c in
        var x = c
        x.faceUp = false
        return x
      }
      s.waste = []
      let scoreBefore = s.score
      s.score = max(0, s.score - 100)
      s.moveCount += 1
      let move = Move(
        source: MoveSource(pile: .stock, index: 0, cardIndex: 0),
        target: MoveTarget(pile: .stock, index: 0),
        cardCount: 0,
        flippedCard: false,
        // Store the applied delta (post-clamp) so undo restores exactly.
        scoreChange: s.score - scoreBefore,
        previousWasteLength: state.waste.count
      )
      return (s, move)
    }

    let count = min(s.drawMode, s.stock.count)
    let drawn = s.stock.suffix(count).map { c -> Card in
      var x = c
      x.faceUp = true
      return x
    }
    s.stock.removeLast(count)
    s.waste.append(contentsOf: drawn)
    s.moveCount += 1
    let move = Move(
      source: MoveSource(pile: .stock, index: 0, cardIndex: 0),
      target: MoveTarget(pile: .waste, index: 0),
      cardCount: count,
      flippedCard: false,
      scoreChange: 0,
      previousWasteLength: state.waste.count
    )
    return (s, move)
  }

  static func applyMove(_ state: GameState, source: MoveSource, target: MoveTarget) -> (state: GameState, move: Move)? {
    guard isLegalMove(state, source: source, target: target) else { return nil }
    var s = cloneState(state)
    var flipped = false
    var cardCount = 1

    if source.pile == .waste {
      guard let card = s.waste.popLast() else { return nil }
      if target.pile == .tableau {
        s.tableau[target.index].append(card)
      } else {
        s.foundations[target.index].append(card)
      }
    } else if source.pile == .foundation {
      guard let card = s.foundations[source.index].popLast() else { return nil }
      s.tableau[target.index].append(card)
    } else if source.pile == .tableau {
      var srcPile = s.tableau[source.index]
      cardCount = srcPile.count - source.cardIndex
      let moving = Array(srcPile.suffix(cardCount))
      srcPile.removeLast(cardCount)
      s.tableau[source.index] = srcPile
      if target.pile == .foundation {
        s.foundations[target.index].append(moving[0])
      } else {
        s.tableau[target.index].append(contentsOf: moving)
      }
      let updatedSrc = s.tableau[source.index]
      if let last = updatedSrc.last, !last.faceUp {
        var pile = updatedSrc
        var lc = last
        lc.faceUp = true
        pile[pile.count - 1] = lc
        s.tableau[source.index] = pile
        flipped = true
      }
    }

    let sc = scoreForMove(source: source, target: target, flipped: flipped)
    let scoreBefore = s.score
    s.score = max(0, s.score + sc)
    s.moveCount += 1
    if isWon(s) {
      s.status = .won
    }
    let move = Move(
      source: source,
      target: target,
      cardCount: cardCount,
      flippedCard: flipped,
      // Store the applied delta (post-clamp) so undo restores exactly.
      scoreChange: s.score - scoreBefore,
      previousWasteLength: nil
    )
    return (s, move)
  }

  static func undoMove(_ state: GameState, move: Move) -> GameState {
    var s = cloneState(state)
    s.status = .playing

    if move.source.pile == .stock && move.target.pile == .stock {
      s.waste = s.stock.reversed().map { c in
        var x = c
        x.faceUp = true
        return x
      }
      s.stock = []
    } else if move.source.pile == .stock && move.target.pile == .waste {
      let n = move.cardCount
      guard n > 0, s.waste.count >= n else { return s }
      let drawn = Array(s.waste.suffix(n))
      s.waste.removeLast(n)
      s.stock.append(contentsOf: drawn.map { c in
        var x = c
        x.faceUp = false
        return x
      })
    } else {
      if move.source.pile == .tableau && move.flippedCard {
        var srcPile = s.tableau[move.source.index]
        if !srcPile.isEmpty {
          var bottom = srcPile[srcPile.count - 1]
          bottom.faceUp = false
          srcPile[srcPile.count - 1] = bottom
          s.tableau[move.source.index] = srcPile
        }
      }
      let cards: [Card]
      if move.target.pile == .foundation {
        guard let c = s.foundations[move.target.index].popLast() else { return s }
        cards = [c]
      } else {
        let n = move.cardCount
        guard s.tableau[move.target.index].count >= n else { return s }
        cards = Array(s.tableau[move.target.index].suffix(n))
        s.tableau[move.target.index].removeLast(n)
      }
      if move.source.pile == .waste {
        s.waste.append(contentsOf: cards)
      } else if move.source.pile == .foundation {
        s.foundations[move.source.index].append(contentsOf: cards)
      } else {
        s.tableau[move.source.index].append(contentsOf: cards)
      }
    }

    s.score = max(0, s.score - move.scoreChange)
    s.moveCount = max(0, s.moveCount - 1)
    return s
  }

  // MARK: - Win / autocomplete

  static func isWon(_ state: GameState) -> Bool {
    state.foundations.allSatisfy { $0.count == 13 }
  }

  static func canAutoComplete(_ state: GameState) -> Bool {
    if !state.stock.isEmpty || !state.waste.isEmpty { return false }
    return state.tableau.allSatisfy { col in col.allSatisfy(\.faceUp) }
  }

  static func getAutoCompleteMove(_ state: GameState) -> (source: MoveSource, target: MoveTarget)? {
    for t in 0..<7 {
      let col = state.tableau[t]
      guard !col.isEmpty else { continue }
      for f in 0..<4 {
        let source = MoveSource(pile: .tableau, index: t, cardIndex: col.count - 1)
        let target = MoveTarget(pile: .foundation, index: f)
        if isLegalMove(state, source: source, target: target) {
          return (source, target)
        }
      }
    }
    return nil
  }

  static func getAutoDeuceOntoAceMove(_ state: GameState) -> (source: MoveSource, target: MoveTarget)? {
    for f in 0..<4 {
      let fPile = state.foundations[f]
      guard let ace = topCard(fPile), ace.rank.rankValue == 1 else { continue }
      let suit = ace.suit
      if !state.waste.isEmpty, let w = topCard(state.waste), w.rank == .r2, w.suit == suit {
        let source = MoveSource(pile: .waste, index: 0, cardIndex: state.waste.count - 1)
        let target = MoveTarget(pile: .foundation, index: f)
        if isLegalMove(state, source: source, target: target) { return (source, target) }
      }
      for t in 0..<7 {
        let col = state.tableau[t]
        guard let c = col.last, c.rank == .r2, c.suit == suit else { continue }
        let source = MoveSource(pile: .tableau, index: t, cardIndex: col.count - 1)
        let target = MoveTarget(pile: .foundation, index: f)
        if isLegalMove(state, source: source, target: target) { return (source, target) }
      }
    }
    return nil
  }

  // MARK: - Hints / targets

  static func hasAvailableMoves(_ state: GameState) -> Bool {
    if !state.stock.isEmpty { return true }
    // The waste recycles into the stock indefinitely, so every waste card is
    // potentially reachable — check them all, not just the top one.
    for card in state.waste {
      for f in 0..<4 where canPlaceOnFoundation(card, foundationPile: state.foundations[f]) {
        return true
      }
      for t in 0..<7 where canPlaceOnTableau(card, targetPile: state.tableau[t]) {
        return true
      }
    }
    for t in 0..<7 {
      let col = state.tableau[t]
      for ci in 0..<col.count where col[ci].faceUp {
        let src = MoveSource(pile: .tableau, index: t, cardIndex: ci)
        for f in 0..<4 {
          if isLegalMove(state, source: src, target: MoveTarget(pile: .foundation, index: f)) { return true }
        }
        for t2 in 0..<7 where t != t2 {
          if isLegalMove(state, source: src, target: MoveTarget(pile: .tableau, index: t2)) { return true }
        }
      }
    }
    return false
  }

  static func getHint(_ state: GameState) -> (source: MoveSource, target: MoveTarget)? {
    if !state.waste.isEmpty {
      for f in 0..<4 {
        let src = MoveSource(pile: .waste, index: 0, cardIndex: state.waste.count - 1)
        let tgt = MoveTarget(pile: .foundation, index: f)
        if isLegalMove(state, source: src, target: tgt) { return (src, tgt) }
      }
    }
    for t in 0..<7 {
      let col = state.tableau[t]
      guard !col.isEmpty else { continue }
      let topIdx = col.count - 1
      for f in 0..<4 {
        let src = MoveSource(pile: .tableau, index: t, cardIndex: topIdx)
        let tgt = MoveTarget(pile: .foundation, index: f)
        if isLegalMove(state, source: src, target: tgt) { return (src, tgt) }
      }
    }
    if !state.waste.isEmpty {
      for t in 0..<7 {
        let src = MoveSource(pile: .waste, index: 0, cardIndex: state.waste.count - 1)
        let tgt = MoveTarget(pile: .tableau, index: t)
        if isLegalMove(state, source: src, target: tgt) { return (src, tgt) }
      }
    }
    for t in 0..<7 {
      let col = state.tableau[t]
      for ci in 0..<col.count where col[ci].faceUp {
        for t2 in 0..<7 where t != t2 {
          let src = MoveSource(pile: .tableau, index: t, cardIndex: ci)
          let tgt = MoveTarget(pile: .tableau, index: t2)
          if isLegalMove(state, source: src, target: tgt) { return (src, tgt) }
        }
      }
    }
    return nil
  }

  static func getValidTargets(_ state: GameState, source: MoveSource) -> [MoveTarget] {
    var targets: [MoveTarget] = []
    for f in 0..<4 {
      let tgt = MoveTarget(pile: .foundation, index: f)
      if isLegalMove(state, source: source, target: tgt) { targets.append(tgt) }
    }
    for t in 0..<7 {
      let tgt = MoveTarget(pile: .tableau, index: t)
      if isLegalMove(state, source: source, target: tgt) { targets.append(tgt) }
    }
    return targets
  }

  static func getSmartMoveTarget(_ state: GameState, source: MoveSource) -> MoveTarget? {
    let targets = getValidTargets(state, source: source)
    if targets.isEmpty { return nil }
    let srcPile: [Card]? = source.pile == .tableau && source.index >= 0 && source.index < state.tableau.count
      ? state.tableau[source.index] : nil
    let card: Card
    switch source.pile {
    case .waste:
      guard let c = topCard(state.waste) else { return nil }
      card = c
    case .foundation:
      guard source.index >= 0, source.index < state.foundations.count,
            let c = topCard(state.foundations[source.index]) else { return nil }
      card = c
    case .tableau:
      guard let pile = srcPile, source.cardIndex >= 0, source.cardIndex < pile.count else { return nil }
      card = pile[source.cardIndex]
    case .stock:
      return nil
    }
    let isKingAtColumnBottom =
      source.pile == .tableau && card.rank.rankValue == 13 && source.cardIndex == 0
    let hasHiddenCardsBelow =
      source.pile == .tableau && source.cardIndex > 0 && srcPile.map { source.cardIndex - 1 < $0.count && !$0[source.cardIndex - 1].faceUp } ?? false
    var foundations: [MoveTarget] = []
    var nonEmptyTableau: [MoveTarget] = []
    var emptyTableau: [MoveTarget] = []
    for tgt in targets {
      if tgt.pile == .foundation {
        foundations.append(tgt)
      } else if !state.tableau[tgt.index].isEmpty {
        nonEmptyTableau.append(tgt)
      } else {
        emptyTableau.append(tgt)
      }
    }
    if !foundations.isEmpty { return foundations[0] }
    if !nonEmptyTableau.isEmpty { return nonEmptyTableau[0] }
    if !emptyTableau.isEmpty {
      if isKingAtColumnBottom && !hasHiddenCardsBelow { return nil }
      return emptyTableau[0]
    }
    return nil
  }

  // MARK: - Clone

  /// GameState is a value type; assignment already copies. Kept as a named
  /// seam from the RN port in case state ever grows reference semantics.
  private static func cloneState(_ state: GameState) -> GameState {
    state
  }
}
