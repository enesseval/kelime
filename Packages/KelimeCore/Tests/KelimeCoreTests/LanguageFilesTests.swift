import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// The real language files, on the machines that have them (they are not in git). A missing file
/// skips its checks. Only counts and ids are ever printed, never a word.
@Suite struct LanguageFilesTests {
    static func url(_ language: Language) -> URL {
        TestSupport.repoRoot.appendingPathComponent("Content/\(language.file ?? "").json")
    }

    static var present: [Language] { Languages.builtIn.filter { FileManager.default.fileExists(atPath: url($0).path) } }

    static func file(_ language: Language) throws -> LanguageFile {
        try JSONDecoder().decode(LanguageFile.self, from: Data(contentsOf: url(language)))
    }

    static let counts = ["de": 575, "es": 552, "fr": 555, "ru": 550, "ar": 505]

    @Test func registryOrder() {
        #expect(Languages.builtIn.map(\.code) == ["de", "es", "fr", "ru", "ar"])
        #expect(Set(Languages.builtIn.map(\.deck)).count == 5 && Set(Languages.builtIn.map(\.settingsKey)).count == 5)
    }

    @Test(arguments: present) func fileIsComplete(language: Language) throws {
        let file = try Self.file(language)
        #expect(file.freeCount == 100)
        #expect(file.cards.count == Self.counts[language.code])
        #expect(Set(file.cards.compactMap(\.topic)).count == 23 && file.cards.allSatisfy { $0.topic != nil })
        #expect(file.cards.allSatisfy { $0.id.hasPrefix(language.code + "-") })
        #expect(file.cards.allSatisfy { card in card.article.map(language.articles.contains) ?? true })
    }

    @Test func idsDoNotCollide() throws {
        let ids = try Self.present.flatMap { try Self.file($0).cards.map(\.id) }
        #expect(Set(ids).count == ids.count)
    }

    /// The free words alone must fill every game.
    @Test(arguments: present) func gamesHaveWords(language: Language) async throws {
        let cards = Array(try Self.file(language).cards.prefix(100)).map { card in
            var card = card
            card.lang = language.code
            return card
        }
        let db = try AppDatabase.inMemory()
        try await db.writer.write { db in
            for card in cards { try card.insert(db) }
        }
        var rng = SeededGenerator(seed: 7)
        #expect(cards.filter(SentenceTokens.usable).count >= SentenceGame.pool, "Cümle Kur")
        let gaps = try await db.reader.read { db in
            var rng = SeededGenerator(seed: 7)
            return try GapFill.questions(db: db, cards: cards, using: &rng).count
        }
        #expect(gaps >= 15, "Boşluğu Doldur: \(gaps)")
        #expect(SentenceGame(cards: cards, using: &rng).items.count == SentenceGame.round)
        #expect(cards.filter { !$0.meaning.isEmpty }.count >= 20, "Eşleştir")
        let grid = cards.filter(\.isGridWord).count
        if language.hasPuzzle { #expect(grid >= 30, "Kelime Avı: \(grid)") }
    }

    /// Cards never show a lone mark, and a sentence reads back as written apart from its first capital.
    @Test(arguments: present) func sentencesSplitAndReadBack(language: Language) throws {
        for card in try Self.file(language).cards {
            var card = card
            card.lang = language.code
            guard let tokens = SentenceTokens.tokens(card) else { continue }
            #expect(tokens.allSatisfy { $0.contains { $0.isLetter || $0.isNumber } }, "\(card.id)")
            let written = card.exampleEN.split(whereSeparator: \.isWhitespace).joined(separator: " ")
            #expect(SentenceTokens.sentence(tokens) == written, "\(card.id)")
        }
    }

    /// A capital inside a sentence is a name: the registry must list it, so it keeps it at a start too.
    @Test(arguments: present.filter { !$0.keepsCapitals }) func namesAreListed(language: Language) throws {
        var missing: [String] = []
        for card in try Self.file(language).cards {
            let parts = card.exampleEN.split(whereSeparator: \.isWhitespace).map(String.init)
            for (index, part) in parts.enumerated() where index > 0 {
                let bare = part.trimmingCharacters(in: CharacterSet.letters.inverted)
                if bare.first?.isUppercase == true, let last = parts[index - 1].last, !".!?—:".contains(last),
                   !language.names.contains(bare) {
                    missing.append(card.id)
                }
            }
        }
        #expect(missing.isEmpty, "\(missing)")
    }

    @Test func splittingHandlesMarksApostrophesAndNames() {
        func tokens(_ lang: String, _ sentence: String) -> [String]? {
            SentenceTokens.tokens(Card(id: "t", word: "x", pos: .noun, level: .a1, tr: ["x"], exampleEN: sentence, exampleTR: "Cümle.", lang: lang))
        }
        #expect(tokens("es", "¿Quieres un té frío?") == ["¿quieres", "un", "té", "frío?"])
        #expect(SentenceTokens.shown("¿quieres", position: 0) == "¿Quieres")
        #expect(tokens("es", "¡Qué día tan raro!") == ["¡qué", "día", "tan", "raro!"])
        #expect(tokens("fr", "Paul aime son vélo rouge.")?.first == "Paul")
        #expect(tokens("fr", "L'oiseau chante très tôt !") == ["l'oiseau", "chante", "très", "tôt !"])
        #expect(tokens("ru", "Мой сосед — старый повар.") == ["мой", "сосед —", "старый", "повар."])
        #expect(tokens("ru", "Анна пьёт горячий чай.")?.first == "Анна")
        #expect(tokens("ar", "هَلْ تُرِيدُ شَايًا، أَمْ لَا؟") == ["هَلْ", "تُرِيدُ", "شَايًا،", "أَمْ", "لَا؟"])
    }

    @Test func apostropheEndsAForeignWordAndHarakatDoNot() {
        func blanked(_ word: String, _ sentence: String, lang: String) -> String? {
            GapFill.blanked(Card(id: "t", word: word, pos: .noun, level: .a1, tr: ["x"], exampleEN: sentence, exampleTR: "Cümle.", lang: lang))
        }
        #expect(blanked("eau", "Bois de l'eau.", lang: "fr") == "Bois de l'_____.")
        #expect(blanked("can", "I can't go.", lang: "en") == nil)
        #expect(blanked("مَا", "دَائِمَا", lang: "ar") == nil)
    }

    @Test func pluralTakesTheArticleOfItsSingular() {
        var card = Card(id: "t", word: "x", pos: .noun, level: .a1, tr: ["x"], exampleEN: "", exampleTR: "", lang: "es", article: "la")
        card.plural = "xs"
        #expect(card.displayPlural == "las xs")
        card.article = "el"
        #expect(card.displayPlural == "los xs")
    }
}
