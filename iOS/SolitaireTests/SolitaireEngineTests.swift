import XCTest
@testable import Solitaire

final class SolitaireEngineTests: XCTestCase {
  func testNoMovesLayoutHasNoMoves() {
    let g = GameEngine.newNoMovesGame()
    XCTAssertFalse(GameEngine.hasAvailableMoves(g))
  }

  func testAlmostWonPlayFourKingsToFoundations() {
    var g = GameEngine.newAlmostWonGame()
    XCTAssertFalse(GameEngine.isWon(g))
    for suitIdx in 0..<4 {
      let src = MoveSource(pile: .tableau, index: suitIdx, cardIndex: 0)
      let tgt = MoveTarget(pile: .foundation, index: suitIdx)
      guard let r = GameEngine.applyMove(g, source: src, target: tgt) else {
        return XCTFail("expected legal move for suit index \(suitIdx)")
      }
      g = r.state
    }
    XCTAssertTrue(GameEngine.isWon(g))
    XCTAssertEqual(g.status, .won)
  }

  func testDrawFromStockThenUndoRestoresPiles() {
    let before = GameEngine.newGameUnshuffledForTesting(drawMode: 3)
    guard let drawn = GameEngine.drawFromStock(before) else {
      return XCTFail("expected draw")
    }
    let undone = GameEngine.undoMove(drawn.state, move: drawn.move)
    XCTAssertEqual(undone.stock.count, before.stock.count)
    XCTAssertEqual(undone.waste.count, before.waste.count)
    XCTAssertEqual(undone.moveCount, before.moveCount)
    XCTAssertEqual(undone.score, before.score)
  }

  func testRecycleWasteThenUndo() {
    var g = GameEngine.newGameUnshuffledForTesting(drawMode: 1)
    while !g.stock.isEmpty {
      guard let d = GameEngine.drawFromStock(g) else { return XCTFail("draw") }
      g = d.state
    }
    XCTAssertTrue(g.stock.isEmpty)
    XCTAssertFalse(g.waste.isEmpty)
    guard let recycle = GameEngine.drawFromStock(g) else {
      return XCTFail("recycle")
    }
    XCTAssertFalse(recycle.state.stock.isEmpty)
    XCTAssertTrue(recycle.state.waste.isEmpty)
    let back = GameEngine.undoMove(recycle.state, move: recycle.move)
    XCTAssertTrue(back.stock.isEmpty)
    XCTAssertFalse(back.waste.isEmpty)
  }

  // MARK: - Smart move

  func testSmartMoveTargetPrefersFoundation() {
    let g = GameEngine.newAlmostWonGame()
    let src = MoveSource(pile: .tableau, index: 0, cardIndex: 0)
    let target = GameEngine.getSmartMoveTarget(g, source: src)
    XCTAssertNotNil(target)
    XCTAssertEqual(target?.pile, .foundation)
  }

  // MARK: - Auto-complete

  func testCanAutoCompleteOnlyWhenAllFaceUp() {
    let normal = GameEngine.newGameUnshuffledForTesting()
    XCTAssertFalse(GameEngine.canAutoComplete(normal), "stock is non-empty")

    let almost = GameEngine.newAlmostWonGame()
    XCTAssertTrue(GameEngine.canAutoComplete(almost), "stock/waste empty + all face-up")
  }

  func testAutoCompleteStepMovesCardToFoundation() {
    let g = GameEngine.newAlmostWonGame()
    let move = GameEngine.getAutoCompleteMove(g)
    XCTAssertNotNil(move)
    guard let m = move else { return }
    let result = GameEngine.applyMove(g, source: m.source, target: m.target)
    XCTAssertNotNil(result)
    let totalFoundation = result!.state.foundations.reduce(0) { $0 + $1.count }
    XCTAssertGreaterThan(totalFoundation, g.foundations.reduce(0) { $0 + $1.count })
  }

  // MARK: - No moves

  func testHasAvailableMovesOnFreshGame() {
    let g = GameEngine.newGameUnshuffledForTesting()
    XCTAssertTrue(GameEngine.hasAvailableMoves(g))
  }

  /// Regression: a playable card buried in the waste still counts as an
  /// available move, because the waste can be recycled through the stock.
  func testBuriedPlayableWasteCardCountsAsAvailableMove() {
    var g = GameEngine.newNoMovesGame()
    XCTAssertFalse(GameEngine.hasAvailableMoves(g))

    // Ace of hearts buried under an unplayable card; empty foundations accept it.
    g.waste = [
      Card(suit: .hearts, rank: .A, faceUp: true),
      Card(suit: .clubs, rank: .r9, faceUp: true),
    ]
    XCTAssertTrue(GameEngine.hasAvailableMoves(g), "recycling reaches the buried ace")
  }

  /// Regression: undoing a recycle whose -100 was clamped at zero must restore
  /// the original score, not mint points.
  func testUndoClampedRecycleDoesNotInflateScore() {
    var g = GameEngine.newNoMovesGame()
    g.waste = [Card(suit: .clubs, rank: .r9, faceUp: true)]
    g.score = 5

    guard let recycle = GameEngine.drawFromStock(g) else {
      return XCTFail("expected recycle")
    }
    XCTAssertEqual(recycle.state.score, 0, "score clamps at zero")

    let undone = GameEngine.undoMove(recycle.state, move: recycle.move)
    XCTAssertEqual(undone.score, 5, "undo restores the pre-recycle score exactly")
  }
}
