import Foundation
import GRDB

/// "İçe aktar": turns pasted text (or a txt/csv file) into a learner's own list. Pure parsing
/// first, then matching against the app's cards; the rules are in docs/SYNC.md.
public enum ListImport {
    public static let maxLines = 200
    public static let maxWord = 40
    public static let maxMeanings = 3
    /// Tried in this order of position: the one that starts earliest in the line splits it.
    static let separators = ["\t", " - ", " – ", " — ", ":", "=", ";"]

    public struct Entry: Equatable, Sendable {
        public var word: String
        public var meanings: [String]
    }

    /// Lines that were read (at most `maxLines` non-empty ones), plus what was left out and why.
    public struct Parsed: Equatable, Sendable {
        public var entries: [Entry]
        /// Words over `maxWord` characters (cut for display).
        public var tooLong: [String]
        /// Repeats of a word already read; shown, but not counted as skipped.
        public var duplicates: [String]
        /// Non-empty lines past `maxLines`.
        public var unread: Int
    }

    /// What importing would do: app cards to link, new words to write, words to leave out.
    public struct Plan: Equatable, Sendable {
        public var matched: [Card]
        public var custom: [Entry]
        /// Unknown words written without a meaning.
        public var noMeaning: [String]
        public var tooLong: [String] = []
        public var duplicates: [String] = []
        public var unread = 0
        public var count: Int { matched.count + custom.count }
        /// What the preview calls "Atlandı"; duplicates are not part of it.
        public var skippedCount: Int { noMeaning.count + tooLong.count + unread }

        public init(matched: [Card], custom: [Entry], noMeaning: [String], tooLong: [String] = [], duplicates: [String] = [], unread: Int = 0) {
            self.matched = matched
            self.custom = custom
            self.noMeaning = noMeaning
            self.tooLong = tooLong
            self.duplicates = duplicates
            self.unread = unread
        }
    }

    // MARK: Parsing

