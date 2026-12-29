import KelimeCore
import KelimeUI
import SwiftUI

/// What the main screen's card and the garden screen show, read in one go.
struct GardenData: Sendable {
    var plants: [Plant] = []
    var thirsty: Int { plants.filter(\.thirsty).count }
}

private extension Color {
    init(hex value: UInt32) {
        self.init(red: Double((value >> 16) & 0xFF) / 255, green: Double((value >> 8) & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
    }
}

/// Colours of a garden theme (docs/V1_4_PLAN.md §5): the solid ground under the picture, the text
/// colour and the plant shadow. Everything else comes from the background file.
struct GardenPalette {
    let ground: Color
    let ink: Color
    let shadow: Color
    let isDark: Bool
    let background: String

    static func palette(_ theme: Garden.Theme) -> GardenPalette {
        let c = GardenLayout.colors(theme)
        return GardenPalette(ground: Color(hex: c.ground), ink: Color(hex: c.ink),
                             shadow: Color(hex: c.shadow).opacity(c.shadowOpacity),
                             isDark: theme == .night, background: GardenLayout.backgroundName(theme))
    }
}

/// The theme picture fitted to `width`, top 12% cropped.
struct GardenBackgroundImage: View {
    let name: String
    let width: CGFloat

    var body: some View {
        Image(name)
            .resizable()
            .scaledToFill()
            .frame(width: width, height: GardenLayout.backgroundHeight(width: width), alignment: .bottom)
            .clipped()
    }
}

private struct DropShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let r = rect.width / 2
        let c = CGPoint(x: rect.midX, y: rect.maxY - r)
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: c.x + r, y: c.y), control1: CGPoint(x: rect.midX + r * 0.15, y: rect.minY + r * 0.9), control2: CGPoint(x: c.x + r, y: c.y - r * 0.8))
        p.addArc(center: c, radius: r, startAngle: .zero, endAngle: .degrees(180), clockwise: false)
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY), control1: CGPoint(x: c.x - r, y: c.y - r * 0.8), control2: CGPoint(x: rect.midX - r * 0.15, y: rect.minY + r * 0.9))
        return p
    }
}

/// The plants of a garden, one row per view, positioned with `GardenLayout`. The first row's
/// baseline is `firstBaseline` below the top of this view. Rows are lazy on the screen (hundreds
/// of plants) and eager for the share image.
struct GardenField: View {
    let plants: [Plant]
    let width: CGFloat
    let firstBaseline: CGFloat
    let palette: GardenPalette
    var lazy = true
    /// The Kilit çiçeği takes the first slot; `limit` counts it too (share image).
    var lockFlower = false
    var limit: Int?
    var onTap: ((GardenSpot) -> Void)?

    var body: some View {
        let cell = CGFloat(GardenLayout.cell(width: Double(width)))
        let spots = Garden.spots(plants, lockFlower: lockFlower, limit: limit)
        let slots = GardenLayout.slots(cardIDs: spots.map(\.id), width: Double(width))
        let rows = GardenLayout.rowCount(plants: spots.count)
        let content = Group {
            Color.clear.frame(width: width, height: max(0, firstBaseline - cell))
            ForEach(0..<rows, id: \.self) { row in
                let range = (row * GardenLayout.columns)..<min(spots.count, (row + 1) * GardenLayout.columns)
                row_(spots: Array(spots[range]), slots: Array(slots[range]), cell: cell)
            }
        }
        if lazy {
            LazyVStack(spacing: 0, content: { content })
        } else {
            VStack(spacing: 0, content: { content })
        }
    }

    /// One row: a `cell`-high band whose bottom edge is the row's baseline.
    private func row_(spots: [GardenSpot], slots: [GardenSlot], cell: CGFloat) -> some View {
        ZStack {
            ForEach(Array(zip(spots, slots)), id: \.0.id) { spot, slot in
                sprite(spot, slot, cell: cell)
            }
        }
        .frame(width: width, height: cell)
    }

    /// The Kilit çiçeği is sized like a Çiçek and never gets thirsty.
    private static func look(of spot: GardenSpot) -> (stage: PlantStage, thirsty: Bool, asset: String, label: String) {
        switch spot {
        case .lockFlower:
            (.flower, false, LockFlower.assetName, LockFlower.name)
        case .plant(let plant):
            (plant.stage, plant.thirsty, GardenLayout.assetName(stage: plant.stage, thirsty: plant.thirsty),
             "\(plant.word), \(plant.stage.title)" + (plant.thirsty ? ", susamış" : ""))
        }
    }

