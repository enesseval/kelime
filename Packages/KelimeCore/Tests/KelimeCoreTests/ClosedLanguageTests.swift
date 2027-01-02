import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// docs/V1_5_PLAN.md §12, the phone test's fixes: one language on shows no other's word anywhere,
/// the reading's texts and search, and the new-language page after 1.4.4. The words are made up.
struct ClosedLanguageTests {
    let english = (0..<16).map { TestSupport.card("apple\($0)", level: .b1, pos: .noun, tr: ["elma \($0)"]) }

    static func words(_ code: String) -> [Card] {
        let stems = ["ab", "ba", "ac", "ca", "ad", "da", "ae", "ea", "af", "fa", "ag", "ga", "ah", "ha", "ai", "ia"]
        return stems.enumerated().map { index, stem in
            Card(id: "\(code)-\(index)", word: "\(code)\(stem)", pos: .noun, level: .a1, tr: ["anlam \(code) \(index)"],
                 exampleEN: "Uno \(code)\(stem) due tre.", exampleTR: "Deneme cümlesi.", lang: code, topic: "Konu")
        }
    }

    func makeDatabase(_ learning: [String]) async throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        _ = try await ContentImporter.importIfNeeded(try TestSupport.cardsJSON(version: 1, english.map { ($0, [.general, .yds]) }), into: db)
        for language in Languages.builtIn {
            try await ContentImporter.importLanguage(language, try TestSupport.germanJSON(freeCount: 10, Self.words(language.code)), into: db)
        }
        try await db.writer.write { db in
            try Preferences(enabledDecks: [.b1, .yds], rotationInterval: .default).save(db)
            try LearningLanguage.set(LearningLanguage(learning), db: db)
        }
        return db
    }

    /// A queue filled before the language was turned off: the word on screen goes too.
    @Test func aQueuedWordOfAClosedLanguageLeavesTheScreen() async throws {
        let db = try await makeDatabase(["en", "de"])
        let clock = AppClock.system
        try await db.writer.write { db in
            var rng = SystemRandomNumberGenerator()
            try LearningLanguage.set(LearningLanguage(["en"]), db: db)
            let before = try WidgetQueue.refill(db: db, clock: clock, using: &rng)
            #expect(!before.isEmpty)
            try LearningLanguage.set(LearningLanguage(["de"]), db: db)
            let after = try WidgetQueue.refill(db: db, clock: clock, using: &rng)
            #expect(!after.isEmpty)
            for entry in after { #expect(try Card.fetchOne(db, key: entry.cardID)?.lang == "de") }
        }
    }

    @Test(arguments: ["en", "de", "es", "fr", "ru", "ar"])
    func oneLanguageOnShowsNoWordOfAnother(_ only: String) async throws {
        let db = try await makeDatabase([only])
        let clock = AppClock.fixed(Date(timeIntervalSince1970: 1_780_000_000), timeZone: TimeZone(identifier: "Europe/Istanbul")!)
        try await db.writer.write { db in
            // Every language has met, missed and starred words.
            let ids = ["b1-apple1", "b1-apple2"] + Languages.builtIn.flatMap { ["\($0.code)-1", "\($0.code)-2"] }
            for id in ids {
                try LearningStore.record(.answered(correct: false), cardID: id, source: .quickReview, clock: clock, db: db)
                try db.execute(sql: "UPDATE card_state SET favorite = 1 WHERE card_id = ?", arguments: [id])
            }
            let language = Dictionary(uniqueKeysWithValues: try Card.fetchAll(db).map { ($0.id, $0.lang) })
            func check(_ ids: [String], _ name: String) {
                #expect(!ids.isEmpty, "\(name)")
                #expect(ids.allSatisfy { language[$0] == only }, "\(name)")
            }
            var rng = SeededGenerator(seed: 11)
            for segment in [WordSegment.struggling, .favorites, .all] {
                check(try WordQueries.list(segment: segment, db: db).map(\.id), "list \(segment)")
            }
            for other in ["apple", "deab", "esab", "frab", "ruab", "arab", "elma", "anlam"] {
                let found = try WordQueries.list(segment: .all, search: other, db: db).map(\.id)
                #expect(found.allSatisfy { language[$0] == only }, "search \(other)")
            }
            check(try Garden.plants(db: db, today: clock.today).map(\.cardID), "garden")
            check(try Mistakes.entries(db: db).map(\.cardID), "mistakes")
            check(try WidgetTimelineBuilder.strugglingCards(db: db, limit: 20).map(\.id), "struggling")
            check(try WidgetQueue.refill(db: db, clock: clock, using: &rng).map(\.cardID), "queue")
            check(try WatchPayload.make(db: db, clock: clock, using: &rng).slots.map(\.card.id), "watch")
            let snapshots = try WidgetTimelineBuilder.build(db: db, clock: clock, using: &rng)
            check(snapshots.compactMap(\.card?.id), "widget")
            check(snapshots.flatMap { $0.struggling.map(\.id) } , "widget struggling")
            check(try WidgetTimelineBuilder.ringSnapshots(db: db, clock: clock).compactMap(\.card?.id), "ring")
            let questions = try QuickReview.makeQuestions(db: db, today: clock.today, using: &rng)
            check(questions.map(\.card.id), "review")
            // The exam plan's review and its old links.
            let exam = try QuickReview.makeQuestions(db: db, deck: .yds, today: clock.today, using: &rng)
            #expect(exam.allSatisfy { $0.card.lang == only })
            check(try GamePool.cards(count: 40, singleWords: false, db: db, today: clock.today, using: &rng).map(\.id), "games")
            #expect(try LearningLanguage.playCode(db: db) == only)
            // An old widget's or notification's link.
            for (id, code) in language { #expect(try WordQueries.isOfLearnedLanguage(id: id, db: db) == (code == only)) }
            let hidden = try HiddenWords.ids(db: db)
            #expect(Set(language.filter { $0.value != only }.keys).isSubset(of: hidden))
        }
    }

    @Test(arguments: ["de", "es", "fr", "ru", "ar"])
    func theGallerySampleIsInTheLearnedLanguage(_ only: String) throws {
        let entry = SampleContent.gallery(LearningLanguage([only]))
        #expect(entry.card?.lang == only)
        #expect(entry.struggling.allSatisfy { $0.lang == only })
        #expect(entry.quizOptions.contains(try #require(entry.card?.word)))
    }

    @Test func theGallerySampleStaysEnglishWhileEnglishIsOn() {
        #expect(SampleContent.gallery(LearningLanguage(["en", "de"])).card?.isEnglish == true)
    }

    // MARK: The row for the languages that are off

    @Test func closedLanguageNames() {
        let extras = Languages.builtIn
        #expect(LanguageDeck.closedNames(LearningLanguage(["de"]), available: extras) == "İngilizce, İspanyolca, Fransızca, Rusça, Arapça")
        #expect(LanguageDeck.closedNames(.en, available: [.german]) == "Almanca")
        #expect(LanguageDeck.closedNames(LearningLanguage(["en"] + extras.map(\.code)), available: extras) == nil)
        #expect(LanguageDeck.wordCount(23) == "23 kelime")
    }

    // MARK: Reading

    @Test func readingTexts() {
        var card = TestSupport.card("privet")
        #expect(card.readingText == nil)
        card.reading = ""
        #expect(card.readingText == nil)
        card.reading = "privet"
        #expect(card.readingText?.long == "Okunuşu: privet")
        #expect(card.readingText?.short == "[privet]")
        #expect(card.readingText?.spoken == "Okunuşu, privet")
    }

    @Test func onlyAScriptWithoutLatinLettersIsSearchedByItsReading() {
        func finds(_ lang: String) -> Bool {
            let card = Card(id: "x", word: "qqq", pos: .noun, level: .a1, tr: ["x"], exampleEN: "x", exampleTR: "y", lang: lang, reading: "tink")
            return WordQueries.matches(card, needle: "tin")
        }
        #expect(finds("ru") && finds("ar"))
        #expect(!finds("en") && !finds("de") && !finds("es") && !finds("fr"))
    }

    @Test func aContentUpdateAddsTheReadingToCardsAlreadyThere() async throws {
        let db = try AppDatabase.inMemory()
        var card = TestSupport.card("apple1")
        _ = try await ContentImporter.importIfNeeded(try TestSupport.cardsJSON(version: 1, [(card, [.general])]), into: db)
        let id = card.id
        try await db.writer.write { db in try CardState(cardID: id, state: .learned).insert(db) }
        card.reading = "epıl"
        _ = try await ContentImporter.importIfNeeded(try TestSupport.cardsJSON(version: 2, [(card, [.general])]), into: db)
        var german = Self.words("de")
        try await ContentImporter.importLanguage(.german, try TestSupport.germanJSON(version: 1, freeCount: 10, german), into: db)
        german[0].reading = "deab"
        try await ContentImporter.importLanguage(.german, try TestSupport.germanJSON(version: 2, freeCount: 10, german), into: db)
        try await db.reader.read { db throws in
            #expect(try Card.fetchOne(db, key: id)?.reading == "epıl")
            #expect(try Card.fetchOne(db, key: "de-0")?.reading == "deab")
            #expect(try CardState.fetchOne(db, key: id)?.state == .learned)
        }
    }

    // MARK: Updating from 1.4.4

    @Test func newLanguagesPageShowsOnceAfter144() async throws {
        // 1.4.4's database: migrated up to v9, onboarding finished, its own Yenilikler seen.
        let queue = try DatabaseQueue(configuration: AppDatabase.sharedConfiguration())
        try Migrations.migrator.migrate(queue, upTo: "v9")
        try await queue.write { db in
            try db.execute(sql: "INSERT INTO settings (key, value) VALUES ('onboarding_done', '1'), ('whats_new_seen', '1.4.0'), ('progress_epoch', '1')")
        }
        let db = try AppDatabase(queue)
        for language in Languages.builtIn {
            try await ContentImporter.importLanguage(language, try TestSupport.germanJSON(freeCount: 100, Self.words(language.code)), into: db)
        }
        let today = LocalDate(year: 2027, month: 1, day: 8)
        func due() throws -> Bool {
            try db.reader.read { db in
                try WhatsNew.isDue(db: db, today: today, trialSummaryPending: false, otherScreenUp: false, openedByLink: false)
            }
        }
        try await db.writer.write { db in _ = try ProgressReset.resetIfNeeded(db: db) }
        #expect(try due())
        let summaries = try await db.reader.read { db in try LanguageDeck.summaries(db: db) }
        #expect(WhatsNew.announcement(summaries)?.title == "Yeni diller geldi")
        try await db.writer.write { db in try WhatsNew.markSeen(db: db) }
        #expect(try !due())
    }
}
