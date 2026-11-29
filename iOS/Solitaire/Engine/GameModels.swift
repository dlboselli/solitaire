import Foundation

enum Suit: String, CaseIterable, Codable, Hashable {
  case hearts, diamonds, clubs, spades

  var isRed: Bool {
    self == .hearts || self == .diamonds
  }

  var colorKind: ColorKind {
    isRed ? .red : .black
  }

  enum ColorKind {
    case red, black
  }
}

enum Rank: String, CaseIterable, Codable, Hashable {
  case A, r2 = "2", r3 = "3", r4 = "4", r5 = "5", r6 = "6", r7 = "7", r8 = "8", r9 = "9", r10 = "10", J, Q, K

  static let ordered: [Rank] = [.A, .r2, .r3, .r4, .r5, .r6, .r7, .r8, .r9, .r10, .J, .Q, .K]

  var sortIndex: Int {
    Rank.ordered.firstIndex(of: self) ?? 0
  }

  var rankValue: Int {
    sortIndex + 1
  }
}

struct Card: Identifiable, Hashable, Codable {
  var suit: Suit
  var rank: Rank
  var faceUp: Bool
  var id: String

  init(suit: Suit, rank: Rank, faceUp: Bool) {
    self.suit = suit
    self.rank = rank
    self.faceUp = faceUp
    self.id = "\(suit.rawValue)-\(rank.rawValue)"
  }

  var accessibilityName: String {
    guard faceUp else { return "Face down card" }
    let rankName: String
    switch rank {
    case .A: rankName = "Ace"
    case .J: rankName = "Jack"
    case .Q: rankName = "Queen"
    case .K: rankName = "King"
    default: rankName = rank.rawValue
    }
    return "\(rankName) of \(suit.rawValue)"
  }
}

enum GameStatus: String, Codable {
  case playing
  case won
}

struct GameState: Hashable, Codable {
  var tableau: [[Card]]
  var foundations: [[Card]]
  var stock: [Card]
  var waste: [Card]
  var drawMode: Int
  var moveCount: Int
  var score: Int
  var startTime: TimeInterval
  var accumulatedMs: TimeInterval
  var status: GameStatus
}

enum PileKind: String, Codable, Hashable {
  case tableau, foundation, stock, waste
}

struct MoveSource: Hashable, Codable {
  var pile: PileKind
  var index: Int
  var cardIndex: Int
}

struct MoveTarget: Hashable, Codable {
  var pile: PileKind
  var index: Int
}

struct Move: Hashable, Codable {
  var source: MoveSource
  var target: MoveTarget
  var cardCount: Int
  var flippedCard: Bool
  var scoreChange: Int
  var previousWasteLength: Int?
}
