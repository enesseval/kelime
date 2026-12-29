import Foundation
import GRDB

/// Shape of `Content/cards.json`.
public struct CardsFile: Codable, Sendable {
    public var contentVersion: Int
    public var cards: [ContentCard]
    /// Course units (A1…), with their card ids and stories. Absent in older files.
    public var units: [ContentUnit]?
}

/// A card as written in `cards.json`: the card plus its tag decks.
public struct ContentCard: Codable, Sendable {
    public var card: Card
    public var decks: [DeckTag]

    public init(card: Card, decks: [DeckTag]) {
        self.card = card
        self.decks = decks
    }

    enum CodingKeys: String, CodingKey { case decks }

    public init(from decoder: Decoder) throws {
        card = try Card(from: decoder)
        decks = try decoder.container(keyedBy: CodingKeys.self).decode([DeckTag].self, forKey: .decks)
    }

    public func encode(to encoder: Encoder) throws {
        try card.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(decks, forKey: .decks)
    }
}

/// Shape of `Content/almanca.json`. The cards are in the order they are taught; the first
/// `freeCount` are free.
public struct GermanFile: Codable, Sendable {
    public var contentVersion: Int
    public var freeCount: Int
    public var cards: [Card]

    public init(contentVersion: Int, freeCount: Int, cards: [Card]) {
        self.contentVersion = contentVersion
        self.freeCount = freeCount
        self.cards = cards
    }
}

public enum ImportResult: Equatable, Sendable {
    case upToDate(version: Int)
    case imported(version: Int, cardCount: Int)
}

/// Imports bundled cards into the shared database.
///
/// Runs on first launch and whenever `contentVersion` goes up. Cards are upserted by `id` in a
/// single transaction; user progress (`card_state`, logs, puzzles) is never touched.
public enum ContentImporter {
    public static func decode(_ data: Data) throws -> CardsFile {
        try JSONDecoder().decode(CardsFile.self, from: data)
    }

    /// Imports `data` unless the database already holds this content version or a newer one.
    /// `progress` receives values from 0 to 1 and may be called from any thread.
    public static func importIfNeeded(
        _ data: Data,
        into database: AppDatabase,
        progress: @escaping @Sendable (Double) -> Void = { _ in }
    ) async throws -> ImportResult {
        let file = try decode(data)
        let current = try await database.reader.read { db in
            try Settings.int(.contentVersion, in: db)
        }
        // Never steps back: a launch with older bundled content keeps a newer download.
        if let current, current >= file.contentVersion, try database.hasContent() {
            progress(1)
            return .upToDate(version: file.contentVersion)
        }

        try await database.writer.write { db in
            try apply(file, in: db, progress: progress)
        }
        return .imported(version: file.contentVersion, cardCount: file.cards.count)
    }

    static func apply(_ file: CardsFile, in db: Database, progress: @Sendable (Double) -> Void) throws {
        let incomingIDs = Set(file.cards.map(\.card.id))
        // Only English cards: the German file has its own import.
        let existingIDs = try Set(String.fetchAll(db, sql: "SELECT id FROM card WHERE lang = 'en'"))

        // Cards dropped from the content disappear from rotation; their progress rows stay.
        // The learner's own words are not content and always stay.
        let removed = existingIDs.subtracting(incomingIDs).filter { !$0.hasPrefix(UserLists.customPrefix) }
        if !removed.isEmpty {
            _ = try Card.filter(keys: Array(removed)).deleteAll(db)
        }

        let total = max(file.cards.count, 1)
        let step = max(total / 50, 1)
        for (index, item) in file.cards.enumerated() {
            try item.card.upsert(db)
            try db.execute(sql: "DELETE FROM card_deck WHERE card_id = ?", arguments: [item.card.id])
            for deck in Set(item.decks) {
                try CardDeck(cardID: item.card.id, deck: deck).insert(db)
            }
            if index % step == 0 {
                progress(Double(index) / Double(total))
            }
        }

        try Curriculum.replace(with: file.units ?? [], db: db)
        try Settings.set(.contentVersion, file.contentVersion, in: db)
        progress(1)
    }

    // MARK: German

    /// Imports the bundled German words when their version went up. Only German cards are
    /// touched; progress rows stay. `nil` data means the build has no German file: any German
    /// card goes, so nothing German shows.
    public static func importGerman(_ data: Data?, into database: AppDatabase) async throws {
        guard let data else {
            try await database.writer.write { try removeGerman(db: $0) }
            return
        }
        let file = try JSONDecoder().decode(GermanFile.self, from: data)
        try await database.writer.write { db in
            if let current = try Settings.int(.germanContentVersion, in: db), current >= file.contentVersion,
               try German.isAvailable(db: db) { return }
            try applyGerman(file, in: db)
        }
    }

    static func applyGerman(_ file: GermanFile, in db: Database) throws {
        let incoming = Set(file.cards.map(\.id))
        let existing = try Set(String.fetchAll(db, sql: "SELECT id FROM card WHERE lang = 'de'"))
        let removed = existing.subtracting(incoming)
        if !removed.isEmpty { _ = try Card.filter(keys: Array(removed)).deleteAll(db) }
        for (index, item) in file.cards.enumerated() {
            var card = item
            card.lang = German.language
            card.position = index
            try card.upsert(db)
            try db.execute(sql: "DELETE FROM card_deck WHERE card_id = ?", arguments: [card.id])
            try CardDeck(cardID: card.id, deck: .almanca).insert(db)
        }
        try Settings.set(.germanFreeCount, file.freeCount, in: db)
        try Settings.set(.germanContentVersion, file.contentVersion, in: db)
    }

    static func removeGerman(db: Database) throws {
        guard try German.isAvailable(db: db) else { return }
        try db.execute(sql: "DELETE FROM card WHERE lang = 'de'")
        // The learned language reads as `en` while there are no German cards.
        try Settings.set(.germanContentVersion, nil as String?, in: db)
    }
}
