import Foundation
import GRDB

/// The lines of the end-of-trial summary: the Pro features the learner used in the 3 days,
/// with numbers. Features not used are not listed.
public enum TrialSummary {
    /// `ownLists` counts the learner's own lists; `examPercent` is the share of the exam list
    /// learned (nil without an exam plan). Zeros are not listed.
    public static func lines(usage: [String: Int], ownLists: Int, examPercent: Int?) -> [String] {
        func uses(_ f: TrialFeature) -> Int { usage[f.rawValue] ?? 0 }
        var lines: [String] = []
        if uses(.archive) > 0 { lines.append("Arşivden \(uses(.archive)) bulmaca") }
        if uses(.personalPuzzle) > 0 { lines.append("Sana özel \(uses(.personalPuzzle)) bulmaca") }
        if ownLists > 1 { lines.append("\(ownLists) kendi listen") }
        if let examPercent, examPercent > 0 { lines.append("Sınav planın %\(examPercent)") }
        return lines
    }
}

/// One stat tile of the end-of-trial summary.
public struct TrialTile: Sendable, Equatable {
    public let value: String
    public let label: String
}

extension TrialSummary {
    public static let freeKept = ["Kilit ekranı widget'ı", "Günün Bulmacası", "Sınırsız oyunlar",
                                  "Arşivden haftada 2 bulmaca", "İlk listen"]
    public static let proUnlocks = ["Bulmaca arşivi sınırsız", "Sana Özel Bulmaca",
                                    "Sınav planı ve geri sayım", "Sınırsız liste"]

    /// The stat tiles in order. Tiles with value 0 are dropped.
    /// `ownLists` counts the learner's own lists; only lists beyond the first count as "Kendi listen".
    public static func tiles(wordsStudied: Int, streakDays: Int, plants: Int = 0, usage: [String: Int],
                             ownLists: Int, examPercent: Int?) -> [TrialTile] {
        func uses(_ f: TrialFeature) -> Int { usage[f.rawValue] ?? 0 }
        let all: [(Int, String, String)] = [
            (wordsStudied, "\(wordsStudied)", "Çalışılan kelime"),
            (streakDays, "\(streakDays)", "Gün seri"),
            (plants, "\(plants)", "Bahçendeki bitki"),
            (uses(.archive), "\(uses(.archive))", "Arşivden bulmaca"),
            (uses(.personalPuzzle), "\(uses(.personalPuzzle))", "Sana Özel Bulmaca"),
            (ownLists > 1 ? ownLists : 0, "\(ownLists)", "Kendi listen"),
            (examPercent ?? 0, "%\(examPercent ?? 0)", "Sınav listesi tamamlandı"),
        ]
        return all.filter { $0.0 > 0 }.map { TrialTile(value: $0.1, label: $0.2) }
    }
}

extension TrialSummary {
    /// What stays free, in the learned languages.
    public static func freeKept(_ learning: LearningLanguage, gamesLimited: Bool = false) -> [String] {
        freeKept.map { gamesLimited && $0 == "Sınırsız oyunlar" ? "Günde \(GameQuota.freePerDay) oyun" : $0 }.filter {
            (learning.hasEnglish || $0 != "İlk listen") &&
            (learning.hasPuzzle || ($0 != "Günün Bulmacası" && $0 != "Arşivden haftada 2 bulmaca"))
        }
    }

    public static func proUnlocks(_ learning: LearningLanguage, languages: [LanguageCount]) -> [String] {
        if let words = PaywallText.allWords(learning, languages) {
            return learning.hasPuzzle
                ? [words, "Bulmaca arşivi sınırsız", "Sana Özel Bulmaca"]
                : [words, "Günde 24'e kadar yeni kelime", "Gece ve Sonbahar bahçe temaları"]
        }
        return switch languages.count {
        case 0: proUnlocks
        case 1: proUnlocks + ["\(languages[0].language.name) \(languages[0].count) kelime"]
        default: proUnlocks + ["\(languages.count) dil daha"]
        }
    }

    /// The third day's page (docs/V1_5_PLAN.md §10). It does not open with no word studied.
    public static func headline(wordsStudied: Int) -> String { "3 günde \(wordsStudied) kelime çalıştın." }

    public static let freeTitle = "Ücretsiz olan"
    public static let proTitle = "Pro ile açılan"

    /// The primary button buys the yearly plan. `offer`: the store gives it free days.
    public static func primaryTitle(offer: Bool) -> String { offer ? "7 gün ücretsiz dene" : "Yıllık Pro'ya geç" }

    /// The line under the button; the prices are the store's own formatted strings.
    public static func priceLine(offer: Bool, yearly: String, perMonth: String) -> String {
        (offer ? "Sonra yıllık " : "Yıllık ") + "\(yearly) (ayda \(perMonth)). İstediğin zaman iptal."
    }

    /// Different words answered in the first 72 hours.
    public static func studiedWords(before end: Date, db: Database) throws -> Int {
        try Int.fetchOne(db, sql: "SELECT COUNT(DISTINCT card_id) FROM review_log WHERE answered_at < ?", arguments: [end]) ?? 0
    }

    public static let otherPlans = "Diğer planlar"
    public static let continueFree = "Ücretsiz devam et"
}

/// The free games, in the order Günün Bulmacası's result suggests them.
public enum FreeGame: String, Sendable, CaseIterable {
    case wordSearch, match, sentence, gapFill

    /// The next free game after the daily puzzle: the first one not played today, else the first.
    public static func next(playedToday: Set<FreeGame>) -> FreeGame {
        allCases.first { !playedToday.contains($0) } ?? allCases[0]
    }
}
