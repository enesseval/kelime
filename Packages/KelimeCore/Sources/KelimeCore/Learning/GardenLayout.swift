import Foundation

/// Where one plant stands in the garden, in points relative to the top-left of the first row's
/// row-band (docs/V1_4_PLAN.md §5 "Bahçe görselleri").
public struct GardenSlot: Sendable, Equatable {
    public let cardID: String
    public let row: Int
    public let column: Int
    /// Horizontal centre of the plant.
    public let x: Double
    /// Baseline of the plant, measured from the first row's baseline (row 0 = about 0).
    public let baseline: Double
    /// 0.92...1.08, multiplies the file size.
    public let scale: Double
    public let flipped: Bool
}

/// The look of the garden as pure functions, so the same numbers can be ported to Android.
public enum GardenLayout {
    public static let columns = 5
    /// A plant file is drawn at `pixels × (cell / referenceCell)`.
    public static let referenceCell = 570.0
    /// Theme background image: 1290 × 2395 px, top 12% cropped, horizon at 37.5% of the image.
    public static let backgroundAspect = 2395.0 / 1290.0
    public static let backgroundCrop = 0.12
    public static let horizonFraction = 0.375
    /// The first row's baseline sits this many cells below the horizon.
    public static let firstRowBelowHorizon = 0.95
    public static let edgeInset = 0.45
    public static let shadowHeight = 0.13
    public static let dropHeight = 0.20

    /// Cell = screen width / 5.
    public static func cell(width: Double) -> Double { width / Double(columns) }

    /// Height of the cropped background image when it is fitted to `width`.
    public static func backgroundHeight(width: Double) -> Double { width * backgroundAspect * (1 - backgroundCrop) }

    /// Horizon from the top of the cropped image.
    public static func horizon(width: Double) -> Double { width * backgroundAspect * (horizonFraction - backgroundCrop) }

    /// First row's baseline from the top of the cropped image.
    public static func firstBaseline(width: Double) -> Double { horizon(width: width) + firstRowBelowHorizon * cell(width: width) }

    /// FNV-1a over UTF-8, then a splitmix64 finish. Not Swift's `hashValue` (changes every launch).
    public static func hash(_ cardID: String) -> UInt64 {
        var h: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in cardID.utf8 {
            h ^= UInt64(byte)
            h = h &* 0x0000_0100_0000_01b3
        }
        h ^= h >> 30; h = h &* 0xbf58_476d_1ce4_e5b9
        h ^= h >> 27; h = h &* 0x94d0_49bb_1331_11eb
        h ^= h >> 31
        return h
    }

    /// 0...1 from 16 bits of the hash starting at `shift`.
    private static func unit(_ h: UInt64, _ shift: UInt64) -> Double { Double((h >> shift) & 0xFFFF) / 65535 }

    /// Slots for `cardIDs` in order: row-major, 5 per row. Rows come out top to bottom, so drawing
    /// in array order puts the front row over the back row.
    public static func slots(cardIDs: [String], width: Double) -> [GardenSlot] {
        let cell = cell(width: width)
        return cardIDs.enumerated().map { index, id in
            let row = index / columns
            let column = index % columns
            let h = hash(id)
            let dx = (unit(h, 0) * 2 - 1) * cell * 0.09
            let dy = (unit(h, 16) * 2 - 1) * cell * 0.08
            let scale = 0.92 + 0.16 * unit(h, 32)
            let flipped = (h >> 48) & 1 == 1
            let rowShift = row % 2 == 1 ? cell / 4 : 0
            let raw = (Double(column) + 0.5) * cell + rowShift + dx
            let x = min(max(raw, cell * edgeInset), width - cell * edgeInset)
            return GardenSlot(cardID: id, row: row, column: column, x: x, baseline: Double(row) * cell + dy, scale: scale, flipped: flipped)
        }
    }

    public static func rowCount(plants: Int) -> Int { (plants + columns - 1) / columns }

    // MARK: Art

    public static func assetName(stage: PlantStage, thirsty: Bool) -> String {
        let n = stage.rawValue + 1
        return thirsty && stage != .seed ? "garden_plant_\(n)_thirsty" : "garden_plant_\(n)"
    }

    /// Pixel size of the plant files (design/bahce).
    public static func pixelSize(stage: PlantStage, thirsty: Bool) -> (width: Double, height: Double) {
        switch (stage, thirsty) {
        case (.seed, _): (283, 155)
        case (.sprout, false): (286, 247)
        case (.sprout, true): (286, 227)
        case (.sapling, false): (330, 421)
        case (.sapling, true): (330, 342)
        case (.flower, false): (316, 482)
        case (.flower, true): (324, 370)
        case (.tree, false): (394, 508)
        case (.tree, true): (377, 472)
        case (.fruitTree, false): (438, 550)
        case (.fruitTree, true): (412, 495)
        }
    }

    /// Drawn size of a plant in a garden of cell `cell`, with the slot's scale.
    public static func size(stage: PlantStage, thirsty: Bool, cell: Double, scale: Double = 1) -> (width: Double, height: Double) {
        let p = pixelSize(stage: stage, thirsty: thirsty)
        let k = cell / referenceCell * scale
        return (p.width * k, p.height * k)
    }

    // MARK: Themes

    /// Colours as 0xRRGGBB, with the shadow's opacity.
    public struct Colors: Sendable, Equatable {
        public let ground: UInt32
        public let ink: UInt32
        public let shadow: UInt32
        public let shadowOpacity: Double
    }

    public static func colors(_ theme: Garden.Theme) -> Colors {
        switch theme {
        case .day: Colors(ground: 0xC3D59D, ink: 0x233C2D, shadow: 0x28461E, shadowOpacity: 0.24)
        case .night: Colors(ground: 0x415847, ink: 0xEBEEE1, shadow: 0x050F14, shadowOpacity: 0.35)
        case .autumn: Colors(ground: 0xCEBB73, ink: 0x503723, shadow: 0x5A5014, shadowOpacity: 0.24)
        }
    }

    public static func backgroundName(_ theme: Garden.Theme) -> String { "garden_bg_\(theme.rawValue)" }
    public static let dropColor: UInt32 = 0x4AA3DF
}

extension Garden {
    /// The share image draws at most 5 rows of 5.
    public static let shareMaxPlants = 25

    /// The share image's headline.
    public static func countLine(_ plants: Int) -> String { "\(plants) bitki" }

    /// "N bitki", and "· M susamış" only when M > 0.
    public static func summaryLine(plants: Int, thirsty: Int) -> String {
        thirsty > 0 ? "\(plants) bitki · \(thirsty) susamış" : "\(plants) bitki"
    }
}
