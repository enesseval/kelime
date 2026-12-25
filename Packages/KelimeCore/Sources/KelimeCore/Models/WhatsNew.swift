import Foundation
import GRDB

/// The "Yenilikler" screen, shown once to someone who finished onboarding in an earlier version. Since
/// 1.4.4 that is the one-page "Kar yağdı" (docs/SYNC.md, 1.4.4 ekleri, madde 7); the three 1.4.0 pages
/// (docs/V1_4_PLAN.md §10) stay for Geliştirici only.
public enum WhatsNew {
    public static let version = "1.4.4"
    /// "Kar yağdı" never comes after this day.
    public static let lastDay = LocalDate(year: 2027, month: 2, day: 28)
    public static let pageCount = 3

    /// Due when the learner finished onboarding before this version (nothing or an earlier version
    /// recorded, since a new install records it when onboarding ends), the winter is not over, and nothing else claims the screen: a pending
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
        isDue(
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

    // MARK: "Kar yağdı" texts

    public static let winterTitle = "Kar yağdı"
    public static let winterText = "Kartların üstünde kar birikti. Parmağınla süpür, biraz bekle, yine yağar."
    public static let sampleWord = "snowflake"
    public static let sampleMeaning = "kar tanesi"
    public static let winterContinue = "Devam"
    public static let winterTurnOn = "Kış temasını aç"
    public static let winterLater = "Şimdi değil"
    public static let winterNote = "Açınca uygulama koyu görünür. Profil'den kapatabilirsin."
}