    @ViewBuilder
    private func sprite(_ spot: GardenSpot, _ slot: GardenSlot, cell: CGFloat) -> some View {
        let (stage, thirsty, asset, label) = Self.look(of: spot)
        let size = GardenLayout.size(stage: stage, thirsty: thirsty, cell: Double(cell), scale: slot.scale)
        let w = CGFloat(size.width), h = CGFloat(size.height)
        let x = CGFloat(slot.x)
        // `slot.baseline` counts from the first row; inside the row band only the jitter remains.
        let base = cell + CGFloat(slot.baseline) - CGFloat(slot.row) * cell
        Ellipse()
            .fill(palette.shadow)
            .frame(width: w, height: cell * CGFloat(GardenLayout.shadowHeight))
            .position(x: x, y: base)
        let image = Image(asset)
            .resizable()
            .frame(width: w, height: h)
            .scaleEffect(x: slot.flipped ? -1 : 1, y: 1)
        Group {
            if let onTap {
                Button { onTap(spot) } label: { image.contentShape(Rectangle()) }
                    .buttonStyle(.plain)
            } else {
                image
            }
        }
        .accessibilityElement()
        .accessibilityLabel(label)
        .position(x: x, y: base - h / 2)
        if thirsty {
            let dh = cell * CGFloat(GardenLayout.dropHeight)
            DropShape()
                .fill(Color(hex: GardenLayout.dropColor))
                .frame(width: dh * 0.72, height: dh)
                .allowsHitTesting(false)
                .position(x: x + w / 2 - dh * 0.36, y: base - h + dh / 2)
        }
    }
}

// MARK: - Main screen card

/// "Bahçen" on Bugün, below the word of the day: the counts, and the five biggest plants on a
/// strip of the Gündüz ground colour (not affected by the theme).
struct GardenCard: View {
    let plants: [Plant]

    var body: some View {
        let thirsty = plants.filter(\.thirsty).count
        NavigationLink(value: Route.garden) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Bahçen")
                        .font(KelimeFont.ui(13, weight: .bold, relativeTo: .footnote))
                        .tracking(0.8)
                        .foregroundStyle(Palette.ink2)
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold)).foregroundStyle(Palette.ink2)
                }
                Text(plants.isEmpty ? Garden.emptyLine : Garden.summaryLine(plants: plants.count, thirsty: thirsty))
                    .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.leading)
                strip
            }
            .padding(16)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Palette.line))
            .winterSnow(id: "garden-card", radius: 20)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Bahçen. " + Garden.summaryLine(plants: plants.count, thirsty: thirsty))
        .accessibilityAddTraits(.isButton)
    }

    private var strip: some View {
        let day = GardenLayout.colors(.day)
        let shown = plants.isEmpty ? [] : Garden.preview(plants)
        let stripHeight: CGFloat = 96
        return GeometryReader { geo in
            // One scale for all: the tallest plant fits the strip, the widest fits a fifth of it.
            let sizes = shown.map { GardenLayout.pixelSize(stage: $0.stage, thirsty: $0.thirsty) }
            let maxH = sizes.map(\.height).max() ?? 155
            let maxW = sizes.map(\.width).max() ?? 283
            let k: CGFloat = min((stripHeight - 22) / CGFloat(maxH), (geo.size.width / 5 - 4) / CGFloat(maxW))
            let slot: CGFloat = geo.size.width / CGFloat(max(shown.count, 1))
            ZStack(alignment: .bottomLeading) {
                Color(hex: day.ground)
                if shown.isEmpty {
                    Image(GardenLayout.assetName(stage: .seed, thirsty: false)).resizable()
                        .frame(width: 283 * k, height: 155 * k)
                        .position(x: geo.size.width / 2, y: stripHeight - 12 - 155 * k / 2)
                } else {
                    ForEach(Array(shown.enumerated()), id: \.element.cardID) { index, plant in
                        let s = GardenLayout.pixelSize(stage: plant.stage, thirsty: plant.thirsty)
                        let w = CGFloat(s.width) * k, h = CGFloat(s.height) * k
                        let cx = slot * (CGFloat(index) + 0.5)
                        Ellipse().fill(Color(hex: day.shadow).opacity(day.shadowOpacity))
                            .frame(width: w, height: 12)
                            .position(x: cx, y: stripHeight - 12)
                        Image(GardenLayout.assetName(stage: plant.stage, thirsty: plant.thirsty)).resizable()
                            .frame(width: w, height: h)
                            .position(x: cx, y: stripHeight - 12 - h / 2)
                    }
                }
            }
        }
        .frame(height: stripHeight)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityHidden(true)
    }
}

