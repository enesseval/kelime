import Foundation

/// The light winter theme (docs/SYNC.md, 1.4.4 ekleri, madde 6).
public enum WinterTheme {
    /// 1 December to 28 February by the device's date; 29 February is already outside.
    public static func isSeason(_ day: LocalDate) -> Bool {
        day.month == 12 || day.month == 1 || (day.month == 2 && day.day <= 28)
    }

    /// Snowfall, snowy cards and the switch's position. Without a choice (`nil`) the theme follows the
    /// phone: on for a dark phone, off for a light one. Never on while taking store screenshots.
    public static func isOn(today: LocalDate, choice: Bool?, systemDark: Bool, storeShots: Bool = false) -> Bool {
        !storeShots && isSeason(today) && (choice ?? systemDark)
    }

    /// The app is drawn dark although the phone may be light: only when the learner switched the theme
    /// on, and only in season.
    public static func forcesDark(today: LocalDate, choice: Bool?, storeShots: Bool = false) -> Bool {
        !storeShots && isSeason(today) && choice == true
    }

    /// The one-time "Kış teması geldi" card on Bugün, for a light phone with no choice made. It never
    /// comes on a day of the widget reminder, which goes first.
    public static func offerDue(today: LocalDate, choice: Bool?, systemDark: Bool, closed: Bool,
                                widgetReminderToday: Bool, storeShots: Bool = false) -> Bool {
        !storeShots && isSeason(today) && choice == nil && !systemDark && !closed && !widgetReminderToday
    }

    public static let toggleTitle = "Kış teması"
    public static let toggleSubtitle = "Karlı kartlar ve kar yağışı. Açıkken uygulama koyu görünür."
    public static let offerTitle = "Kış teması geldi"
    public static let offerText = "Kartlara kar yağsın mı? Açınca uygulama koyu görünür, Profil'den kapatabilirsin."
    public static let offerButton = "Aç"
}

/// The snow lying along one edge, as columns a finger can brush away (madde 5). Pure and
/// time-based: nothing has to run while nobody touches it.
public struct SnowStrip: Equatable, Sendable {
    /// Refilling starts this long after the last brush and takes this long.
    public static let regrowDelay = 3.0
    public static let regrowDuration = 20.0
    /// When this share of the strip is brushed away, the rest slides off too.
    public static let shedShare = 0.6

    public let count: Int
    /// How full each column was at the last brush (1 = as much as it ever had).
    private var base: [Double]
    private var lastBrush: TimeInterval?

    public init(count: Int) {
        self.count = max(count, 0)
        base = Array(repeating: 1, count: max(count, 0))
    }

    /// 0...1 per column. Without animation (Reduce Motion) the snow is back at once after the delay.
    public func coverage(at now: TimeInterval, animated: Bool = true) -> [Double] {
        guard let lastBrush else { return base }
        let waited = now - lastBrush - Self.regrowDelay
        guard waited >= 0 else { return base }
        let grown = animated ? waited / Self.regrowDuration : 1
        return base.map { min(1, $0 + grown) }
    }

    /// Brushes `columns` away. Returns the columns that had snow, for the falling flakes; a brush
    /// over bare columns changes nothing.
    @discardableResult
    public mutating func brush(_ columns: [Int], at now: TimeInterval, animated: Bool = true) -> [Int] {
        var next = coverage(at: now, animated: animated)
        var fell = columns.filter { next.indices.contains($0) && next[$0] > 0.05 }
        guard !fell.isEmpty else { return [] }
        for i in fell { next[i] = 0 }
        if Double(next.filter { $0 < 0.5 }.count) >= Self.shedShare * Double(count) {
            fell += next.indices.filter { next[$0] > 0.05 }
            next = Array(repeating: 0, count: count)
        }
        base = next
        lastBrush = now
        return fell
    }

    /// When everything is back; nil when nothing is missing.
    public func fullTime(animated: Bool = true) -> TimeInterval? {
        guard let lastBrush, let lowest = base.min(), lowest < 1 else { return nil }
        return lastBrush + Self.regrowDelay + (animated ? (1 - lowest) * Self.regrowDuration : 0)
    }

    public func isFull(at now: TimeInterval, animated: Bool = true) -> Bool {
        fullTime(animated: animated).map { now >= $0 - 0.001 } ?? true
    }
}

public enum SnowShape {
    /// Thickness per column, 0...1 of the way from the thinnest to the thickest snow, the same for the
    /// same `id` every time and different from card to card.
    public static func profile(id: String, count: Int) -> [Double] {
        let h = GardenLayout.hash(id)
        func unit(_ shift: UInt64) -> Double { Double((h >> shift) & 0xFFFF) / 65535 }
        let phase1 = unit(0) * 2 * .pi, phase2 = unit(16) * 2 * .pi
        let step1 = 0.22 + unit(32) * 0.2, step2 = 0.6 + unit(48) * 0.3
        let level = 0.35 + unit(8) * 0.3
        return (0..<max(count, 0)).map { i in
            let wave = 0.28 * sin(Double(i) * step1 + phase1) + 0.14 * sin(Double(i) * step2 + phase2)
            return min(max(level + wave, 0), 1)
        }
    }

    /// Points above the card's top edge for a profile value.
    public static func rise(_ value: Double, from thinnest: Double, to thickest: Double) -> Double {
        thinnest + (thickest - thinnest) * min(max(value, 0), 1)
    }
}

/// Which touches sweep: only a drag that starts sideways. Taps and vertical drags are left to
/// the card and the page.
public enum SnowSweep {
    /// The finger's radius.
    public static let radius = 22.0
    /// Touches this close to the screen's left edge belong to the back swipe.
    public static let backSwipeEdge = 24.0
    public static let hapticsPerSecond = 6.0

    public static func starts(dx: Double, dy: Double) -> Bool { abs(dx) > abs(dy) }

    /// The columns of a strip of `count` columns `width` points apart that a finger at `x` covers.
    public static func columns(x: Double, width: Double, count: Int) -> [Int] {
        guard width > 0, count > 0 else { return [] }
        return (0..<count).filter { abs((Double($0) + 0.5) * width - x) <= radius }
    }
}
