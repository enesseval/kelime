import Foundation

/// Why the paywall opened. The headline adapts to it; the paywall never opens on first launch.
public enum PaywallTrigger: String, Sendable, CaseIterable, Identifiable {
    case base
    case lists
    case share
    case rotation
    case personalPuzzle
    case archive
    case examPlan
    case discover
    /// Not a locked feature: offered once the learner has studied on a few days and liked it.
    case moment
    /// The one-time offer on the third day (also where a trial still running from 1.4 ends).
    case day3
    /// A Pro garden theme (Gece, Sonbahar).
    case garden
    /// Yanlışlarım beyond the free 10 words.
    case mistakes
    /// The year-end campaign (banner, notification).
    case newyear
    /// "Tüm Pro özelliklerini gör" on the YDS plan page.
    case ydsplan
    /// The card after the exam, for a plan owner without Pro.
    case afterExam
    /// A locked word of another language, or "Pro'ya bak" on its page.
    case language
    /// The day's free game rounds are used up (docs/V1_5_PLAN.md §11).
    case games

    public var id: String { rawValue }

    public func headline(deck: DeckID? = nil) -> String {
        switch self {
        case .base: "Kilit Kelime Pro"
        case .lists: "Sınırsız kendi listen"
        case .share: "Listeni paylaş"
        case .rotation: "Daha sık yeni kelime"
        case .personalPuzzle: "Sana özel bulmaca"
        case .archive: "Bulmaca arşivi"
        case .examPlan: "Sınav planı"
        case .discover: "Keşfet'ten hazır listeler"
        case .moment: "Güzel gidiyorsun"
        case .day3: "Kilit Kelime Pro"
        case .garden: "Bahçe temaları"
        case .mistakes: "Zorlandığın kelimelerin hepsi"
        case .newyear: "Yılbaşına özel"
        case .language: "Telefonuna baktıkça öğren"
        case .games: "Oynamaya devam et"
        case .ydsplan, .afterExam: Self.base.headline(deck: deck)
        }
    }
}
