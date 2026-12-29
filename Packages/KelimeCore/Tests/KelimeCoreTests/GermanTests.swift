import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// The German deck (docs/V1_5_PLAN.md). All German words here are made up.
struct GermanTests {
    let english = (0..<20).map { TestSupport.card("apple\($0)", level: .b1, pos: .noun, tr: ["elma \($0)"]) }
    let german = (0..<30).map { TestSupport.germanCard($0) } + (100..<110).map { TestSupport.germanCard($0, article: nil, pos: .verb) }
    let free = 12

    func makeDatabase(_ language: LearningLanguage = .both, decks: [DeckID] = [.b1], rotation: RotationInterval = .default, german: [Card]? = nil) async throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        _ = try await ContentImporter.importIfNeeded(try TestSupport.cardsJSON(version: 1, english.map { ($0, [.general, .yds]) }), into: db)
        try await ContentImporter.importLanguage(.german, try TestSupport.germanJSON(freeCount: free, german ?? self.german), into: db)
        try await db.writer.write { db in
            try Preferences(enabledDecks: decks, rotationInterval: rotation).save(db)
            try LearningLanguage.set(language, db: db)
        }
        return db
    }

    func pro(_ on: Bool, _ db: Database) throws { _ = try ProEntitlement.cache(on, db: db) }

    func sourceIDs(_ db: Database) throws -> Set<String> {
        Set(try CardQueries.candidates(in: Preferences.load(db).entitledDecks, db: db).map(\.cardID))
    }

    func isGerman(_ id: String) -> Bool { id.hasPrefix("de-") }

    // MARK: Import

    @Test func upgradeKeepsEnglishProgressAndAddsColumns() async throws {
        // A 1.4.4 database: migrated up to v9, with a card and progress.
        let queue = try DatabaseQueue(configuration: AppDatabase.sharedConfiguration())
        try Migrations.migrator.migrate(queue, upTo: "v9")
        try await queue.write { db in
            try db.execute(sql: """
                INSERT INTO card (id, word, pos, level, tr, example_en, example_tr)
                VALUES ('b1-apple0', 'apple0', 'n', 'B1', '["elma"]', 'x', 'y')
                """)
            try CardState(cardID: "b1-apple0", state: .learned, correctStreak: 3, favorite: true).insert(db)
        }
        let db = try AppDatabase(queue)
        try await db.reader.read { db throws in
            let card = try #require(try Card.fetchOne(db, key: "b1-apple0"))
            #expect(card.lang == "en" && card.article == nil && card.position == nil)
            #expect(try CardState.fetchOne(db, key: "b1-apple0")?.correctStreak == 3)
            #expect(try !LanguageDeck.isAvailable(.german, db: db))
        }
    }

    @Test func importsKeepEachOtherAndProgress() async throws {
        let db = try await makeDatabase()
        try await db.writer.write { db throws in
            try CardState(cardID: "de-a1-test1", state: .learned).insert(db)
            try CardState(cardID: "b1-apple1", state: .learned).insert(db)
        }
        // A newer English file that drops a word leaves German alone.
        _ = try await ContentImporter.importIfNeeded(
            try TestSupport.cardsJSON(version: 2, english.dropLast().map { ($0, [.general]) }), into: db)
        try await db.reader.read { db throws in
            #expect(try LanguageDeck.count(.german, db: db) == german.count)
            #expect(try Card.fetchCount(db) == german.count + english.count - 1)
        }
        // A newer German file that drops a word leaves English and the learner's words alone.
        try await db.writer.write { db throws in
            let list = try UserLists.create(title: "Liste", isPro: true, db: db)
            try UserLists.addCustom(word: "own", meaning: "kendi", pos: .noun, level: .b1, to: list.id, db: db)
        }
        try await ContentImporter.importLanguage(.german, try TestSupport.germanJSON(version: 2, freeCount: free, Array(german.dropFirst())), into: db)
        try await db.reader.read { db throws in
            #expect(try LanguageDeck.count(.german, db: db) == german.count - 1)
            #expect(try Card.fetchCount(db) == german.count - 1 + english.count - 1 + 1)
            #expect(try CardState.fetchOne(db, key: "de-a1-test1")?.state == .learned)
            #expect(try Card.fetchOne(db, key: "de-a1-test2")?.position == 1)
        }
    }

    @Test func missingFileShowsNothingGerman() async throws {
        let db = try await makeDatabase(.de)
        try await db.writer.write { try CardState(cardID: "de-a1-test1", state: .learned).insert($0) }
        try await ContentImporter.importLanguage(.german, nil, into: db)
        try await db.reader.read { db throws in
            #expect(try CardState.fetchOne(db, key: "de-a1-test1")?.state == .learned)
            #expect(try !LanguageDeck.isAvailable(.german, db: db))
            #expect(try LearningLanguage.current(db: db) == .en)
            #expect(try Preferences.load(db).entitledDecks == [.b1])
            #expect(try DeckQueries.progress(db: db).map(\.deck).contains(.language(.german)) == false)
            #expect(try WordQueries.list(segment: .all, search: "Testwort", db: db).isEmpty)
        }
    }

    // MARK: The free 100 and Pro

    @Test func freeWordsOnlyUntilProAndProgressStays() async throws {
        let db = try await makeDatabase(.de)
        let freeIDs = Set(german.prefix(free).map(\.id))
        try await db.writer.write { db throws in
            #expect(try sourceIDs(db) == freeIDs)
            try pro(true, db)
            #expect(try sourceIDs(db) == Set(german.map(\.id)))
            // A learned paid word, then Pro ends.
            try CardState(cardID: "de-a1-test20", state: .learned, correctStreak: 1, lastAnsweredOn: LocalDate(year: 2026, month: 1, day: 1)).insert(db)
            try CardState(cardID: "de-a1-test21", state: .struggling).insert(db)
            #expect(try Mistakes.count(db: db) == 1)
            try pro(false, db)
            // Seen words stay open (plan 10); the unseen ones past the free hundred close.
            #expect(try sourceIDs(db) == freeIDs.union(["de-a1-test20", "de-a1-test21"]))
            #expect(try Mistakes.count(db: db) == 1)
            #expect(try CardState.fetchOne(db, key: "de-a1-test20")?.correctStreak == 1)
            #expect(try WordQueries.item(id: "de-a1-test20", db: db)?.locked == false)
            #expect(try WordQueries.item(id: "de-a1-test22", db: db)?.locked == true)
            #expect(try WordQueries.item(id: "de-a1-test3", db: db)?.locked == false)
        }
    }

    @Test func trialOpensAllAndQueueDropsLockedWordsWhenItEnds() async throws {
        let db = try await makeDatabase(.de, rotation: .thirtyMinutes)
        let clock = AppClock.system
        let end = clock.now.addingTimeInterval(3 * 3600)
        try await db.writer.write { db throws in
            try ProEntitlement.cacheTrialEnd(end, db: db)
            #expect(try sourceIDs(db) == Set(german.map(\.id)))
            var rng = SeededGenerator(seed: 1)
            let queue = try WidgetQueue.refill(db: db, clock: clock, using: &rng)
            let paid = Set(german.dropFirst(free).map(\.id))
            #expect(queue.filter { $0.slotStart >= end }.allSatisfy { !paid.contains($0.cardID) })
            #expect(!queue.filter { $0.slotStart >= end }.isEmpty)
            // Trial over: nothing locked stays queued.
            try ProEntitlement.cacheTrialEnd(clock.now.addingTimeInterval(-60), db: db)
            let after = try WidgetQueue.refill(db: db, clock: clock, using: &rng)
            // A word already seen stays open (plan 10); which ones depends on the time of day.
            let seen = Set(try String.fetchAll(db, sql: "SELECT card_id FROM card_state"))
            #expect(after.allSatisfy { !paid.subtracting(seen).contains($0.cardID) })
        }
    }

    // MARK: Which pools German is in

    @Test(arguments: LearningLanguage.allCases)
    func everyPoolFollowsTheLearnedLanguage(_ language: LearningLanguage) async throws {
        let db = try await makeDatabase(language)
        let today = LocalDate(year: 2026, month: 6, day: 1)
        try await db.writer.write { db in
            // One struggling and one learned word in each language.
            for id in ["de-a1-test1", "b1-apple1"] { try CardState(cardID: id, state: .struggling).insert(db) }
            for id in ["de-a1-test2", "b1-apple2"] {
                try CardState(cardID: id, state: .learned, correctStreak: 1, lastAnsweredOn: LocalDate(year: 2026, month: 1, day: 1)).insert(db)
            }
            func check(_ ids: [String], _ name: String) {
                #expect(!ids.isEmpty, "\(name)")
                #expect(ids.contains(where: isGerman) == language.hasGerman, "\(name)")
                #expect(ids.contains { !isGerman($0) } == language.hasEnglish, "\(name)")
            }
            check(Array(try sourceIDs(db)), "widget")
            check(try Garden.plants(db: db, today: today).map(\.cardID), "garden")
            check(try Mistakes.entries(db: db).map(\.cardID), "mistakes")
            check(try WordQueries.list(segment: .learned, db: db).map(\.id), "learned")
            check(try WidgetTimelineBuilder.strugglingCards(db: db, limit: 10).map(\.id), "struggling")
            #expect(try Mistakes.count(db: db) == language.codes.count)
            #expect(try ShareMomentQueries.totalLearned(db: db) == 1)
            var rng = SeededGenerator(seed: 1)
            let games = try GamePool.cards(count: 40, singleWords: false, db: db, today: today, using: &rng)
            #expect(!games.isEmpty && games.allSatisfy { $0.lang == language.countCode })
        }
    }

    @Test(arguments: [LearningLanguage.en, .de], [false, true])
    func queueReviewWatchAndSentenceRoundsKeepToOneLanguage(_ language: LearningLanguage, isPro: Bool) async throws {
        let db = try await makeDatabase(language)
        try await db.writer.write { db in
            try pro(isPro, db)
            let clock = AppClock.fixed(Date(timeIntervalSince1970: 1_780_000_000), timeZone: TimeZone(identifier: "Europe/Istanbul")!)
            var rng = SeededGenerator(seed: 3)
            let german = language == .de
            let meanings = Dictionary(grouping: try Card.fetchAll(db), by: \.lang)
                .mapValues { Set($0.flatMap { [$0.meaning, $0.word, $0.displayWord] }) }
            let own = try #require(meanings[language.countCode])

            let queue = try WidgetQueue.refill(db: db, clock: clock, using: &rng)
            #expect(!queue.isEmpty)
            #expect(queue.allSatisfy { isGerman($0.cardID) == german && $0.quizOptions.allSatisfy(own.contains) })
            let watch = try WatchPayload.make(db: db, clock: clock, using: &rng)
            #expect(!watch.slots.isEmpty && watch.slots.allSatisfy { $0.card.lang == language.countCode })
            let review = try QuickReview.makeQuestions(db: db, today: clock.today, using: &rng)
            #expect(!review.isEmpty)
            for question in review {
                #expect(question.card.lang == language.countCode)
                if case .meaning(let options) = question.kind { #expect(options.allSatisfy(own.contains)) }
            }
            let games = try GamePool.cards(count: 40, singleWords: false, db: db, today: clock.today, using: &rng)
            #expect(games.allSatisfy { $0.lang == language.countCode })
            let gaps = try GapFill.questions(db: db, cards: games, using: &rng)
            #expect(gaps.allSatisfy { $0.options.allSatisfy(own.contains) })
            // The placement test is English only, whatever is learned.
            let placement = try PlacementTest.questions(db: db, using: &rng)
            #expect(placement.values.joined().allSatisfy { !$0.card.isGerman })
        }
    }

    @Test func switchingLanguageBackKeepsDecksAndProgress() async throws {
        let db = try await makeDatabase(.en, decks: [.b1, .yds])
        try await db.writer.write { db in
            try CardState(cardID: "b1-apple1", state: .learned).insert(db)
            let before = try Preferences.load(db)
            try LearningLanguage.set(.de, db: db)
            #expect(try Preferences.load(db).entitledDecks == [.language(.german)])
            #expect(try sourceIDs(db).allSatisfy { isGerman($0) })
            // Something else saves the settings meanwhile.
            try Preferences.load(db).save(db)
            try LearningLanguage.set(.en, db: db)
            #expect(try Preferences.load(db) == before)
            #expect(try CardState.fetchOne(db, key: "b1-apple1")?.state == .learned)
        }
    }

    @Test func ownListsStayOutWhileOnlyGerman() async throws {
        let db = try await makeDatabase(.de)
        try await db.writer.write { db in
            let list = try UserLists.create(title: "Liste", isPro: true, db: db)
            try UserLists.addCustom(word: "own", meaning: "kendi", pos: .noun, level: .b1, to: list.id, db: db)
            #expect(try sourceIDs(db).allSatisfy { isGerman($0) })
            try LearningLanguage.set(.both, db: db)
            #expect(try sourceIDs(db).contains { $0.hasPrefix(UserLists.customPrefix) })
        }
    }

    @Test func englishPoolsHaveNoGerman() async throws {
        let db = try await makeDatabase(.de)
        let today = LocalDate(year: 2026, month: 6, day: 1)
        try await db.writer.write { db throws in
            try pro(true, db)
            for card in german.prefix(5) { try CardState(cardID: card.id, state: .struggling).insert(db) }
            var rng = SeededGenerator(seed: 1)
            // With only German learned, the games are German.
            let games = try GamePool.cards(count: 40, singleWords: false, db: db, today: today, using: &rng)
            #expect(!games.isEmpty && games.allSatisfy { $0.isGerman })
            #expect(try WidgetTimelineBuilder.strugglingCards(db: db, limit: 10, language: "en").isEmpty)
            for deck in DeckID.allCases {
                let ids = try QuickReview.scoredWords(db: db, deck: deck).map(\.id)
                #expect(ids.allSatisfy { !isGerman($0) }, "\(deck)")
            }
        }
    }

    @Test func optionsStayInOneLanguageAndArticlesDoNotGiveTheAnswerAway() async throws {
        let db = try await makeDatabase()
        try await db.reader.read { db throws in
            var rng = SeededGenerator(seed: 1)
            let noun = try #require(try Card.fetchOne(db, key: "de-a1-test3"))
            let options = try CardQueries.quizOptions(for: noun, optionCount: 4, db: db, using: &rng)
            #expect(options.count == 4 && options.contains("der Testwort3"))
            #expect(options.allSatisfy { $0.hasPrefix("der Testwort") })
            // Only free words: the numbers stay under the limit.
            #expect(options.allSatisfy { (Int($0.dropFirst("der Testwort".count)) ?? 999) < free })
            let apple = try #require(try Card.fetchOne(db, key: "b1-apple0"))
            let wrong = try CardQueries.distractors(for: apple, count: 10, db: db, using: &rng)
            #expect(wrong.allSatisfy { $0.hasPrefix("apple") })
        }
        // With Pro, a verb only gets words without an article.
        try await db.writer.write { db throws in
            try pro(true, db)
            var rng = SeededGenerator(seed: 1)
            let verb = try #require(try Card.fetchOne(db, key: "de-a1-test100"))
            let options = try CardQueries.quizOptions(for: verb, optionCount: 4, db: db, using: &rng)
            #expect(options.count == 4 && options.allSatisfy { !$0.hasPrefix("der ") })
        }
    }

    @Test func germanAnswerIsTheWordWithItsArticle() async throws {
        let db = try await makeDatabase(.de)
        try await db.reader.read { db throws in
            var rng = SeededGenerator(seed: 2)
            let questions = try QuickReview.makeQuestions(db: db, using: &rng)
            #expect(!questions.isEmpty)
            for question in questions {
                guard case .meaning(let options) = question.kind else { Issue.record("written German question"); continue }
                #expect(options.contains(question.card.displayWord) && question.isCorrect(question.card.displayWord))
            }
        }
    }

    /// A short plain-letter German word would be typed in English; in German it never is
    /// (ä/ö/ü/ß are not on the letter keys).
    @Test func germanNounsAreAnsweredAndShownWithTheirArticle() throws {
        let card = TestSupport.germanCard(1)
        #expect(card.displayWord != card.word)
        for (answer, right) in [(card.displayWord, true), ("die Falsch", false)] {
            let snapshot = WidgetSnapshot(date: .now, card: card, quizOptions: [card.displayWord, "die Falsch"], quizAnswer: answer)
            #expect(snapshot.quizCorrect == right)
            var watch = WatchPayload(generatedAt: .now, slots: [.init(start: .distantPast, card: card, state: .new, quizOptions: snapshot.quizOptions)],
                                     reviewedToday: 0, reviewedDay: LocalDate(year: 2026, month: 6, day: 1))
            watch.apply(.answer(cardID: card.id, option: answer, slotStart: .distantPast))
            #expect((watch.slots[0].state == .struggling) == !right)
        }
        let game = MatchGame(cards: (0..<6).map { TestSupport.germanCard($0) }, seed: 1)
        #expect(game.english.compactMap { $0 }.allSatisfy { $0.text == $0.card.displayWord })
        #expect(ReviewQuestion(card: card, kind: .write).mistakeHint("x") == nil)
    }

    @Test func germanWordsAreNeverTyped() async throws {
        let words = ["Haus", "Baum", "Hund", "Tisch", "Stuhl", "Buch"].map { word in
            var card = TestSupport.germanCard(0, article: nil, pos: .verb)
            card.id = "de-a1-\(word)"
            card.word = word
            return card
        }
        let db = try await makeDatabase(.de, german: words)
        try await db.reader.read { db throws in
            let single = words.allSatisfy { $0.isSingleWord }
            #expect(single)
            var rng = SeededGenerator(seed: 3)
            let round = try QuickReview.makeQuestions(db: db, using: &rng)
            // Yanlışlarım and "Sula" build their rounds from card ids.
            let fromIDs = try QuickReview.makeQuestions(cardIDs: words.map(\.id), db: db, using: &rng)
            for question in round + fromIDs {
                if case .write = question.kind { Issue.record("written German question") }
            }
            #expect(round.count == words.count && fromIDs.count == words.count)
        }
    }

    // MARK: Lists and search

    @Test func germanStaysOutOfLists() async throws {
        let db = try await makeDatabase()
        try await db.writer.write { db throws in
            let list = try UserLists.create(title: "Liste", isPro: true, db: db)
            try UserLists.add(cardID: "de-a1-test1", to: list.id, db: db)
            #expect(try UserLists.cards(of: list.id, db: db).isEmpty)
            #expect(try UserLists.suggestions("Testwort", db: db).isEmpty)
        }
    }

    @Test func searchFindsUmlautsTypedPlain() {
        var card = TestSupport.germanCard(1, article: "die")
        card.word = "Prüfstraße"
        for typed in ["prufstrasse", "pruefstrasse", "prüfstraße", "die pruf", "PRUFSTRASSE"] {
            #expect(WordQueries.matches(card, needle: WordQueries.normalize(typed)), "\(typed)")
        }
        #expect(!WordQueries.matches(card, needle: WordQueries.normalize("elma")))
        #expect(!WordQueries.matches(card, needle: WordQueries.normalize("deneme"), meaning: false))
    }

    @Test func searchInKelimelerFindsAllGermanAndShowsLocks() async throws {
        let db = try await makeDatabase(.both)
        try await db.reader.read { db throws in
            let found = try WordQueries.list(segment: .all, search: "testwort", db: db)
            #expect(found.count == german.count)
            #expect(found.filter(\.locked).count == german.count - free)
            // Without a search only met words are there.
            #expect(try WordQueries.list(segment: .all, db: db).allSatisfy { !$0.card.isGerman })
        }
    }

    // MARK: The page

    @Test func pageListsTopicsInFileOrderWithLocks() async throws {
        var words = german
        for index in words.indices { words[index].topic = index < 20 ? "Zaman" : "Ev" }
        let ordered = words.map(\.id)
        let db = try await makeDatabase(german: words)
        try await db.reader.read { db throws in
            let topics = try LanguageDeck.topics(.german, db: db)
            #expect(topics.map(\.name) == ["Zaman", "Ev"])
            #expect(topics[0].items.map(\.id) == Array(ordered.prefix(20)))
            #expect(topics.flatMap(\.items).filter(\.locked).count == ordered.count - free)
        }
    }

    @Test func switchAsksOnceAndGoesBackToEnglish() async throws {
        let db = try await makeDatabase(.en)
        try await db.writer.write { db in
            #expect(try LanguageDeck.shouldAsk(db: db))
            try LanguageDeck.setShown(.german, true, onlyThis: true, db: db)
            #expect(try LearningLanguage.current(db: db) == .de)
            try LanguageDeck.setShown(.german, false, db: db)
            #expect(try LearningLanguage.current(db: db) == .en)
            #expect(try !LanguageDeck.shouldAsk(db: db))
            try LanguageDeck.setShown(.german, true, db: db)
            #expect(try LearningLanguage.current(db: db) == .both)
        }
    }

    @Test func limitCardComesAfterEveryFreeWordAndOnlyOnce() async throws {
        let db = try await makeDatabase(.de)
        try await db.writer.write { db in
            #expect(try LanguageDeck.limitCard(.german, db: db) == nil)
            for card in german.prefix(free - 1) { try CardState(cardID: card.id, lastShownAt: .now).insert(db) }
            #expect(try LanguageDeck.limitCard(.german, db: db) == nil)
            try CardState(cardID: german[free - 1].id, state: .learned, lastAnsweredOn: LocalDate(year: 2026, month: 1, day: 1)).insert(db)
            #expect(try LanguageDeck.limitCard(.german, db: db) == german.count - free)
            try pro(true, db)
            #expect(try LanguageDeck.limitCard(.german, db: db) == nil)
            try pro(false, db)
            try LanguageDeck.dismissLimitCard(.german, db: db)
            #expect(try LanguageDeck.limitCard(.german, db: db) == nil)
        }
    }

    @Test func texts() {
        #expect(LanguageDeck.limitTitle(free: 100) == "İlk 100 kelime tamam")
        #expect(LanguageDeck.limitText(475) == "Kalan 475 kelime Pro'da.")
        #expect(LanguageDeck.rowSubtitle(.german, count: 575) == "A1 ve A2 · 575 kelime")
        #expect(LanguageDeck.lockedText == "Bu kelime Pro'da." && LanguageDeck.proButton == "Pro'ya bak")
        #expect(LanguageDeck.pluralLine("die Testworte") == "Çoğulu: die Testworte" && LanguageDeck.pluralOnlyLine == "Yalnız çoğul")
        #expect(PaywallTrigger.language.headline() == "Telefonuna baktıkça öğren")
    }

    // MARK: Files

    @Test func englishCardsAreWrittenAsBefore() throws {
        let json = String(decoding: try JSONEncoder().encode(TestSupport.card("apple")), as: UTF8.self)
        #expect(!json.contains("lang") && !json.contains("article"))
    }

    /// The real file, when this machine has it: it decodes and is complete. No word is printed.
    @Test func bundledLanguageFileDecodes() throws {
        let url = TestSupport.repoRoot.appendingPathComponent("Content/almanca.json")
        guard FileManager.default.fileExists(atPath: url.path) else { return }
        let file = try JSONDecoder().decode(LanguageFile.self, from: Data(contentsOf: url))
        #expect(file.freeCount == 100 && file.cards.count > 500)
        #expect(Set(file.cards.map(\.id)).count == file.cards.count)
        let nounsWithoutArticle = file.cards.filter { $0.pos == .noun && $0.article == nil }.count
        #expect(nounsWithoutArticle == 0)
        #expect(file.cards.allSatisfy { $0.id.hasPrefix("de-") && $0.topic != nil })
    }
}
