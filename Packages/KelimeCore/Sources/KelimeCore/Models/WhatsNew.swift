import Foundation
import GRDB

/// The "Yenilikler" screen, shown once to someone who finished onboarding in an earlier version. Since
/// 1.5 that is one page about the new languages (docs/V1_5_PLAN.md §4 and §9); the three 1.4.0 pages
/// (docs/V1_4_PLAN.md §10) stay for Geliştirici only.
public enum WhatsNew {
    public static let version = "1.5"
    /// The language page never comes after this day.
    public static let lastDay = LocalDate(year: 2027, month: 2, day: 28)
    public static let pageCount = 3

    /// Due when the learner finished onboarding before this version (nothing or an earlier version
    /// recorded, since a new install records it when onboarding ends), the last day has not passed, and nothing else claims the screen: a pending
    /// end-of-trial summary goes first, and a link / widget / notification launch or any other
    /// full-screen page waits for the next normal launch.
    public static func isDue(
        onboardingDone: Bool,
        seen: String?,
        today: LocalDate,
        trialSummaryPending: Bool,
        otherScreenUp: Bool,
        openedByLink: Bool
    ) -> Bool {
        onboardingDone && seen != version && today <= lastDay && !trialSummaryPending && !otherScreenUp && !openedByLink
    }

    public static func isDue(db: Database, today: LocalDate, trialSummaryPending: Bool, otherScreenUp: Bool, openedByLink: Bool) throws -> Bool {
        // A build without another language has nothing to announce.
        guard try !LanguageDeck.available(db: db).isEmpty else { return false }
        return isDue(
            onboardingDone: try Settings.bool(.onboardingDone, in: db),
            seen: try Settings.string(.whatsNewSeen, in: db), today: today,
            trialSummaryPending: trialSummaryPending, otherScreenUp: otherScreenUp, openedByLink: openedByLink)
    }

    /// Written as the screen opens: closing half-way does not bring it back.
    public static func markSeen(db: Database) throws {
        try Settings.set(.whatsNewSeen, version, in: db)
    }

    public struct Page: Equatable, Sendable {
        public var title: String
        public var body: String
        public var button: String
    }

    /// Page 1 (index 0) depends on the number of plants in the garden.
    public static func page(_ index: Int, plants: Int) -> Page {
        switch index {
        case 0:
            switch plants {
            case 0: Page(title: "Her kelime bir bitki", body: "Çalıştığın kelimeler bahçende büyür. İlk tohumun için bir kelime çalışman yeter.", button: "Devam")
            case 1: Page(title: "Artık bir bahçen var", body: "Bugüne kadar çalıştığın kelime ilk bitkin oldu.", button: "Devam")
            default: Page(title: "Artık bir bahçen var", body: "Bugüne kadar çalıştığın \(plants) kelimenin her biri bir bitki oldu.", button: "Devam")
            }
        case 1:
            Page(title: "Susayan bitkini sula", body: "Tekrar zamanı gelen kelime susar. Kısa bir Hızlı Tekrar onu canlandırır; doğru bildikçe tohumdan meyveli ağaca büyür.", button: "Devam")
        default:
            Page(title: "Oyunlar da yenilendi", body: "Kelime Avı'nda kelimeler artık çapraz da saklanıyor, ipucu harf harf açılıyor. Bulmaca ve oyunlarda aynı kelimeler daha az tekrar ediyor.", button: "Bahçeme git")
        }
    }

    // MARK: The language page

    /// The one page about the new languages, written from the registry.
    public struct Announcement: Equatable, Sendable {
        public var title: String
        public var body: String
        public var open: String
        public var later = "Sonra"
        /// With several languages the button leads to Profil's language switches, with one to its page.
        public var opensSettings: Bool
    }

    public static func announcement(_ languages: [LanguageCount]) -> Announcement? {
        guard let first = languages.first else { return nil }
        if languages.count == 1 {
            let language = first.language
            return Announcement(
                title: "\(language.name) geldi",
                body: "Kilit ekranında artık \(language.name) kelimeler de görebilirsin. İlk \(first.free) kelime ücretsiz.",
                open: "\(language.dative) bak", opensSettings: false)
        }
        return Announcement(
            title: "Yeni diller geldi",
            body: "\(languages.map(\.language.name).joined(separator: ", "))\nHer birinde ilk \(languages.map(\.free).min() ?? first.free) kelime ücretsiz.",
            open: "Dil seç", opensSettings: true)
    }
}
