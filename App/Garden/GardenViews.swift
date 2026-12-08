import KelimeCore
import KelimeUI
import SwiftUI

/// What the main screen's card and the garden screen show, read in one go.
struct GardenData: Sendable {
    var plants: [Plant] = []
    var thirsty: Int { plants.filter(\.thirsty).count }
}

/// Sky and ground colours of a garden theme. Themes change nothing else.
struct GardenPalette {
    let skyTop: Color
    let skyBottom: Color
    let ground: Color
    let groundEdge: Color
    let soil: Color
    let ink: Color
    let ink2: Color
    let cardFill: Color
    let isDark: Bool

    private static func hex(_ value: UInt32) -> Color {
        Color(red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }

    static func palette(_ theme: Garden.Theme) -> GardenPalette {
        switch theme {
        case .day:
            GardenPalette(skyTop: hex(0xCFE3F5), skyBottom: hex(0xF4EEDD), ground: hex(0xE8DFC4), groundEdge: hex(0xD6CBA6),
                          soil: hex(0x8B6B4E), ink: hex(0x1B1916), ink2: hex(0x5F584D), cardFill: .white.opacity(0.55), isDark: false)
        case .night:
            GardenPalette(skyTop: hex(0x0E1530), skyBottom: hex(0x2A3560), ground: hex(0x26304F), groundEdge: hex(0x1B2340),
                          soil: hex(0x4B3B34), ink: hex(0xF2EEE7), ink2: hex(0xB4B9D0), cardFill: .white.opacity(0.08), isDark: true)
        case .autumn:
            GardenPalette(skyTop: hex(0xF6D9B0), skyBottom: hex(0xFBEBD0), ground: hex(0xE7C896), groundEdge: hex(0xD2AE74),
                          soil: hex(0x7B5638), ink: hex(0x2A1D12), ink2: hex(0x74583A), cardFill: .white.opacity(0.5), isDark: false)
        }
    }
}

/// The sky, a few stars at night, and a soft hill.
struct GardenBackdrop: View {
    let theme: Garden.Theme

    var body: some View {
        let p = GardenPalette.palette(theme)
        ZStack {
            LinearGradient(colors: [p.skyTop, p.skyBottom], startPoint: .top, endPoint: .bottom)
            Canvas { context, size in
                switch theme {
                case .night:
                    for i in 0..<28 {
                        let x = CGFloat((i * 97) % 100) / 100 * size.width
                        let y = CGFloat((i * 53) % 55) / 100 * size.height
                        let r: CGFloat = i % 5 == 0 ? 1.8 : 1.1
                        context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: r * 2, height: r * 2)), with: .color(.white.opacity(0.55)))
                    }
                    context.fill(Path(ellipseIn: CGRect(x: size.width * 0.78, y: size.height * 0.07, width: 38, height: 38)), with: .color(Color(red: 0.97, green: 0.94, blue: 0.82)))
                case .day:
                    context.fill(Path(ellipseIn: CGRect(x: size.width * 0.76, y: size.height * 0.06, width: 46, height: 46)), with: .color(Color(red: 1, green: 0.93, blue: 0.7).opacity(0.9)))
                    for (x, y, w) in [(0.12, 0.1, 90.0), (0.45, 0.17, 70.0)] {
                        context.fill(Path(roundedRect: CGRect(x: size.width * x, y: size.height * y, width: w, height: 18), cornerRadius: 9), with: .color(.white.opacity(0.7)))
                    }
                case .autumn:
                    context.fill(Path(ellipseIn: CGRect(x: size.width * 0.74, y: size.height * 0.07, width: 50, height: 50)), with: .color(Color(red: 1, green: 0.8, blue: 0.5).opacity(0.85)))
                    for i in 0..<9 {
                        let x = CGFloat((i * 71) % 100) / 100 * size.width
                        let y = CGFloat((i * 37) % 45 + 8) / 100 * size.height
                        var leaf = context
                        leaf.translateBy(x: x, y: y)
                        leaf.rotate(by: .degrees(Double(i * 40)))
                        leaf.fill(Path(ellipseIn: CGRect(x: -5, y: -2.5, width: 10, height: 5)), with: .color(Color(red: 0.84, green: 0.45, blue: 0.2).opacity(0.7)))
                    }
                }
            }
        }
        .ignoresSafeArea()
    }
}

// MARK: - Main screen card

/// "Bahçen" on Bugün, below the word of the day: the counts and the five biggest plants.
struct GardenCard: View {
    let plants: [Plant]
    @AppStorage("garden.theme") private var themeName = Garden.Theme.day.rawValue
    @Environment(AppModel.self) private var model

