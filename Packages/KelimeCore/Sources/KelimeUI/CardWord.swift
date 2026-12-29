import KelimeCore
import SwiftUI

extension Card {
    /// The word as it is shown: a German noun with its article, in `article`'s colour when one
    /// is given (where everything is one colour, pass nil).
    public func wordText(article color: Color? = nil) -> Text {
        guard let article else { return Text(word) }
        let lead = Text(article + " ")
        return (color.map { lead.foregroundStyle($0) } ?? lead) + Text(word)
    }
}

extension WidgetThemeID {
    /// The article's colour on a home-screen widget; the Mono theme stays one colour.
    public var articleColor: Color? { self == .mono ? nil : Palette.accent }
}