    public static func parse(_ text: String) -> Parsed {
        var entries: [Entry] = []
        var tooLong: [String] = []
        var duplicates: [String] = []
        var unread = 0
        var seen = Set<String>()
        var read = 0
        for raw in text.split(omittingEmptySubsequences: false, whereSeparator: \.isNewline) {
            let line = stripNumbering(String(raw).trimmingCharacters(in: .whitespaces))
            guard !line.isEmpty else { continue }
            read += 1
            if read > maxLines { unread += 1; continue }
            let (wordPart, meaningPart) = split(line)
            let word = wordPart.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !word.isEmpty else { continue }
            guard word.count <= maxWord else { tooLong.append(String(word.prefix(maxWord)) + "…"); continue }
            guard seen.insert(word.lowercased()).inserted else { duplicates.append(word); continue }
            let meanings = meaningPart.split(separator: ",")
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty }
            entries.append(Entry(word: word, meanings: Array(meanings.prefix(maxMeanings))))
        }
        return Parsed(entries: entries, tooLong: tooLong, duplicates: duplicates, unread: unread)
    }

    /// "1. ", "1) ", "- ", "• " at the start.
    static func stripNumbering(_ line: String) -> String {
        guard let range = line.range(of: #"^(\d+[.)]|[-•*])\s+"#, options: .regularExpression) else { return line }
        return String(line[range.upperBound...]).trimmingCharacters(in: .whitespaces)
    }

    static func split(_ line: String) -> (String, String) {
        var best: Range<String.Index>?
        for separator in separators {
            if let range = line.range(of: separator), best == nil || range.lowerBound < best!.lowerBound {
                best = range
            }
        }
        guard let best else { return (line, "") }
        return (String(line[..<best.lowerBound]), String(line[best.upperBound...]))
    }

    // MARK: CSV

    /// A csv as text lines for `parse`: first column the word, second the meaning (tab-joined).
    /// Comma or semicolon separated, quoted fields allowed, a "word"/"kelime" header row dropped.
    public static func csvToText(_ csv: String) -> String {
        let text = csv.hasPrefix("\u{FEFF}") ? String(csv.dropFirst()) : csv
        let delimiter = delimiter(of: text)
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var quoted = false
        var chars = Array(text)
        var i = 0
        func endField() { row.append(field); field = "" }
        func endRow() {
            endField()
            if row.contains(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) { rows.append(row) }
            row = []
        }
        chars.append("\n")
        while i < chars.count {
            let c = chars[i]
            if quoted {
                if c == "\"" {
                    if i + 1 < chars.count, chars[i + 1] == "\"" { field.append("\""); i += 1 } else { quoted = false }
                } else if c.isNewline {
                    field.append(" ")
                } else {
                    field.append(c)
                }
            } else if c == "\"" && field.isEmpty {
                quoted = true
            } else if c == delimiter {
                endField()
            } else if c.isNewline {
                // "\r\n" is one Character in Swift, so one row end.
                endRow()
            } else {
                field.append(c)
            }
            i += 1
        }
        if let first = rows.first?.first?.trimmingCharacters(in: .whitespaces).lowercased(), ["word", "kelime"].contains(first) {
            rows.removeFirst()
        }
        return rows.map { row in
            let word = row[0].trimmingCharacters(in: .whitespaces)
            let meaning = row.count > 1 ? row[1].trimmingCharacters(in: .whitespaces) : ""
            return meaning.isEmpty ? word : word + "\t" + meaning
        }.joined(separator: "\n")
    }

    /// Semicolon when the first line has more of them than commas (outside quotes).
    private static func delimiter(of text: String) -> Character {
        var commas = 0, semicolons = 0, quoted = false
        for c in text {
            if c == "\"" { quoted.toggle() }
            else if c.isNewline && !quoted { break }
            else if !quoted, c == "," { commas += 1 }
            else if !quoted, c == ";" { semicolons += 1 }
        }
        return semicolons > commas ? ";" : ","
    }

    // MARK: Matching

    /// Matches entries against the app's cards (case-insensitive, trimmed). When a word has
    /// several cards the one nearest `level` wins. Unknown words with a meaning become the
    /// learner's own; without a meaning they are skipped.
    public static func plan(_ parsed: Parsed, level: CEFRLevel, db: Database) throws -> Plan {
        let order = CEFRLevel.allCases
        let target = order.firstIndex(of: level) ?? 0
        let cards = try Card.filter(Column("lang") == "en" && !Column("id").like(UserLists.customPrefix + "%")).fetchAll(db)
        var byWord: [String: [Card]] = [:]
        for card in cards { byWord[card.word.trimmingCharacters(in: .whitespaces).lowercased(), default: []].append(card) }
        var matched: [Card] = [], custom: [Entry] = [], noMeaning: [String] = []
        var used = Set<String>()
        for entry in parsed.entries {
            if let options = byWord[entry.word.lowercased()] {
                let best = options.min { lhs, rhs in
                    let l = abs((order.firstIndex(of: lhs.level) ?? 0) - target)
                    let r = abs((order.firstIndex(of: rhs.level) ?? 0) - target)
                    return l != r ? l < r : lhs.level < rhs.level
                }!
                if used.insert(best.id).inserted { matched.append(best) }
            } else if entry.meanings.isEmpty {
                noMeaning.append(entry.word)
            } else {
                custom.append(entry)
            }
        }
        return Plan(matched: matched, custom: custom, noMeaning: noMeaning, tooLong: parsed.tooLong, duplicates: parsed.duplicates, unread: parsed.unread)
    }

    /// Creates the learner's own list from the plan. Throws `limitReached` for a full free quota.
    @discardableResult
    public static func create(title: String, plan: Plan, isPro: Bool, level: CEFRLevel, db: Database) throws -> UserList {
        let list = try UserLists.create(title: title, isPro: isPro, db: db)
        for card in plan.matched { try? UserLists.add(cardID: card.id, to: list.id, db: db) }
        for entry in plan.custom {
            try? UserLists.addCustom(word: entry.word, meaning: entry.meanings.joined(separator: ","), pos: .noun, level: level, to: list.id, db: db)
        }
        return list
    }
}
