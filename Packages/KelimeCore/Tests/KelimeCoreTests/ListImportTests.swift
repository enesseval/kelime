import Foundation
import GRDB
import Testing
@testable import KelimeCore

struct ListImportTests {
    func makeDatabase(level: CEFRLevel = .b1) throws -> AppDatabase {
        let db = try AppDatabase.inMemory()
        try db.writer.write { db in
            try Preferences(level: level, enabledDecks: [.a1]).save(db)
            try Card(id: "a1-happy", word: "happy", pos: .adjective, level: .a1, tr: ["mutlu"], exampleEN: "", exampleTR: "").insert(db)
            try Card(id: "a1-bank", word: "bank", pos: .noun, level: .a1, tr: ["banka"], exampleEN: "", exampleTR: "").insert(db)
            try Card(id: "b2-bank", word: "bank", pos: .verb, level: .b2, tr: ["yaslanmak"], exampleEN: "", exampleTR: "").insert(db)
            try Card(id: "c1-bank", word: "bank", pos: .noun, level: .c1, tr: ["x"], exampleEN: "", exampleTR: "").insert(db)
        }
        return db
    }

    @Test func separatorsNumberingAndMeanings() {
        let text = """
        1. abandon - terk etmek, bırakmak, vazgeçmek, fazlalık
        2) give up – vazgeçmek
        • ambiguous — belirsiz
        key: anahtar
        run=koşmak
        walk;yürümek
        talk\tkonuşmak
        - plain
        well-known
        """
        let parsed = ListImport.parse(text).entries
        #expect(parsed.map(\.word) == ["abandon", "give up", "ambiguous", "key", "run", "walk", "talk", "plain", "well-known"])
        #expect(parsed[0].meanings == ["terk etmek", "bırakmak", "vazgeçmek"])
        #expect(parsed[1].meanings == ["vazgeçmek"])
        #expect(parsed[3].meanings == ["anahtar"])
        #expect(parsed[7].meanings.isEmpty)
        #expect(parsed[8].meanings.isEmpty)
    }

    @Test func duplicatesBlankLinesAndLimits() {
        let long = String(repeating: "a", count: 41)
        let parsed = ListImport.parse("one\n\n  \nONE\n\(long)\ntwo")
        #expect(parsed.entries.map(\.word) == ["one", "two"])
        #expect(parsed.tooLong.count == 1)
        #expect(parsed.duplicates == ["ONE"])
        let many = (1...250).map { "w\($0)" }.joined(separator: "\n")
        let capped = ListImport.parse(many)
        #expect(capped.entries.count == 200)
        #expect(capped.unread == 50)
    }

    @Test func skippedCountHasReasonsButNotDuplicates() throws {
        let db = try makeDatabase()
        let long = String(repeating: "b", count: 41)
        let parsed = ListImport.parse("happy\nhappy\nmystery\n\(long)")
        let plan = try db.reader.read { db in try ListImport.plan(parsed, level: .a1, db: db) }
        #expect(plan.noMeaning == ["mystery"])
        #expect(plan.tooLong.count == 1)
        #expect(plan.duplicates == ["happy"])
        #expect(plan.skippedCount == 2)
        #expect(plan.count == 1)
    }

    @Test func csvQuotesHeaderAndDelimiters() {
        let csv = "Word,Meaning\n\"give, up\",\"vazgeçmek, bırakmak\"\nhappy,mutlu\n\"say \"\"hi\"\"\",merhaba\n"
        let entries = ListImport.parse(ListImport.csvToText(csv)).entries
        #expect(entries.map(\.word) == ["give, up", "happy", "say \"hi\""])
        #expect(entries[0].meanings == ["vazgeçmek", "bırakmak"])
        let semi = ListImport.parse(ListImport.csvToText("kelime;anlam\r\nrun;koşmak\r\nonly\r\n")).entries
        #expect(semi.map(\.word) == ["run", "only"])
        #expect(semi[0].meanings == ["koşmak"])
    }

    @Test func matchingCaseNearestLevelAndSkipping() throws {
        let db = try makeDatabase(level: .b1)
        let parsed = ListImport.parse("HAPPY - ignored\nBank\nserendipity - mutlu tesadüf\nmystery\nboarding pass - biniş kartı")
        let plan = try db.reader.read { db in try ListImport.plan(parsed, level: .b1, db: db) }
        // b1 is one step from b2 and three from a1: b2 wins.
        #expect(plan.matched.map(\.id) == ["a1-happy", "b2-bank"])
        #expect(plan.custom.map(\.word) == ["serendipity", "boarding pass"])
        #expect(plan.noMeaning == ["mystery"])
        #expect(plan.skippedCount == 1)
        #expect(plan.count == 4)
    }

    @Test func createsOwnListAndRespectsFreeLimit() throws {
        let db = try makeDatabase()
        let parsed = ListImport.parse("happy\nboarding pass - biniş kartı")
        let list = try db.writer.write { db -> UserList in
            let plan = try ListImport.plan(parsed, level: .a1, db: db)
            return try ListImport.create(title: "Hoca", plan: plan, isPro: false, level: .a1, db: db)
        }
        #expect(!list.imported)
        let cards = try db.reader.read { db in try UserLists.cards(of: list.id, db: db) }
        #expect(cards.map(\.word) == ["happy", "boarding pass"])
        #expect(cards[1].pos == .phrase && cards[1].id.hasPrefix(UserLists.customPrefix))
        #expect(throws: UserListError.limitReached) {
            try db.writer.write { db in
                try ListImport.create(title: "İkinci", plan: ListImport.Plan(matched: [], custom: [], noMeaning: []), isPro: false, level: .a1, db: db)
            }
        }
    }

    @Test func signalParameters() {
        let s = UsageSignal.listImported(count: 5, matched: 3, custom: 2, source: "csv")
        #expect(s.name == "Usage.listImported")
        #expect(s.parameters == ["count": "5", "matched": "3", "custom": "2", "source": "file"])
    }
}
