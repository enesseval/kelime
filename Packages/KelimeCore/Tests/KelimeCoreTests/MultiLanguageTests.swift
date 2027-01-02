import Foundation
import GRDB
import Testing
@testable import KelimeCore

/// Several languages beside each other (docs/V1_5_PLAN.md §9). The languages and words here are
/// made up.
struct MultiLanguageTests {
    static let fakes = ["xa", "xb", "xc"].map { code in
        Language(code: code, name: "Dil\(code)", withForm: "Dil\(code)le", possessive: "Dil\(code)si", dative: "Dil\(code)e",
                 also: "Dil\(code) da", levels: "A1", file: code, deck: "DIL-\(code)", tag: "dil-\(code)", speech: "de-DE",
                 articles: [], settingsKey: "test_\(code)")
    }
    static let codes = fakes.map(\.code)

    let english = (0..<20).map { TestSupport.card("apple\($0)", level: .b1, pos: .noun, tr: ["elma \($0)"]) }

    init() {
        for language in Self.fakes { Languages.register(language) }
    }

    static func words(_ code: String) -> [Card] {
        let stems = ["ab", "ba", "ac", "ca", "ad", "da", "ae", "ea", "af", "fa", "ag", "ga", "ah", "ha", "ai", "ia"]
        return stems.enumerated().map { index, stem in
            Card(id: "\(code)-\(index)", word: "\(code)\(stem)", pos: .verb, level: .a1, tr: ["anlam \(code) \(index)"],
                 exampleEN: "Uno \(code)\(stem) due tre.", exampleTR: "Deneme cümlesi.", lang: code, topic: "Konu")
        }
    }

