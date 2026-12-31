import KelimeCore
import SwiftUI

/// The free game rounds (`GameQuota`, docs/V1_5_PLAN.md §11) as the screens see them.
extension AppModel {
    /// This install is under the limit and not Pro: texts say "Günde 2 oyun". False when unreadable.
    var gamesLimited: Bool {
        !isPro && ((try? database?.reader.read { db in try GameQuota.isLimited(db: db) }) ?? false)
    }

    /// The day's free rounds are used up: a game does not start. False when unreadable.
    var gamesLocked: Bool {
        let today = clock.today, isPro = isPro
        return ((try? database?.reader.read { db in try GameQuota.left(today: today, isPro: isPro, db: db) }) ?? nil) == 0
    }

    /// Counts a finished round. Written at once, so "Tekrar oyna" right after sees it.
    func finishGameRound() {
        let today = clock.today, isPro = isPro
        let reached = (try? database?.writer.write { db in try GameQuota.finishRound(today: today, isPro: isPro, db: db) }) ?? false
        if reached { Analytics.signal("game.limitReached") }
    }
}

extension View {
    /// The Pro page over a game's result screen, so the round can go on once Pro is bought.
    func gamesPaywall(_ request: Binding<AppRouter.PaywallRequest?>, model: AppModel) -> some View {
        paywallPresentation(item: request) { request in
            WidgetPaywall(request: request).trackPaywall(request.trigger).environment(model)
        }
    }
}
