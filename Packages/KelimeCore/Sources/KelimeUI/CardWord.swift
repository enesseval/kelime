import KelimeCore
import SwiftUI

extension Card {
    /// The word as it is shown: a German noun with its article, in `article`'s colour when one
    /// is given (where everything is one colour, pass nil).
    public func wordText(article color: Color? = nil) -> Text {
        guard let article else { return Text(directed(word)) }
        let lead = Text(article + Card.space(after: article))
        return (color.map { lead.foregroundStyle($0) } ?? lead) + Text(directed(word))
    }
}

/// The word's reading, small under it; nothing for a word without one.
public struct ReadingLine: View {
    let card: Card
    let font: Font
    let color: Color

    public init(_ card: Card, font: Font = KelimeFont.ui(13, relativeTo: .footnote), color: Color = Palette.ink2) {
        self.card = card
        self.font = font
        self.color = color
    }

    public var body: some View {
        if let reading = card.reading, !reading.isEmpty {
            Text(reading).font(font).foregroundStyle(color).lineLimit(1).minimumScaleFactor(0.7)
        }
    }
}

extension WidgetThemeID {
    /// The article's colour on a home-screen widget; the Mono theme stays one colour.
    public var articleColor: Color? { self == .mono ? nil : Palette.accent }
}
