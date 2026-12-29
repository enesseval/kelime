import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// docs/V1_5_PLAN.md §8. The words here are made up, except where the real file is read and
/// nothing is printed.
struct LearningLanguageTests {
    let english = (0..<8).map { TestSupport.card("apple\($0)", level: .b1, pos: .noun, tr: ["elma \($0)"]) }

    func word(_ text: String, _ number: Int) -> Card {
        Card(id: "de-a1-\(text)", word: text, pos: .verb, level: .a1, tr: ["anlam \(number)"],
             exampleEN: "Wir \(text) heute gern.", exampleTR: "Cümle.", lang: "de", topic: number < 3 ? "Bir" : "İki")
    }

    func makeDatabase(_ german: [String] = ["abc", "bcd", "cde", "def", "efg", "fgh"]) async throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        _ = try await ContentImporter.importIfNeeded(try TestSupport.cardsJSON(version: 1, english.map { ($0, [.general, .yds]) }), into: db)
        try await ContentImporter.importLanguage(.german, try TestSupport.germanJSON(german.enumerated().map { word($0.element, $0.offset) }), into: db)
        try await db.writer.write { db in try Preferences(level: .b1, enabledDecks: [.b1]).save(db) }
        return db
    }

    func drawn(_ db: Database) throws -> [String] {
        try CardQueries.candidates(in: Preferences.load(db).entitledDecks, db: db).map(\.cardID)
    }

    /// The large widget's "7/7" belongs to the language it was solved in.
    @Test func theWidgetsPuzzleSummaryIsKeptPerLanguage() async throws {
        let db = try await makeDatabase()
        let day = LocalDate(year: 2027, month: 1, day: 1)
        try await db.writer.write { db in
            try DailyPuzzleSummary(day: day, solved: 7, total: 7).save(language: "de", db: db)
            #expect(try DailyPuzzleSummary.load(db: db) == nil)
            try LearningLanguage.set(.de, db: db)
            #expect(try DailyPuzzleSummary.load(db: db)?.solved == 7)
            try DailyPuzzleSummary(day: day, solved: 1, total: 8).save(db: db)
            #expect(try DailyPuzzleSummary.load(db: db)?.solved == 7)
            try LearningLanguage.set(.en, db: db)
            #expect(try DailyPuzzleSummary.load(db: db)?.solved == 1)
        }
    }

    @Test func goingThereAndBackChangesNothing() async throws {
        let db = try await makeDatabase()
        try await db.writer.write { db throws in
            try CardState(cardID: "b1-apple0", state: .struggling).insert(db)
            let before = Set(try drawn(db))
            try LearningLanguage.set(.de, db: db)
            #expect(try drawn(db).allSatisfy { $0.hasPrefix("de-") })
            #expect(try Mistakes.count(db: db) == 0)
            try LearningLanguage.set(.both, db: db)
            #expect(try drawn(db).count == before.count + 6)
            #expect(try LearningLanguage.playCode(db: db) == "en")
            try LearningLanguage.setPlayCode("de", db: db)
            #expect(try LearningLanguage.playCode(db: db) == "de")
            try LearningLanguage.set(.en, db: db)
            #expect(Set(try drawn(db)) == before)
            #expect(try Preferences.load(db).enabledDecks == [.b1])
            #expect(try Mistakes.count(db: db) == 1)
        }
    }

    /// A closed language is in no list, search or count; its star and progress wait for it.
    @Test func closedGermanIsNowhereUntilItOpensAgain() async throws {
        let db = try await makeDatabase()
        try await db.writer.write { db throws in
            try LearningLanguage.set(.en, db: db)
            try CardState(cardID: "de-a1-abc", state: .struggling, favorite: true).insert(db)
            for segment in [WordSegment.all, .favorites, .struggling, .learned] {
                #expect(try WordQueries.list(segment: segment, db: db).allSatisfy { !$0.card.isGerman })
                #expect(try WordQueries.list(segment: segment, search: "abc", db: db).allSatisfy { !$0.card.isGerman })
            }
            #expect(try Mistakes.count(db: db) == 0)
            #expect(try Garden.plants(db: db, today: AppClock.system.today).isEmpty)
            #expect(try StatsQueries.week(db: db, clock: .system).strugglingNow == 0)
            try LearningLanguage.set(.both, db: db)
            #expect(try WordQueries.list(segment: .favorites, db: db).map(\.id) == ["de-a1-abc"])
            #expect(try WordQueries.list(segment: .all, search: "abc", db: db).map(\.id).contains("de-a1-abc"))
            #expect(try Mistakes.count(db: db) == 1)
        }
    }

    @Test func fixedTextsSayGermanToAGermanLearner() {
        #expect(LearningLanguage.de.wording(NewYearCampaign.startTitle) == "Yeni yıla Almancayla girelim mi?")
        for text in [ShareLinkBuilder.pitch, InviteRules.shareText(code: "ABC234"), "Bu hafta 3 yeni İngilizce kelime öğrendim."] {
            #expect(!LearningLanguage.de.wording(text).contains("İngilizce"))
            #expect(LearningLanguage.both.wording(text) == text)
        }
    }

    @Test func examsAreNotThereWhileOnlyGerman() async throws {
        let db = try await makeDatabase()
        let clock = AppClock.system
        try await db.writer.write { db throws in
            try ExamCountdown.set(.yds, date: clock.today.adding(days: 30), db: db)
            try LearningLanguage.set(.de, db: db)
            #expect(try ExamCountdown.load(db: db) == nil)
            #expect(try ExamGoal.current(db: db, clock: clock) == nil)
            try LearningLanguage.set(.both, db: db)
            #expect(try ExamCountdown.load(db: db)?.exam == .yds)
        }
    }

    @Test func topicRoundAsksOnlyThatTopic() async throws {
        let db = try await makeDatabase()
        try await db.writer.write { db throws in
            try LearningLanguage.set(.de, db: db)
            var rng = SeededGenerator(seed: 1)
            let questions = try QuickReview.makeQuestions(topic: "Bir", language: .german, db: db, using: &rng)
            #expect(Set(questions.map(\.id)) == ["de-a1-abc", "de-a1-bcd", "de-a1-cde"])
        }
    }

    @Test func germanLettersStayInTheGrid() async throws {
        let db = try await makeDatabase(["müde", "süß", "öffnen", "ärgern", "heißen", "grün", "fünf"])
        try await db.writer.write { db throws in
            try LearningLanguage.set(.de, db: db)
            var rng = SeededGenerator(seed: 3)
            let round = try #require(try WordSearchRound.load(db: db, size: 8, today: AppClock.system.today, using: &rng))
            let placements = round.game.placements
            #expect(placements.allSatisfy { $0.letters.count == $0.card.word.count })
            #expect(placements.contains { $0.letters.contains { "ÄÖÜß".contains($0) } })
            // Letter-typed games still take A-Z only.
            #expect(try GamePool.cards(count: 9, singleWords: true, db: db, today: AppClock.system.today, using: &rng).isEmpty)
        }
    }

    @Test func germanNounsKeepTheirCapitalInSentences() {
        var card = word("abc", 0)
        card.exampleEN = "Milch ist sehr gut."
        #expect(SentenceTokens.tokens(card)?.first == "Milch")
        card.exampleEN = "Ich trinke gern Milch."
        #expect(SentenceTokens.tokens(card)?.first == "ich")
    }

    @Test func tooFewWordsMakeNoPuzzle() async throws {
        let db = try await makeDatabase()
        try await db.writer.write { db throws in
            try LearningLanguage.set(.de, db: db)
            #expect(try LanguagePuzzle.daily(.german, day: AppClock.system.today, db: db) == nil)
            #expect(try PersonalPuzzle.make(db: db, clock: .system, seed: 1) == nil)
        }
    }

    @Test func thirtyDaysOfPuzzlesFromTheFreeWords() async throws {
        let url = TestSupport.repoRoot.appendingPathComponent("Content/almanca.json")
        guard let data = try? Data(contentsOf: url) else { return }
        let db = try AppDatabase.inMemory()
        try await ContentImporter.importLanguage(.german, data, into: db)
        try await db.writer.write { db throws in
            try LearningLanguage.set(.de, db: db)
            let free = try LanguageDeck.freeCount(.german, db: db)
            let first = LocalDate(year: 2027, month: 1, day: 1)
            for offset in 0..<30 {
                let day = first.adding(days: offset)
                let puzzle = try #require(try LanguagePuzzle.daily(.german, day: day, db: db), "day \(offset)")
                let cards = try Card.fetchAll(db, keys: puzzle.entries.map(\.cardID))
                let open = cards.allSatisfy { LanguagePuzzle.usable($0) && ($0.position ?? free) < free }
                #expect(open)
                // Kept, as when it is opened, so the following days avoid these words.
                try PuzzleProgress(puzzleKey: LanguagePuzzle.key(.german, day: day) + "-grid",
                                   cells: String(decoding: try JSONEncoder().encode(puzzle), as: UTF8.self)).insert(db)
            }
        }
    }
}
