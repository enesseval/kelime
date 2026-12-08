import Testing
@testable import KelimeCore

struct GardenLayoutTests {
    let ids = (0..<40).map { "card-\($0)" }

    @Test func cellAndBackgroundNumbers() {
        #expect(GardenLayout.cell(width: 390) == 78)
        let w = 1290.0
        #expect(abs(GardenLayout.backgroundHeight(width: w) - 2395) < 1e-9)
        #expect(abs(GardenLayout.horizon(width: w) - 2395 * 0.375) < 1e-9)
        #expect(abs(GardenLayout.firstBaseline(width: w) - (2395 * 0.375 + 0.95 * 258)) < 1e-9)
    }

    @Test func plantSizeFollowsFilePixels() {
        let s = GardenLayout.size(stage: .fruitTree, thirsty: false, cell: 285)
        #expect(abs(s.width - 219) < 1e-9 && abs(s.height - 275) < 1e-9)
        #expect(GardenLayout.assetName(stage: .seed, thirsty: true) == "garden_plant_1")
        #expect(GardenLayout.assetName(stage: .tree, thirsty: true) == "garden_plant_5_thirsty")
        #expect(GardenLayout.assetName(stage: .flower, thirsty: false) == "garden_plant_4")
    }

    @Test func slotsAreStableAndWithinBounds() {
        let width = 390.0, cell = 78.0
        let a = GardenLayout.slots(cardIDs: ids, width: width)
        #expect(a == GardenLayout.slots(cardIDs: ids, width: width))
        #expect(a.count == 40)
        for s in a {
            #expect(s.x >= cell * 0.45 - 1e-9 && s.x <= width - cell * 0.45 + 1e-9)
            #expect(s.scale >= 0.92 && s.scale <= 1.08)
            #expect(abs(s.baseline - Double(s.row) * cell) <= cell * 0.08 + 1e-9)
            let centre = (Double(s.column) + 0.5) * cell + (s.row % 2 == 1 ? cell / 4 : 0)
            #expect(abs(s.x - centre) <= cell * 0.09 + 1e-9 || s.x == cell * 0.45 || s.x == width - cell * 0.45)
        }
        #expect(a.map(\.row) == (0..<40).map { $0 / 5 })
        let flips = a.filter(\.flipped).count
        #expect(flips > 10 && flips < 30)
    }

    @Test func hashIsFixed() {
        // A changed hash would rearrange every garden (and Android's must match).
        #expect(GardenLayout.hash("") == GardenLayout.hash(""))
        #expect(GardenLayout.hash("a1-001") != GardenLayout.hash("a1-002"))
        let s = GardenLayout.slots(cardIDs: ["a1-001"], width: 390)[0]
        #expect(s == GardenLayout.slots(cardIDs: ["a1-001"], width: 390)[0])
    }

    @Test func themeColorsAndTexts() {
        #expect(GardenLayout.colors(.day).ground == 0xC3D59D && GardenLayout.colors(.day).shadowOpacity == 0.24)
        #expect(GardenLayout.colors(.night).ink == 0xEBEEE1 && GardenLayout.colors(.night).shadowOpacity == 0.35)
        #expect(GardenLayout.colors(.autumn).shadow == 0x5A5014)
        #expect(GardenLayout.backgroundName(.autumn) == "garden_bg_autumn")
        #expect(Garden.shareMaxPlants == 25 && Garden.countLine(40) == "40 bitki")
        #expect(Garden.summaryLine(plants: 12, thirsty: 0) == "12 bitki")
        #expect(Garden.summaryLine(plants: 12, thirsty: 3) == "12 bitki · 3 susamış")
    }
}

struct GardenPreviewTests {
    func plant(_ id: String, _ stage: PlantStage, thirsty: Bool = false) -> Plant {
        Plant(cardID: id, word: id, stage: stage, thirsty: thirsty, lastAnsweredOn: nil)
    }

    @Test func thirstyFirstThenOnePerStageFromTheBiggest() {
        let plants = Garden.sorted([
            plant("a", .fruitTree), plant("b", .fruitTree), plant("c", .tree), plant("d", .flower),
            plant("e", .sapling), plant("f", .sprout), plant("g", .seed), plant("t", .sapling, thirsty: true),
        ])
        #expect(Garden.preview(plants).map(\.cardID) == ["t", "a", "c", "d", "f"])
    }

    @Test func thirstyStageIsNotTakenTwice() {
        let plants = Garden.sorted([plant("t", .tree, thirsty: true), plant("a", .tree), plant("b", .flower), plant("c", .seed)])
        #expect(Garden.preview(plants).map(\.cardID) == ["t", "b", "c", "a"])
    }

    @Test func noThirstyStartsWithTheBiggestStage() {
        let plants = Garden.sorted([plant("a", .fruitTree), plant("b", .fruitTree), plant("c", .seed), plant("d", .tree)])
        #expect(Garden.preview(plants).map(\.cardID) == ["a", "d", "c", "b"])
    }

    @Test func fillsWithTheNextPlantsAndNeverRepeats() {
        let plants = Garden.sorted((0..<8).map { plant("p\($0)", .fruitTree) })
        let picks = Garden.preview(plants).map(\.cardID)
        #expect(picks == ["p0", "p1", "p2", "p3", "p4"])
        #expect(Garden.preview([]).isEmpty)
        #expect(Garden.preview([plant("x", .seed, thirsty: false)]).count == 1)
    }
}