// MARK: - Garden screen

/// Hiding the back button turns the edge-swipe off; this turns it back on.
private struct SwipeBackEnabler: UIViewControllerRepresentable {
    final class Controller: UIViewController {
        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            navigationController?.interactivePopGestureRecognizer?.delegate = nil
            navigationController?.interactivePopGestureRecognizer?.isEnabled = true
        }
    }
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}
}

/// The soft fades iOS 26 puts under the top bar and above the bottom button would wash out the picture.
private struct NoTopEdgeEffect: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) { content.scrollEdgeEffectHidden(true, for: .all) } else { content }
    }
}

struct GardenView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var data: GardenData?
    @State private var sharing = false
    @State private var scrolled = false
    @State private var barHeight: CGFloat = 80
    @State private var toast: String?
    @AppStorage("garden.theme") private var themeName = Garden.Theme.day.rawValue

    private var theme: Garden.Theme { Garden.effectiveTheme(Garden.Theme(rawValue: themeName) ?? .day, isPro: model.isPro) }

    var body: some View {
        let p = GardenPalette.palette(theme)
        let plants = data?.plants ?? []
        let thirsty = data?.thirsty ?? 0
        GeometryReader { geo in
            let width = geo.size.width
            let baseline = CGFloat(GardenLayout.firstBaseline(width: Double(width)))
            let cell = CGFloat(GardenLayout.cell(width: Double(width)))
            ScrollViewReader { proxy in
            ScrollView {
                ZStack(alignment: .top) {
                    GardenBackgroundImage(name: p.background, width: width)
                        .frame(maxHeight: .infinity, alignment: .top)
                    if data != nil && plants.isEmpty {
                        emptyState(p, baseline: baseline, cell: cell)
                    } else {
                        VStack(spacing: 0) {
                            GardenField(plants: plants, width: width, firstBaseline: baseline, palette: p, lockFlower: model.lockFlower.earned) { spot in
                                switch spot {
                                case .lockFlower: toast = LockFlower.tapLine
                                case .plant(let plant): model.router.openWord(plant.cardID)
                                }
                            }
                            // The last row stops above the water bar: its height + 24 pt, and the home-indicator strip.
                            Color.clear.frame(height: barHeight + 24 + geo.safeAreaInsets.bottom).id("gardenBottom")
                        }
                    }
                    header(p, plants: plants, thirsty: thirsty, topInset: geo.safeAreaInsets.top)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                }
                .frame(width: width)
                .frame(minHeight: geo.size.height + geo.safeAreaInsets.top)
            }
            .task {
                #if DEBUG
                // Screenshots: `-gardenScroll bottom` jumps to the end of the garden (Debug only).
                if UserDefaults.standard.string(forKey: "gardenScroll") == "bottom" {
                    try? await Task.sleep(for: .seconds(1.5))
                    proxy.scrollTo("gardenBottom", anchor: .bottom)
                }
                #endif
            }
            }
            .modifier(ScrolledTracker(scrolled: $scrolled))
            .background(p.ground.ignoresSafeArea())
            .modifier(NoTopEdgeEffect())
            .ignoresSafeArea(.container, edges: .top)
        }
        .overlay(alignment: .top) {
            // Under the top bar (status bar included): the ground colour fades out downwards, only once scrolled.
            GeometryReader { geo in
                p.ground
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.7), .init(color: .clear, location: 1)],
                                         startPoint: .top, endPoint: .bottom))
                    .frame(height: geo.safeAreaInsets.top + 14)
                    .ignoresSafeArea(edges: .top)
                    .opacity(scrolled ? 1 : 0)
                    .allowsHitTesting(false)
            }
        }
        .overlay(alignment: .bottom) { if !plants.isEmpty { waterBar(p, thirsty: thirsty) } }
        // Above the water bar.
        .overlay {
            Color.clear.allowsHitTesting(false)
                .toast($toast)
                .padding(.bottom, plants.isEmpty ? 0 : barHeight)
        }
        .background(p.ground.ignoresSafeArea())
        .navigationTitle("")
        .navigationBarBackButtonHidden()
        .background(SwipeBackEnabler())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar(.hidden, for: .tabBar)
        .toolbarColorScheme(p.isDark ? .dark : .light, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { dismiss() } label: { Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold)).foregroundStyle(p.ink) }
                    .accessibilityLabel("Geri")
            }
            ToolbarItem(placement: .principal) { themePicker(p) }
            if !plants.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { sharing = true } label: { Image(systemName: "square.and.arrow.up").foregroundStyle(p.ink) }
                        .accessibilityLabel(Garden.shareButton)
                }
            }
        }
        .tint(p.ink)
        .task(id: model.dataVersion) {
            let today = model.clock.today
            let loaded = await model.read { db in try Garden.plants(db: db, today: today) } ?? []
            data = GardenData(plants: loaded)
        }
        .task {
            Analytics.send(.gardenOpened)
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "openGardenShare") { try? await Task.sleep(for: .seconds(2)); sharing = true }
            #endif
        }
        .sheet(isPresented: $sharing) {
            GardenShareSheet(plants: plants, theme: theme, lockFlower: model.lockFlower.earned)
        }
    }

    private func header(_ p: GardenPalette, plants: [Plant], thirsty: Int, topInset: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(Garden.summaryLine(plants: plants.count, thirsty: thirsty))
                .font(KelimeFont.english(28, relativeTo: .title))
                .foregroundStyle(p.ink)
                .contentTransition(.numericText())
            if !plants.isEmpty {
                let counts = Garden.stageCounts(plants)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), alignment: .leading), count: 3), alignment: .leading, spacing: 2) {
                    ForEach(PlantStage.allCases, id: \.self) { stage in
                        HStack(spacing: 4) {
                            Text(stage.title)
                            Text("\(counts[stage] ?? 0)").bold().monospacedDigit()
                        }
                        .font(KelimeFont.ui(12, weight: .medium, relativeTo: .caption))
                        .foregroundStyle(p.ink)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, topInset + 4)
    }

    private func themePicker(_ p: GardenPalette) -> some View {
        HStack(spacing: 8) {
            ForEach(Garden.Theme.allCases) { option in
                let selected = option == theme
                let locked = option.isPro && !model.isPro
                Button {
                    if locked { model.router.showPaywall(.garden) } else {
                        if themeName != option.rawValue { Haptics.selection() }
                        themeName = option.rawValue
                    }
                } label: {
                    VStack(spacing: 0) {
                        // The top half of the theme's picture.
                        Image(GardenLayout.backgroundName(option))
                            .resizable()
                            .scaledToFill()
                            .frame(width: 38, height: 38 * GardenLayout.backgroundAspect / 2, alignment: .top)
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 7, style: .continuous).strokeBorder(selected ? Palette.accent : p.ink.opacity(0.25), lineWidth: selected ? 2 : 1))
                            .overlay(alignment: .topTrailing) {
                                if locked {
                                    Image(systemName: "lock.fill").font(.system(size: 7, weight: .bold)).foregroundStyle(.white)
                                        .padding(3).background(.black.opacity(0.45), in: Circle()).padding(2)
                                }
                            }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityLabel(option.title + (locked ? ", Pro" : ""))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }

    private func emptyState(_ p: GardenPalette, baseline: CGFloat, cell: CGFloat) -> some View {
        VStack(spacing: 16) {
            HStack(alignment: .bottom, spacing: 16) {
                if model.lockFlower.earned {
                    Button { toast = LockFlower.tapLine } label: {
                        Image(LockFlower.assetName)
                            .resizable()
                            .frame(width: 316 * cell / 570 * 1.4, height: 482 * cell / 570 * 1.4)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(LockFlower.name)
                }
                Image(GardenLayout.assetName(stage: .seed, thirsty: false))
                    .resizable()
                    .frame(width: 283 * cell / 570 * 1.4, height: 155 * cell / 570 * 1.4)
            }
            Text(Garden.emptyLine)
                .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                .foregroundStyle(p.ink)
            Button(Garden.emptyButton) { model.router.startQuickReview() }
                .buttonStyle(GardenPrimaryButtonStyle(height: 50))
                .frame(maxWidth: 260)
        }
        .frame(maxWidth: .infinity)
        .padding(.top, baseline - cell * 0.3)
    }

    private func waterBar(_ p: GardenPalette, thirsty: Int) -> some View {
        VStack {
            if thirsty > 0 {
                Button {
                    model.router.startWatering()
                } label: {
                    Label(Garden.waterButton(thirsty), systemImage: "drop.fill")
                }
                .buttonStyle(GardenPrimaryButtonStyle(height: 54))
            } else {
                Text(Garden.allWatered)
                    .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(p.ink)
                    .frame(maxWidth: .infinity, minHeight: 54)
                    .background(p.ink.opacity(0.1), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .readableWidth(700)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { barHeight = $0 }
        .background(alignment: .top) {
            // At most 16 pt of fade above the bar's top edge, then solid ground down to the screen's bottom.
            VStack(spacing: 0) {
                p.ground.mask(LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)).frame(height: 16)
                p.ground.frame(height: 600)
            }
            .offset(y: -16)
        }
    }
}

/// The app's primary button as it looks in light mode (#335AA6, white text), fully opaque in every
/// system appearance, so the garden's button never turns pale blue with dark text.
private struct GardenPrimaryButtonStyle: ButtonStyle {
    var height: CGFloat = 50

    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
            .foregroundStyle(Color.white)
            .frame(maxWidth: .infinity, minHeight: height)
            .background(Color(hex: 0x335AA6), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .contentShape(Rectangle())
    }
}

/// Reports whether the scroll view has moved from the top (iOS 18 and later; on iOS 17 the fade under
/// the top bar is simply not shown).
private struct ScrolledTracker: ViewModifier {
    @Binding var scrolled: Bool

    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 6 } action: { _, now in
                withAnimation(.easeInOut(duration: 0.2)) { scrolled = now }
            }
        } else {
            content
        }
    }
}

// MARK: - Share

/// 9:16 share image (360 × 640 pt, rendered at 3× = 1080 × 1920, so a cell is 216 px): the theme's
/// ground and the garden in the same layout, "N bitki" and the app name.
struct GardenShareCard: View {
    let plants: [Plant]
    let theme: Garden.Theme
    var lockFlower = false
    static let size = CGSize(width: 360, height: 640)

    var body: some View {
        let p = GardenPalette.palette(theme)
        let w = Self.size.width
        let baseline = CGFloat(GardenLayout.firstBaseline(width: Double(w)))
        ZStack(alignment: .top) {
            p.ground
            GardenBackgroundImage(name: p.background, width: w).frame(maxHeight: .infinity, alignment: .top)
            // At most 5 rows: the first 25 in garden order; the headline counts all the plants.
            GardenField(plants: plants, width: w, firstBaseline: baseline, palette: p, lazy: false,
                        lockFlower: lockFlower, limit: Garden.shareMaxPlants)
                .frame(maxHeight: .infinity, alignment: .top)
            VStack(spacing: 4) {
                Text(Garden.countLine(plants.count))
                    .font(KelimeFont.english(44))
                Text(LearnedWording.apply(ShareFooter.text))
                    .font(KelimeFont.ui(13, weight: .semibold))
            }
            .foregroundStyle(p.ink)
            .padding(.top, 64)
        }
        .frame(width: w, height: Self.size.height, alignment: .top)
        .clipped()
        .environment(\.colorScheme, p.isDark ? .dark : .light)
    }
}

struct GardenShareSheet: View {
    let plants: [Plant]
    let theme: Garden.Theme
    var lockFlower = false
    @Environment(\.dismiss) private var dismiss
    /// Only the picture goes to the share sheet (no title, no text), so Instagram lists itself.
    @State private var image: UIImage?
    @State private var sharing = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                GardenShareCard(plants: plants, theme: theme, lockFlower: lockFlower)
                    .scaleEffect(0.78)
                    .frame(width: 360 * 0.78, height: 640 * 0.78)
                    .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .shadow(color: .black.opacity(0.18), radius: 14, y: 6)
                if let image {
                    Button {
                        Analytics.signal("share.card", ["kind": "Bahçe", "moment": "manual"])
                        Analytics.send(.gardenShared)
                        sharing = true
                    } label: {
                        Label("Paylaş", systemImage: "square.and.arrow.up")
                            .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .headline))
                            .foregroundStyle(Palette.onAccent)
                            .frame(maxWidth: .infinity, minHeight: 52)
                            .background(Palette.accent, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .sheet(isPresented: $sharing) {
                        ActivitySheet(items: [image, shareText(summary: "Bahçemde \(Garden.countLine(plants.count)) var.", source: "garden")]) { completed, activity in
                            if completed { ShareMoments.completed(kind: "Bahçe", moment: "manual", activity: activity) }
                        }
                        .presentationDetents([.medium, .large])
                    }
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
                let renderer = ImageRenderer(content: GardenShareCard(plants: plants, theme: theme, lockFlower: lockFlower))
                renderer.scale = 3
                image = renderer.uiImage
                #if DEBUG
                if UserDefaults.standard.bool(forKey: "saveGardenShare"), let data = renderer.uiImage?.pngData() {
                    try? data.write(to: URL.documentsDirectory.appending(path: "garden-share.png"))
                }
                #endif
            }
        }
        .presentationDetents([.large])
    }
}
