import Foundation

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

    /// The stat tiles in order. Tiles with value 0 are dropped, except the first two.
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
        return all.enumerated().filter { $0.offset < 2 || $0.element.0 > 0 }
            .map { TrialTile(value: $0.element.1, label: $0.element.2) }
    }
}

extension TrialSummary {
    /// What stays free, in the learned languages.
    public static func freeKept(_ learning: LearningLanguage) -> [String] {
        learning.hasEnglish ? freeKept : freeKept.filter { $0 != "İlk listen" }
    }

    public static func proUnlocks(_ learning: LearningLanguage, languages: [LanguageCount]) -> [String] {
        if let words = PaywallText.allWords(learning, languages) { return [words, "Bulmaca arşivi sınırsız", "Sana Özel Bulmaca"] }
        return switch languages.count {
        case 0: proUnlocks
        case 1: proUnlocks + ["\(languages[0].language.name) \(languages[0].count) kelime"]
        default: proUnlocks + ["\(languages.count) dil daha"]
        }
    }

    /// "3 günde N kelime çalıştın."; "Denemen bitti." when N is 0.
    public static func headline(wordsStudied: Int) -> String {
        wordsStudied > 0 ? "3 günde \(wordsStudied) kelime çalıştın." : "Denemen bitti."
    }

    /// The primary button buys the yearly plan: "7 gün ücretsiz dene" when the store offers the
    /// 7-day trial, else "Yıllık Pro'ya geç".
    public static func primaryTitle(trialEligible: Bool) -> String {
        trialEligible ? "7 gün ücretsiz dene" : "Yıllık Pro'ya geç"
    }

    /// The line under the button; the prices are the store's own formatted strings.
    public static func priceLine(yearly: String, perMonth: String) -> String {
        "Sonra yıllık \(yearly) (ayda \(perMonth)). İstediğin zaman iptal."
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
