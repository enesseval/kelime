import Testing
@testable import KelimeCore

struct RestoreOutcomeTests {
    @Test func storePurchasesAreRestored() {
        for id in ProEntitlement.allProductIDs {
            #expect(RestoreOutcome.resolve(storeProducts: [id], planActive: false) == .pro)
        }
        #expect(RestoreOutcome.resolve(storeProducts: [], entitlementProduct: "pro.other", planActive: false) == .pro)
    }

    @Test func trialInviteAndOfferCodeDoNotCount() {
        // The app trial and invite weeks bring no App Store product.
        #expect(RestoreOutcome.resolve(storeProducts: [], planActive: false) == .none)
        #expect(RestoreOutcome.resolve(storeProducts: ["pro.monthly"], entitlementProduct: "pro.monthly",
                                       offerCodeProducts: ["pro.monthly"], planActive: false) == .none)
        #expect(RestoreOutcome.resolve(storeProducts: ["pro.monthly", "pro.lifetime"],
                                       offerCodeProducts: ["pro.monthly"], planActive: false) == .pro)
    }

    @Test func planAlone() {
        #expect(RestoreOutcome.resolve(storeProducts: [YDSPlan.productID], planActive: true) == .plan)
        #expect(RestoreOutcome.resolve(storeProducts: ["pro.yearly", YDSPlan.productID], planActive: true) == .pro)
    }

    @Test func messages() {
        #expect(RestoreOutcome.pro.message() == "Pro geri yüklendi")
        #expect(RestoreOutcome.plan.message() == "Planın geri yüklendi")
        #expect(RestoreOutcome.none.message() == "Bu Apple Kimliği ile alınmış bir Pro bulunamadı.")
        #expect(RestoreOutcome.none.message(error: "Geri yükleme tamamlanamadı") == "Geri yükleme tamamlanamadı")
    }
}
