import Foundation

/// The 1.5 Pro page's words (docs/V1_5_PLAN.md §5 and §8). `german` is the number of German words
/// in the build; 0 means there is no German, and the headline and reason are the ones from before.
public enum PaywallText {
    public enum Plan: Sendable, CaseIterable { case monthly, annual, lifetime }

    public static let germanHeadline = "Telefonuna baktıkça öğren"
    public static let germanSubtitle = "İngilizce ücretsiz. Pro ile Almanca da açılır."
    public static let onlyGermanSubtitle = "İlk 100 kelime ücretsiz. Pro ile hepsi açılır."
    /// The `german` reason in a build without German words.
    public static let germanMissingSubtitle = "Almanca kelimelerin tamamı Pro ile açılır."

    /// The triggers that speak of the app as a whole.
    private static func isGeneral(_ trigger: PaywallTrigger) -> Bool {
        [.base, .moment, .german].contains(trigger)
    }

    public static func headline(_ trigger: PaywallTrigger, german: Int, deck: DeckID? = nil) -> String {
        german > 0 && isGeneral(trigger) ? germanHeadline : trigger.headline(deck: deck)
    }

    /// The German reason line, or nil for the trigger's own one.
    public static func germanReason(_ trigger: PaywallTrigger, german: Int, learning: LearningLanguage) -> String? {
        if german == 0 { return trigger == .german ? germanMissingSubtitle : nil }
        guard isGeneral(trigger) else { return nil }
        return learning == .de ? onlyGermanSubtitle : germanSubtitle
    }

    /// Three lines; the feature the page opened for goes first, at most four.
    public static func bullets(_ trigger: PaywallTrigger, german: Int, learning: LearningLanguage) -> [String] {
        let daily = "Günde 24'e kadar yeni kelime"
        let garden = "Gece ve Sonbahar bahçe temaları"
        if learning == .de && german > 0 {
            let all = ["Almanca \(german) kelimenin tamamı", daily, "Bulmaca arşivinin tamamı"]
            return switch trigger {
            case .garden: [garden] + all
            case .rotation: [daily] + all.filter { $0 != daily }
            case .archive: [all[2], all[0], all[1]]
            case .mistakes: ["Zorlandığın kelimelerin hepsini tekrar et"] + all
            default: all
            }
        }
        let words = german > 0 ? "Almanca \(german) kelime (ilk 100 ücretsiz)" : nil
        let unlimited = "Sınırsız kendi listen ve bulmaca arşivi"
        let basic = [words, daily, unlimited].compactMap { $0 }
        let first: String? = switch trigger {
        case .german: words
        case .rotation: daily
        case .lists, .archive: unlimited
        case .share: "Listeni linkle paylaş"
        case .discover: "Keşfet'ten hazır listeler"
        case .personalPuzzle: "Sana özel bulmaca"
        case .examPlan, .ydsplan: "Sınav planı: güne göre kelime hedefi"
        case .garden: garden
        case .mistakes: "Zorlandığın kelimelerin hepsini tekrar et"
        case .base, .moment, .trialEnded, .newyear, .afterExam: nil
        }
        guard let first else { return basic }
        return Array(([first] + basic.filter { $0 != first }).prefix(4))
    }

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
