import Foundation

/// What "Geri yükle" found. Only a real App Store purchase counts: the app's own free trial,
/// invite weeks (promotional grants) and offer-code periods do not.
public enum RestoreOutcome: Equatable, Sendable {
    case pro, plan, none

    public static let notFoundMessage = "Bu Apple Kimliği ile alınmış bir Pro bulunamadı."

    /// - storeProducts: active products bought through the App Store.
    /// - entitlementProduct: the App Store product behind an active Pro entitlement, if any.
    /// - offerCodeProducts: products whose current period came from an offer code.
    /// - planActive: the YDS plan is owned and running.
    public static func resolve(storeProducts: Set<String>, entitlementProduct: String? = nil,
                               offerCodeProducts: Set<String> = [], planActive: Bool) -> RestoreOutcome {
        var pro = storeProducts.intersection(ProEntitlement.allProductIDs)
        if let entitlementProduct { pro.insert(entitlementProduct) }
        if !pro.subtracting(offerCodeProducts).isEmpty { return .pro }
        return planActive ? .plan : .none
    }

    /// The toast after a restore. `error` is shown when the store did not answer.
    public func message(error: String? = nil) -> String {
        switch self {
        case .pro: "Pro geri yüklendi"
        case .plan: "Planın geri yüklendi"
        case .none: error ?? Self.notFoundMessage
        }
    }
}
