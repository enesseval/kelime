import Foundation

/// The 1.5 Pro page's words (docs/V1_5_PLAN.md §5, §8 and §9). `languages` are the languages the
/// build has words of beyond English; with none, the headline and reason are the ones from before.
public enum PaywallText {
    public enum Plan: Sendable, CaseIterable { case monthly, annual, lifetime }

    public static let languagesHeadline = "Telefonuna baktıkça öğren"
    public static func subtitle(_ languages: [LanguageCount]) -> String {
        languages.count == 1
            ? "İngilizce ücretsiz. Pro ile \(languages[0].language.also) açılır."
            : "İngilizce ücretsiz. Pro ile diğer diller de tamamen açılır."
    }
    public static let onlyOtherSubtitle = "İlk 100 kelime ücretsiz. Pro ile hepsi açılır."
    /// The `language` reason in a build without words of another language.
    public static let missingSubtitle = "Kelimelerin tamamı Pro ile açılır."

    public static let gamesSubtitle = "Ücretsizde günde \(GameQuota.freePerDay) oyun var. Pro ile sınırsız oyna."
    public static let gamesBullet = "Sınırsız oyun"

    /// Every word of the learned languages, while English is off; nil without one in the build.
    static func allWords(_ learning: LearningLanguage, _ languages: [LanguageCount]) -> String? {
        let own = languages.filter { learning.has($0.language.code) }
        guard !learning.hasEnglish, let first = own.first else { return nil }
        return own.count == 1
            ? "\(first.language.name) \(first.count) kelimenin tamamı"
            : "\(own.count) dilde \(own.reduce(0) { $0 + $1.count }) kelimenin tamamı"
    }

    /// The triggers that speak of the app as a whole.
    private static func isGeneral(_ trigger: PaywallTrigger) -> Bool {
        [.base, .moment, .language].contains(trigger)
    }

    public static func headline(_ trigger: PaywallTrigger, languages: [LanguageCount], deck: DeckID? = nil) -> String {
        !languages.isEmpty && isGeneral(trigger) ? languagesHeadline : trigger.headline(deck: deck)
    }

    /// The reason line about the languages, or nil for the trigger's own one.
    public static func reason(_ trigger: PaywallTrigger, languages: [LanguageCount], learning: LearningLanguage) -> String? {
        if languages.isEmpty { return trigger == .language ? missingSubtitle : nil }
        guard isGeneral(trigger) else { return nil }
        return learning.hasEnglish ? subtitle(languages) : onlyOtherSubtitle
    }

    /// Three lines; the feature the page opened for goes first, at most four.
    public static func bullets(_ trigger: PaywallTrigger, languages: [LanguageCount], learning: LearningLanguage) -> [String] {
        let daily = "Günde 24'e kadar yeni kelime"
        let garden = "Gece ve Sonbahar bahçe temaları"
        if let words = allWords(learning, languages) {
            let all = [words, daily, learning.hasPuzzle ? "Bulmaca arşivinin tamamı" : garden]
            return switch trigger {
            case .games: Array(([gamesBullet] + all).prefix(4))
            case .garden: [garden] + all.filter { $0 != garden }
            case .rotation: [daily] + all.filter { $0 != daily }
            case .archive: [all[2], all[0], all[1]]
            case .mistakes: ["Zorlandığın kelimelerin hepsini tekrar et"] + all
            default: all
            }
        }
        let words: String? = switch languages.count {
        case 0: nil
        case 1: "\(languages[0].language.name) \(languages[0].count) kelime (ilk \(languages[0].free) ücretsiz)"
        default: "\(languages.count) dil daha, her birinde ilk \(languages.map(\.free).min() ?? LanguageDeck.defaultFreeCount) kelime ücretsiz"
        }
        let unlimited = "Sınırsız kendi listen ve bulmaca arşivi"
        let basic = [words, daily, unlimited].compactMap { $0 }
        let first: String? = switch trigger {
        case .language: words
        case .rotation: daily
        case .lists, .archive: unlimited
        case .share: "Listeni linkle paylaş"
        case .discover: "Keşfet'ten hazır listeler"
        case .personalPuzzle: "Sana özel bulmaca"
        case .examPlan, .ydsplan: "Sınav planı: güne göre kelime hedefi"
        case .garden: garden
        case .mistakes: "Zorlandığın kelimelerin hepsini tekrar et"
        case .games: gamesBullet
        case .base, .moment, .day3, .newyear, .afterExam: nil
        }
        guard let first else { return basic }
        return Array(([first] + basic.filter { $0 != first }).prefix(4))
    }

    /// The reason line of the plans opened from the third day's page.
    public static let day3Subtitle = "Ücretsiz olan her şey öyle kalır; Pro hepsini açar."

    /// The line right under the button: what is billed for the chosen plan. `price` is the store's
    /// text; `intro` is what the store offers on the yearly plan.
    public static func billing(_ plan: Plan, price: String, intro: YearlyIntroKind) -> String {
        switch plan {
        case .monthly: "Ayda \(price), istediğin zaman iptal"
        case .lifetime: "Tek ödeme, abonelik değil"
        case .annual:
            if let text = YearlyPlanTexts.note(intro) { text }
            else if intro == .trial { "7 gün ücretsiz, sonra yılda \(price)" }
            else { "Yılda \(price), istediğin zaman iptal" }
        }
    }

    /// The button's words for the yearly plan with a free trial.
    public static let trialButton = "7 gün ücretsiz dene"
}
