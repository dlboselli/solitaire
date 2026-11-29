import Foundation

enum Deck {
  static func createDeck() -> [Card] {
    var cards: [Card] = []
    for suit in Suit.allCases {
      for rank in Rank.ordered {
        cards.append(Card(suit: suit, rank: rank, faceUp: false))
      }
    }
    return cards
  }

  /// Fisher–Yates shuffle (mutates array in place).
  static func shuffle<T>(_ arr: inout [T]) {
    guard arr.count > 1 else { return }
    for i in stride(from: arr.count - 1, through: 1, by: -1) {
      let j = Int.random(in: 0...i)
      arr.swapAt(i, j)
    }
  }
}