    var body: some View {
        let thirsty = plants.filter(\.thirsty).count
        let theme = Garden.effectiveTheme(Garden.Theme(rawValue: themeName) ?? .day, isPro: model.isPro)
        let p = GardenPalette.palette(theme)
        NavigationLink(value: Route.garden) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Bahçen")
                        .font(KelimeFont.ui(13, weight: .bold, relativeTo: .footnote))
                        .tracking(0.8)
                        .foregroundStyle(p.ink2)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(p.ink2)
                }
                Text(plants.isEmpty ? Garden.emptyLine : Garden.summaryLine(plants: plants.count, thirsty: thirsty))
                    .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(p.ink)
                    .multilineTextAlignment(.leading)
                HStack(alignment: .bottom, spacing: 0) {
                    let shown = plants.isEmpty ? [] : Garden.preview(plants)
                    ForEach(shown) { plant in
                        PlantView(plant: plant, soil: p.soil).frame(maxWidth: .infinity).aspectRatio(1, contentMode: .fit)
                    }
                    if shown.count < Garden.previewCount {
                        ForEach(0..<(Garden.previewCount - shown.count), id: \.self) { _ in
                            Circle().fill(p.ink2.opacity(0.1)).frame(width: 16, height: 16).frame(maxWidth: .infinity)
                        }
                    }
                }
                .frame(height: 64)
            }
            .padding(16)
            .background {
                ZStack(alignment: .bottom) {
                    LinearGradient(colors: [p.skyTop, p.skyBottom], startPoint: .top, endPoint: .bottom)
                    Rectangle().fill(p.ground).frame(height: 14)
                }
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Palette.line))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bahçen. " + Garden.summaryLine(plants: plants.count, thirsty: thirsty))
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Garden screen

struct GardenView: View {
    @Environment(AppModel.self) private var model
    @State private var data: GardenData?
    @State private var sharing = false
    @AppStorage("garden.theme") private var themeName = Garden.Theme.day.rawValue

