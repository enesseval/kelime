import Foundation

/// Source of "now" and of the calendar used to turn it into local days.
///
/// Everything that needs the current time takes an `AppClock`, so tests can cross midnight and
/// DST boundaries. (Named `AppClock` to stay clear of the standard library's `Clock` protocol.)
public struct AppClock: Sendable {
    private let nowProvider: @Sendable () -> Date
    private let calendarProvider: @Sendable () -> Calendar

    public init(now: @escaping @Sendable () -> Date, calendar: @escaping @Sendable () -> Calendar) {
        self.nowProvider = now
        self.calendarProvider = calendar
    }

    public var now: Date { nowProvider() }
    public var calendar: Calendar { calendarProvider() }
    public var today: LocalDate { LocalDate(now, calendar: calendar) }

    /// The device clock and its current calendar and time zone, re-read on every call, moved
    /// forward by the developer day offset (`DevClock`, always 0 in App Store builds). Every date
    /// rule of the app reads time from here, so skipping days moves all of them together.
    public static let system = AppClock(now: { DevClock.now() }, calendar: { Calendar.autoupdatingCurrent })

    /// A clock frozen at `date` in `timeZone`. For tests and previews.
    public static func fixed(_ date: Date, timeZone: TimeZone) -> AppClock {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        let calendar = gregorian
        return AppClock(now: { date }, calendar: { calendar })
    }
}

/// Geliştirici › Gün atlat: the app's day is the real day plus `dayOffset` days. Kept in
/// `UserDefaults`; only the developer section writes it, and the app clears it at launch when
/// developer tools are not available.
public enum DevClock {
    public static let key = "dev.dayOffset"

    public static var dayOffset: Int {
        get { UserDefaults.standard.integer(forKey: key) }
        set {
            if newValue == 0 { UserDefaults.standard.removeObject(forKey: key) } else { UserDefaults.standard.set(newValue, forKey: key) }
        }
    }

    /// The real time plus the offset, `days` calendar days ahead (same wall-clock time).
    public static func now(offset days: Int? = nil, real: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> Date {
        let days = days ?? dayOffset
        guard days != 0 else { return real }
        return calendar.date(byAdding: .day, value: days, to: real) ?? real.addingTimeInterval(Double(days) * 86_400)
    }
}
