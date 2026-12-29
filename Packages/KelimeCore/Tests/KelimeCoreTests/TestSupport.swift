import Foundation
@testable import KelimeCore

enum TestSupport {
    /// Repository root, found from this file's location.
    static let repoRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // KelimeCoreTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // KelimeCore
        .deletingLastPathComponent() // Packages
        .deletingLastPathComponent()

    static var bundledCardsURL: URL { repoRoot.appendingPathComponent("Content/cards.json") }

    static func temporaryDirectory() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("kelime-tests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    static func card(_ word: String, level: CEFRLevel = .b1, pos: PartOfSpeech = .adjective, tr: [String] = ["anlam"]) -> Card {
        Card(
            id: "\(level.rawValue.lowercased())-\(word)",
            word: word,
            pos: pos,
            level: level,
            tr: tr,
            exampleEN: "This is \(word).",
            exampleTR: "Bu bir örnek."
        )
    }

    /// A made-up German noun or verb; never a word of the real list.
    static func germanCard(_ number: Int, article: String? = "der", pos: PartOfSpeech = .noun) -> Card {
        Card(
            id: "de-a1-test\(number)", word: "Testwort\(number)", pos: pos, level: .a1, tr: ["deneme \(number)"],
            exampleEN: "Das ist Testwort\(number).", exampleTR: "Bu bir deneme.", lang: "de", article: article,
            plural: article == nil ? nil : "Testworte\(number)", topic: "Deneme"
        )
    }

    static func germanJSON(version: Int = 1, freeCount: Int = 100, _ cards: [Card]) throws -> Data {
        try JSONEncoder().encode(LanguageFile(contentVersion: version, freeCount: freeCount, cards: cards))
    }

    static func cardsJSON(version: Int, _ cards: [(Card, [DeckTag])]) throws -> Data {
        try JSONEncoder().encode(CardsFile(contentVersion: version, cards: cards.map { ContentCard(card: $0.0, decks: $0.1) }))
    }
}

/// German, the one language in the registry, the way the tests speak of it.
extension LearningLanguage {
    static let de = LearningLanguage(["de"])
    static let both = LearningLanguage(["en", "de"])
    var hasGerman: Bool { has("de") }
    static let allCases: [LearningLanguage] = [.en, .de, .both]
}

extension Card {
    var isGerman: Bool { lang == "de" }
}