    func makeDatabase(_ files: [String] = codes, learning: [String] = ["en"]) async throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        _ = try await ContentImporter.importIfNeeded(try TestSupport.cardsJSON(version: 1, english.map { ($0, [.general]) }), into: db)
        for language in Self.fakes where files.contains(language.code) {
            try await ContentImporter.importLanguage(language, try TestSupport.germanJSON(freeCount: 10, Self.words(language.code)), into: db)
        }
        try await db.writer.write { db in
            try Preferences(enabledDecks: [.b1], rotationInterval: .default).save(db)
            try LearningLanguage.set(LearningLanguage(learning), db: db)
        }
        return db
    }

    @Test func storedTextAndOldValues() {
        #expect(LearningLanguage(stored: "en").codes == ["en"])
        #expect(LearningLanguage(stored: "de").codes == ["de"])
        #expect(LearningLanguage(stored: "both").codes == ["en", "de"])
        #expect(LearningLanguage(stored: "de,en").stored == "en,de")
        #expect(LearningLanguage(stored: "zz,xb").stored == "xb")
        #expect(LearningLanguage(stored: "zz").stored == "en")
        #expect(LearningLanguage(["xc", "en", "xa"]).stored == "en,xa,xc")
        #expect(LearningLanguage(["xa"]).with("xa", on: false) == .en)
    }

    @Test(arguments: [["en"], ["en", "xa", "xc"], ["xb"], ["xa", "xb", "xc"]])
    func noPoolShowsAWordOfAClosedLanguage(_ learning: [String]) async throws {
        let db = try await makeDatabase(learning: learning)
        let today = LocalDate(year: 2026, month: 6, day: 1)
        let allowed = Set(learning)
        try await db.writer.write { db in
            for id in ["b1-apple1", "xa-1", "xb-1", "xc-1"] { try CardState(cardID: id, state: .struggling).insert(db) }
            let language = Dictionary(uniqueKeysWithValues: try Card.fetchAll(db).map { ($0.id, $0.lang) })
            func check(_ ids: [String], _ name: String) {
                #expect(!ids.isEmpty, "\(name)")
                #expect(ids.allSatisfy { allowed.contains(language[$0] ?? "") }, "\(name)")
            }
            let clock = AppClock.fixed(Date(timeIntervalSince1970: 1_780_000_000), timeZone: TimeZone(identifier: "Europe/Istanbul")!)
            var rng = SeededGenerator(seed: 5)
            check(try CardQueries.candidates(in: Preferences.load(db).entitledDecks, db: db).map(\.cardID), "widget")
            check(try Garden.plants(db: db, today: today).map(\.cardID), "garden")
            check(try Mistakes.entries(db: db).map(\.cardID), "mistakes")
            check(try WordQueries.list(segment: .struggling, db: db).map(\.id), "list")
            check(try WidgetQueue.refill(db: db, clock: clock, using: &rng).map(\.cardID), "queue")
            check(try QuickReview.makeQuestions(db: db, today: clock.today, using: &rng).map(\.card.id), "review")
            let games = try GamePool.cards(count: 40, singleWords: false, db: db, today: today, using: &rng)
            check(games.map(\.id), "games")
            #expect(Set(games.map(\.lang)).count == 1)
            let hidden = try HiddenWords.ids(db: db)
            #expect(Set(language.filter { !allowed.contains($0.value) }.keys).isSubset(of: hidden))
        }
    }

    @Test func aLanguageWithoutItsFileDoesNotCount() async throws {
        let db = try await makeDatabase(["xa"], learning: ["en", "xb"])
        try await db.reader.read { db throws in
            #expect(try LearningLanguage.current(db: db) == .en)
            #expect(try LanguageDeck.available(db: db).map(\.code) == ["xa"])
        }
    }

    @Test func oneImportLeavesTheOtherLanguagesAndProgressComesBack() async throws {
        let db = try await makeDatabase(learning: ["en", "xa", "xb"])
        try await db.writer.write { db in try CardState(cardID: "xa-0", state: .learned).insert(db) }
        try await ContentImporter.importLanguage(Self.fakes[1], try TestSupport.germanJSON(version: 2, freeCount: 10, Array(Self.words("xb").dropLast())), into: db)
        try await ContentImporter.importLanguage(Self.fakes[2], nil, into: db)
        try await db.writer.write { db in
            #expect(try LanguageDeck.count(Self.fakes[0], db: db) == 16)
            #expect(try LanguageDeck.count(Self.fakes[1], db: db) == 15)
            #expect(try LanguageDeck.count(Self.fakes[2], db: db) == 0)
            try LearningLanguage.set(LearningLanguage(["en"]), db: db)
            try LearningLanguage.set(LearningLanguage(["en", "xa"]), db: db)
            #expect(try CardState.fetchOne(db, key: "xa-0")?.state == .learned)
        }
    }

    @Test func everyShippedLanguageHasSamples() {
        for language in Languages.builtIn {
            #expect(!language.samples.isEmpty, "\(language.name): samples is empty")
            #expect(language.samples.allSatisfy { $0.lang == language.code })
        }
    }

    @Test func emptyWordListTexts() {
        let none = "Aramana ya da filtrelerine uyan kelime yok."
        var filtered = WordFilter()
        filtered.levels = [.a1]
        #expect(WordSegment.all.emptyText(search: "", filter: WordFilter()) == "Çalıştığın kelimeler burada görünecek.")
        #expect(WordSegment.all.emptyText(search: "x", filter: WordFilter()) == none)
        #expect(WordSegment.all.emptyText(search: "", filter: filtered) == none)
        #expect(WordSegment.learned.emptyText(search: "x", filter: WordFilter()) == none)
        #expect(WordSegment.learned.emptyText(search: "", filter: filtered) == WordSegment.learned.emptyText)
    }

    /// Lists, search and the weekly numbers take only the learned languages, English or not.
    @Test func onlyLearnedLanguagesAreListedAndCounted() async throws {
        let db = try await makeDatabase(learning: ["en", "xa", "xb"])
        try await db.writer.write { db throws in
            try CardState(cardID: "xa-0", state: .struggling, favorite: true).insert(db)
            try CardState(cardID: "xb-0", state: .learned, favorite: true).insert(db)
            func ids(_ segment: WordSegment, _ search: String = "") throws -> Set<String> {
                Set(try WordQueries.list(segment: segment, search: search, db: db).map(\.id))
            }
            #expect(try ids(.favorites) == ["xa-0", "xb-0"])
            for closed in [["en"], ["en", "xc"], ["xc"]] {
                try LearningLanguage.set(LearningLanguage(closed), db: db)
                for segment in [WordSegment.all, .favorites, .struggling, .learned] {
                    for search in ["", "anlam"] {
                        #expect(try ids(segment, search).allSatisfy { !$0.hasPrefix("xa-") && !$0.hasPrefix("xb-") })
                    }
                }
                #expect(try Mistakes.count(db: db) == 0)
            }
            try LearningLanguage.set(LearningLanguage(["xa", "xb"]), db: db)
            #expect(try ids(.favorites) == ["xa-0", "xb-0"])
            #expect(try ids(.all, "x").count == 32)
            #expect(try ids(.struggling) == ["xa-0"])
        }
    }

    @Test func searchIgnoresHarakatAndLetterForms() {
        var card = TestSupport.card("مَدْرَسَة", level: .a1, pos: .noun, tr: ["okul"])
        for typed in ["مدرسه", "مدرسة", "مَدْرَسَة", "مـدرس"] {
            #expect(WordQueries.matches(card, needle: WordQueries.normalize(typed)), "\(typed)")
        }
        card.word = "أَعْلَى"
        for typed in ["اعلي", "أعلى", "إعلى", "آعلي", "ٱعلى"] {
            #expect(WordQueries.matches(card, needle: WordQueries.normalize(typed)), "\(typed)")
        }
    }

    @Test func hamzaCarriersAreTheirLetters() {
        #expect(WordQueries.normalize("ئ") == WordQueries.normalize("ي"))
        #expect(WordQueries.normalize("ؤ") == WordQueries.normalize("و"))
    }

    @Test func readingArticleAndDirection() throws {
        var card = TestSupport.card("eau", level: .a1, pos: .noun, tr: ["su"])
        card.article = "l'"
        card.reading = "spasibo"
        #expect(card.displayWord == "l'eau")
        #expect(Card.joined("la", "rue") == "la rue")
        #expect(Card.directed("abc", rightToLeft: true) == "\u{2067}abc\u{2069}")
        #expect(card.shownWord == "l'eau")
        // An English card is not searched by its reading (§12).
        #expect(!WordQueries.matches(card, needle: WordQueries.normalize("spasibo")))
        let decoded = try JSONDecoder().decode(Card.self, from: JSONEncoder().encode(card))
        #expect(decoded.reading == "spasibo")
    }

    @Test func eachLanguageKeepsItsOwnPuzzleSummary() async throws {
        let db = try await makeDatabase(learning: ["en", "xa", "xb"])
        let day = LocalDate(year: 2026, month: 6, day: 1)
        try await db.writer.write { db in
            try DailyPuzzleSummary(day: day, solved: 2, total: 7).save(language: "xa", db: db)
            try LearningLanguage.setPlayCode("xb", db: db)
            #expect(try DailyPuzzleSummary.load(db: db) == nil)
            try LearningLanguage.setPlayCode("xa", db: db)
            #expect(try DailyPuzzleSummary.load(db: db)?.solved == 2)
        }
        #expect(LanguagePuzzle.code(ofKey: LanguagePuzzle.key(Self.fakes[1], day: day)) == "xb")
        #expect(LanguagePuzzle.code(ofKey: "daily-B1-2026-06-01") == "en")
    }

    @Test func textsForSeveralLanguages() {
        let several = Self.fakes.map { LanguageCount(language: $0, count: 500) }
        #expect(PaywallText.reason(.base, languages: several, learning: .en) == "İngilizce ücretsiz. Pro ile diğer diller de tamamen açılır.")
        #expect(PaywallText.bullets(.base, languages: several, learning: .en).first == "3 dil daha, her birinde ilk 100 kelime ücretsiz")
        let only = LearningLanguage(["xa", "xb"])
        #expect(PaywallText.bullets(.base, languages: several, learning: only).first == "2 dilde 1000 kelimenin tamamı")
        #expect(TrialSummary.proUnlocks(only, languages: several).first == "2 dilde 1000 kelimenin tamamı")
        #expect(TrialSummary.proUnlocks(.en, languages: several).last == "3 dil daha")
        #expect(PaywallText.reason(.language, languages: [], learning: .en) == "Kelimelerin tamamı Pro ile açılır.")
        #expect(only.proLineWithoutEnglish == "Dillerindeki kelimelerin tamamı, sana özel bulmaca ve daha fazlası")
        let page = WhatsNew.announcement(several)
        #expect(page?.title == "Yeni diller geldi")
        #expect(page?.body == "Dilxa, Dilxb, Dilxc\nHer birinde ilk 100 kelime ücretsiz.")
        #expect(page?.open == "Dil seç" && page?.opensSettings == true)
        #expect(LearningLanguage(["xb", "xc"]).wording("İngilizceyle") == "Dilxble")
        #expect(LanguageDeck.onlyButton(Self.fakes[0]) == "Yalnız Dilxa")
    }
}
