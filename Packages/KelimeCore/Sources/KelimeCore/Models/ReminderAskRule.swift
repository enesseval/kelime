import Foundation

/// When our own reminder card is shown (docs/V1_4_PLAN.md §2): at the end of the first finished
/// round, then on study day 3 and on study day 7 if the learner said "Şimdi değil". At most 3
/// asks, never two on the same study day, and never once the system permission was denied.
public enum ReminderAskRule {
    public static let maxAsks = 3
    /// Study days needed for ask 1, 2 and 3.
    public static let studyDaysForAsk = [1, 3, 7]

    public static let title = "Yarın da hatırlatalım mı?"
    public static let body = "Günde bir bildirim: tekrar zamanı gelen kelimelerin ve serin. İstediğin zaman kapatırsın."
    public static let allowButton = "Hatırlat"
    public static let laterButton = "Şimdi değil"

    /// The number of the ask to show now (1, 2 or 3), or nil.
    /// - Parameters:
    ///   - asks: how many times the card was shown so far.
    ///   - studyDays: days with a finished study round, today included.
    ///   - lastAskStudyDays: the study-day count when the card was last shown.
    ///   - permissionAsked: iOS has already asked (granted or denied): nothing more to ask.
    public static func nextAsk(asks: Int, studyDays: Int, lastAskStudyDays: Int?, permissionAsked: Bool) -> Int? {
        guard !permissionAsked, asks < maxAsks, studyDays >= studyDaysForAsk[asks] else { return nil }
        if let lastAskStudyDays, studyDays <= lastAskStudyDays { return nil }
        return asks + 1
    }
}
