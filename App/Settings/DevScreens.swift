import Foundation
import KelimeCore

/// `-devscreen NAME` (DevTools only): opens one screen on launch so it can be looked at in a
/// simulator: `campaign` (Bugün banner with sample metadata), `ydsplan` (the plan sheet), `goal`
/// (onboarding goal page with YDS), `mistakes` (Bugün with the Zorlandığın kelimeler card).
enum DevScreen {
    static var requested: String? {
        DevTools.isAvailable ? UserDefaults.standard.string(forKey: "devscreen") : nil
    }
}

extension AppModel {
    func devOpenRequestedScreen() async {
        guard let name = DevScreen.requested else { return }
        switch name {
        case "campaign":
            purchases.devCampaignPreview = true
            dataVersion += 1
        case "ydsplan":
            router.ydsPlan = AppRouter.YDSPlanRequest(source: "today")
        case "mistakes":
            let ids = await read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 5") } ?? []
            for id in ids { await record(.answered(correct: false), cardID: id, source: .quickReview) }
            dataVersion += 1
        default:
            break
        }
    }
}
