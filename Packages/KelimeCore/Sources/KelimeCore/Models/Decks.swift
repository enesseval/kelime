import Foundation

/// A user-facing deck: a level deck (general words of one CEFR level), an exam deck, or the
/// words of a language beyond English (from `Languages`, not one of the fixed decks).
public struct DeckID: RawRepresentable, Codable, Sendable, Hashable, CaseIterable {
    public let rawValue: String

    private init(_ rawValue: String) { self.rawValue = rawValue }

    public static let a1 = DeckID("A1"), a2 = DeckID("A2"), b1 = DeckID("B1"), b2 = DeckID("B2")
    public static let c1 = DeckID("C1"), c2 = DeckID("C2")
    public static let yds = DeckID("YDS"), yokdil = DeckID("YÖKDİL"), ielts = DeckID("IELTS")

    /// The English decks.
    public static let allCases: [DeckID] = [.a1, .a2, .b1, .b2, .c1, .c2, .yds, .yokdil, .ielts]

    public static func language(_ language: Language) -> DeckID { DeckID(language.deck) }

    public init?(rawValue: String) {
        guard Self.allCases.contains(DeckID(rawValue)) || Languages.extras.contains(where: { $0.deck == rawValue }) else { return nil }
        self.rawValue = rawValue
    }

    public init(from decoder: Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        guard let deck = DeckID(rawValue: raw) else {
            throw DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "Unknown deck \(raw)"))
        }
        self = deck
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(rawValue)
    }

    /// The language of a language deck; nil for the English decks.
    public var language: Language? { Languages.extras.first { $0.deck == rawValue } }

    /// The name shown for the deck.
    public var title: String { language?.name ?? rawValue }

    /// The English decks to draw from: the enabled English ones, or the basic decks when
    /// nothing English is on.
    public static func english(_ enabled: [DeckID]) -> [DeckID] {
        entitled(enabled: enabled.filter { $0.language == nil })
    }

    /// For level decks, the level they hold.
    public var level: CEFRLevel? {
        switch self {
        case .a1: .a1
        case .a2: .a2
        case .b1: .b1
        case .b2: .b2
        case .c1: .c1
        case .c2: .c2
        default: nil
        }
    }

    /// For exam decks, the tag their cards carry.
    public var tag: DeckTag? {
        switch self {
        case .yds: .yds
        case .yokdil: .yokdil
        case .ielts: .ielts
        default: nil
        }
    }

    /// The default word decks for a learner past the beginner course: A2 and B1. A1 is a
    /// course of its own and is only on for learners who pick it.
    public static let basicDecks: [DeckID] = [.a2, .b1]

    /// The decks the widget and reviews draw from. Falls back to the basic decks so the widget
    /// always has something to show.
    public static func entitled(enabled: [DeckID]) -> [DeckID] {
        enabled.isEmpty ? basicDecks : enabled
    }
}