    private var theme: Garden.Theme { Garden.effectiveTheme(Garden.Theme(rawValue: themeName) ?? .day, isPro: model.isPro) }
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 2), count: 5)

    var body: some View {
        let p = GardenPalette.palette(theme)
        let plants = data?.plants ?? []
        let thirsty = data?.thirsty ?? 0
        ZStack {
            GardenBackdrop(theme: theme)
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header(p, plants: plants, thirsty: thirsty)
                    themePicker(p)
                    if data != nil && plants.isEmpty {
                        emptyState(p)
                    } else {
                        bed(p, plants: plants)
                    }
                    if !plants.isEmpty {
                        Button { sharing = true } label: {
                            Label(Garden.shareButton, systemImage: "square.and.arrow.up")
                                .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                                .foregroundStyle(p.ink)
                                .frame(maxWidth: .infinity, minHeight: 46)
                                .background(p.cardFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 110)
                .readableWidth(700)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { if !plants.isEmpty { waterBar(p, thirsty: thirsty) } }
        .navigationTitle("Bahçen")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbarColorScheme(p.isDark ? .dark : .light, for: .navigationBar)
        .task(id: model.dataVersion) {
            let today = model.clock.today
            let loaded = await model.read { db in try Garden.plants(db: db, today: today) } ?? []
            data = GardenData(plants: loaded)
        }
        .task { Analytics.send(.gardenOpened) }
        .sheet(isPresented: $sharing) {
            GardenShareSheet(plants: plants, theme: theme)
        }
    }

    private func header(_ p: GardenPalette, plants: [Plant], thirsty: Int) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Garden.summaryLine(plants: plants.count, thirsty: thirsty))
                .font(KelimeFont.english(30, relativeTo: .title))
                .foregroundStyle(p.ink)
                .contentTransition(.numericText())
            if !plants.isEmpty {
                let counts = Garden.stageCounts(plants)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(PlantStage.allCases, id: \.self) { stage in
                            HStack(spacing: 4) {
                                Text(stage.title).font(KelimeFont.ui(12, weight: .medium, relativeTo: .caption))
                                Text("\(counts[stage] ?? 0)").font(KelimeFont.ui(12, weight: .bold, relativeTo: .caption)).monospacedDigit()
                            }
                            .foregroundStyle(p.ink)
                            .padding(.vertical, 6).padding(.horizontal, 10)
                            .background(p.cardFill, in: Capsule())
                        }
                    }
                }
            }
        }
    }

    private func themePicker(_ p: GardenPalette) -> some View {
        HStack(spacing: 8) {
            ForEach(Garden.Theme.allCases) { option in
                let selected = option == theme
                Button {
                    if option.isPro && !model.isPro { model.router.showPaywall(.garden) } else { themeName = option.rawValue }
                } label: {
                    HStack(spacing: 4) {
                        Text(option.title)
                        if option.isPro && !model.isPro { Image(systemName: "lock.fill").font(.system(size: 10)) }
                    }
                    .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(selected ? Palette.onAccent : p.ink)
                    .padding(.vertical, 7).padding(.horizontal, 14)
                    .background(selected ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(p.cardFill), in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func bed(_ p: GardenPalette, plants: [Plant]) -> some View {
        LazyVGrid(columns: columns, spacing: 2) {
            ForEach(plants) { plant in
                Button { model.router.openWord(plant.cardID) } label: {
                    PlantView(plant: plant, soil: p.soil)
                        .aspectRatio(1, contentMode: .fit)
                        .padding(2)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .fill(LinearGradient(colors: [p.ground, p.groundEdge], startPoint: .top, endPoint: .bottom))
        )
        .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(p.ink.opacity(0.08)))
        .animation(.easeInOut(duration: 0.4), value: plants.map(\.cardID))
    }

    private func emptyState(_ p: GardenPalette) -> some View {
        VStack(spacing: 18) {
            PlantView(plant: Plant(cardID: "empty", word: "", stage: .seed, thirsty: false, tint: .a1, variant: 0, lastAnsweredOn: nil), soil: p.soil)
                .frame(width: 130, height: 130)
            Text(Garden.emptyLine)
                .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                .foregroundStyle(p.ink)
            Button(Garden.emptyButton) { model.router.startQuickReview() }
                .buttonStyle(PrimaryButtonStyle(height: 50))
                .frame(maxWidth: 260)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .background(p.cardFill, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func waterBar(_ p: GardenPalette, thirsty: Int) -> some View {
        VStack {
            if thirsty > 0 {
                Button {
                    model.router.startWatering()
                } label: {
                    Label(Garden.waterButton(thirsty), systemImage: "drop.fill")
                }
                .buttonStyle(PrimaryButtonStyle(height: 54))
            } else {
                Text(Garden.allWatered)
                    .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(p.ink)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(p.cardFill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .readableWidth(700)
        .background(LinearGradient(colors: [p.skyBottom.opacity(0), p.skyBottom.opacity(0.96), p.skyBottom], startPoint: .top, endPoint: .center).ignoresSafeArea())
    }
}

// MARK: - Share

/// 9:16 share image (360 × 640 pt, rendered at 3× = 1080 × 1920): the garden, "N bitki" and the app name.
struct GardenShareCard: View {
    let plants: [Plant]
    let theme: Garden.Theme

    var body: some View {
        let p = GardenPalette.palette(theme)
        let shown = Array(plants.sorted { a, b in a.stage != b.stage ? a.stage > b.stage : a.cardID < b.cardID }.prefix(48))
        ZStack {
            GardenBackdrop(theme: theme)
            VStack(spacing: 0) {
                VStack(spacing: 6) {
                    Text("\(plants.count)")
                        .font(KelimeFont.english(88))
                        .tracking(-2)
                    Text("bitki")
                        .font(KelimeFont.english(26, italic: true))
                }
                .foregroundStyle(p.ink)
                .padding(.top, 70)
                Spacer(minLength: 0)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 6), spacing: 0) {
                    ForEach(shown) { plant in PlantView(plant: plant, soil: p.soil).aspectRatio(1, contentMode: .fit) }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(p.ground))
                .padding(.horizontal, 16)
                Spacer(minLength: 0)
                Text(AppDisplayName.value)
                    .font(KelimeFont.ui(14, weight: .semibold))
                    .foregroundStyle(p.ink2)
                    .padding(.bottom, 34)
            }
        }
        .frame(width: 360, height: 640)
        .clipped()
        .environment(\.colorScheme, p.isDark ? .dark : .light)
    }
}

struct GardenShareSheet: View {
    let plants: [Plant]
    let theme: Garden.Theme
    @Environment(\.dismiss) private var dismiss
    @State private var image: Image?

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                GardenShareCard(plants: plants, theme: theme)
                    .scaleEffect(0.78)
                    .frame(width: 360 * 0.78, height: 640 * 0.78)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
                if let image {
                    ShareLink(item: image, preview: SharePreview("Bahçem", image: image)) {
                        Label("Paylaş", systemImage: "square.and.arrow.up")
                            .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .headline))
                            .foregroundStyle(Palette.onAccent)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .simultaneousGesture(TapGesture().onEnded {
                        Analytics.signal("share.card", ["kind": "Bahçe"])
                        Analytics.send(.gardenShared)
                    })
                    .padding(.horizontal, 20)
                }
                Spacer(minLength: 0)
            }
            .padding(.top, 8)
            .screenBackground()
            .navigationTitle(Garden.shareButton)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { Button("Kapat") { dismiss() } } }
            .task {
                try? await Task.sleep(for: .milliseconds(150))
                let renderer = ImageRenderer(content: GardenShareCard(plants: plants, theme: theme))
                renderer.scale = 3
                image = renderer.uiImage.map { Image(uiImage: $0) }
            }
        }
        .presentationDetents([.large])
    }
}
