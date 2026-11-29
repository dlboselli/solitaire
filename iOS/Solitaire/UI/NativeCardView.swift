import SwiftUI

private let suitSymbols: [Suit: String] = [
  .hearts: "♥", .diamonds: "♦", .clubs: "♣", .spades: "♠",
]

private let faceCardImageNames: [String: String] = {
  var map: [String: String] = [:]
  for suit in Suit.allCases {
    for rank: Rank in [.J, .Q, .K] {
      let key = "\(suit.rawValue)-\(rank.rawValue)"
      let label: String
      switch rank {
      case .J:  label = "jack"
      case .Q:  label = "queen"
      case .K:  label = "king"
      default:  continue
      }
      map[key] = "\(label)_of_\(suit.rawValue)"
    }
  }
  return map
}()

let cardAspect: CGFloat = 1.4

struct NativeCardView: View {
  let card: Card
  let width: CGFloat
  var highlighted: Bool = false
  var faceStyle: CardFacePreview?
  var backStyle: CardBackPreview?

  private var height: CGFloat { width * cardAspect }
  private var isRed: Bool { card.suit.isRed }
  private var suitColor: Color {
    if isRed { return Color(red: 0.863, green: 0.149, blue: 0.149) }
    return faceStyle?.rankColor ?? Color(red: 0.118, green: 0.161, blue: 0.231)
  }
  private var cardBg: Color { faceStyle?.backgroundColor ?? .white }
  private var symbol: String { suitSymbols[card.suit] ?? "?" }
  private var isFaceCard: Bool { card.rank == .J || card.rank == .Q || card.rank == .K }
  private var borderRadius: CGFloat { 6 }

  var body: some View {
    Group {
      if card.faceUp {
        faceUpView
      } else {
        faceDownView
      }
    }
    .accessibilityLabel(card.accessibilityName)
  }

  private var faceUpView: some View {
    ZStack {
      RoundedRectangle(cornerRadius: borderRadius)
        .fill(cardBg)
      RoundedRectangle(cornerRadius: borderRadius)
        .strokeBorder(highlighted ? Color.yellow : Color(red: 0.796, green: 0.835, blue: 0.882), lineWidth: highlighted ? 2 : 1)

      if isFaceCard, let imageName = faceCardImageNames[card.id] {
        Image(imageName)
          .resizable()
          .aspectRatio(contentMode: .fill)
          .frame(width: width, height: height)
          .clipShape(RoundedRectangle(cornerRadius: borderRadius))
      } else {
        Text(symbol)
          .font(.system(size: width * 0.28 * 3.2))
          .foregroundStyle(suitColor)
          .offset(y: height * 0.12)
      }

      Text(card.rank.rawValue)
        .font(.system(size: width * 0.26 * 1.4, weight: .bold))
        .foregroundStyle(suitColor)
        .lineLimit(1)
        .fixedSize()
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding(.leading, 4)
        .padding(.top, 2)

      Text(symbol)
        .font(.system(size: width * 0.26 * 1.4))
        .foregroundStyle(suitColor)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
        .padding(.trailing, 4)
        .padding(.top, 2)
    }
    .frame(width: width, height: height)
    .shadow(color: .black.opacity(0.12), radius: 1, x: 0, y: 1)
  }

  private var faceDownView: some View {
    let back = backStyle ?? CardBackPreview(
      backgroundColor: Color(red: 0.102, green: 0.420, blue: 0.251),
      borderColor: Color(red: 0.525, green: 0.937, blue: 0.671)
    )
    return RoundedRectangle(cornerRadius: borderRadius)
      .fill(back.backgroundColor)
      .overlay(
        RoundedRectangle(cornerRadius: borderRadius)
          .strokeBorder(back.borderColor, lineWidth: 2)
      )
      .frame(width: width, height: height)
      .shadow(color: .black.opacity(0.12), radius: 1, x: 0, y: 1)
  }
}

struct EmptyPileView: View {
  let width: CGFloat
  var label: String? = nil

  private var height: CGFloat { width * cardAspect }

  var body: some View {
    RoundedRectangle(cornerRadius: 6)
      .strokeBorder(.white.opacity(0.2), lineWidth: 1)
      .frame(width: width, height: height)
      .overlay {
        if let label {
          Text(label)
            .font(.system(size: width * 0.4, weight: .semibold))
            .foregroundStyle(.white.opacity(0.5))
        }
      }
  }
}
