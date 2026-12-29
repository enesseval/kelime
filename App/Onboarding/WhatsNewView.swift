import KelimeCore
import KelimeUI
import SwiftUI

/// What the Yenilikler screen draws: the garden's size and the five plants (docs/V1_4_PLAN.md §10).
struct WhatsNewRequest: Identifiable {
    var plantCount: Int
    var stages: [PlantStage]
    /// Shown from Geliştirici: nothing is recorded, no signal.
    var preview = false
    /// The new-language page (1.5) instead of the three 1.4.0 pages.
    var languagePage = false
    var id: String { "whatsNew" }

    init(plants: [Plant], preview: Bool = false, languagePage: Bool = false) {
        self.languagePage = languagePage
        plantCount = plants.count
        // The "Bahçen" card's pick; three of the intro's plants while the garden is empty.
        stages = plants.isEmpty ? [.sprout, .flower, .fruitTree] : Garden.preview(plants).map(\.stage)
        self.preview = preview
    }
}

/// Three pages, once, after updating to 1.4.0: the garden, watering, the games. Same type, spacing and
/// buttons as the onboarding pages, in the system's light or dark.
struct WhatsNewView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    let request: WhatsNewRequest
    @State private var page = 0
    @State private var closed = false

    private var last: Bool { page == WhatsNew.pageCount - 1 }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Spacer()
                if !last {
                    Button("Geç") { close(action: "skip") }
                        .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                        .foregroundStyle(Palette.ink2)
                        .frame(minWidth: 44, minHeight: 44)
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            TabView(selection: $page) {
                ForEach(0..<WhatsNew.pageCount, id: \.self) { index in
                    pageContent(index).tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            dots
                .padding(.top, 8)
            Button(WhatsNew.page(page, plants: request.plantCount).button) {
                if last { close(action: "garden") } else { withAnimation(.snappy) { page += 1 } }
            }
            .buttonStyle(PrimaryButtonStyle(height: 54))
            .readableWidth(600)
            .padding(.horizontal, 20)
            .padding(.top, 14)
            .padding(.bottom, 16)
        }
        .screenBackground()
        .onAppear {
            #if DEBUG
            if UserDefaults.standard.object(forKey: "whatsNewPage") != nil { page = min(max(UserDefaults.standard.integer(forKey: "whatsNewPage"), 0), WhatsNew.pageCount - 1) }
            #endif
            guard !request.preview else { return }
            Analytics.signal("whatsnew.shown")
        }
        .onDisappear {
            // Swiped away: still counts as closed.
            if !closed, !request.preview { Analytics.signal("whatsnew.closed", ["page": "\(page + 1)", "action": "skip"]) }
        }
    }

    private var dots: some View {
        HStack(spacing: 8) {
            ForEach(0..<WhatsNew.pageCount, id: \.self) { index in
                Capsule()
                    .fill(index == page ? Palette.accent : Palette.line)
                    .frame(width: index == page ? 22 : 8, height: 8)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Sayfa \(page + 1) / \(WhatsNew.pageCount)"))
    }

    private func pageContent(_ index: Int) -> some View {
        let text = WhatsNew.page(index, plants: request.plantCount)
        return GeometryReader { geo in
            VStack(alignment: .leading, spacing: 0) {
                // The picture takes the upper part of the screen and keeps its size with large type.
                Group {
                    switch index {
                    case 0: GrowingGarden(stages: request.stages, active: page == 0, reduceMotion: reduceMotion)
                    case 1: WateringTree(active: page == 1, reduceMotion: reduceMotion)
                    default: SearchGrid(active: page == 2, reduceMotion: reduceMotion)
                    }
                }
                .frame(height: max(typeSize.isAccessibilitySize ? 150 : 200, geo.size.height * (typeSize.isAccessibilitySize ? 0.3 : 0.5)))
                .padding(.horizontal, 20)
                // Title and text scroll when the type is large or the phone is small.
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        Text(text.title)
                            .font(KelimeFont.english(34, relativeTo: .largeTitle))
                            .tracking(-0.7)
                            .foregroundStyle(Palette.ink)
                            .accessibilityAddTraits(.isHeader)
                        Text(text.body)
                            .font(KelimeFont.ui(16, relativeTo: .body))
                            .foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 22)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            .readableWidth(600)
        }
    }

    private func close(action: String) {
        closed = true
        if !request.preview { Analytics.signal("whatsnew.closed", ["page": "\(page + 1)", "action": action]) }
        dismiss()
        if action == "garden" { model.openGarden() }
    }
}

// MARK: - Pictures

/// A slice of the Gündüz ground, as on the onboarding's garden page; `content` draws on it.
private struct GardenGround<Content: View>: View {
    @ViewBuilder let content: (_ width: CGFloat, _ height: CGFloat) -> Content

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width, h = geo.size.height
            let imageHeight = w * GardenLayout.backgroundAspect
            let top = imageHeight * GardenLayout.horizonFraction - h * 0.34
            ZStack(alignment: .topLeading) {
                Image(GardenLayout.backgroundName(.day))
                    .resizable()
                    .frame(width: w, height: imageHeight)
                    .offset(y: -top)
                content(w, h)
            }
            .frame(width: w, height: h, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .accessibilityHidden(true)
    }
}

private func groundShadow(width: CGFloat, height: CGFloat) -> some View {
    Ellipse()
        .fill(Color(red: 0x28 / 255, green: 0x46 / 255, blue: 0x1E / 255).opacity(0.24))
        .frame(width: width, height: height)
}

/// Page 1: the learner's own plants, left to right 0.12 s apart, each growing out of the ground.
private struct GrowingGarden: View {
    let stages: [PlantStage]
    let active: Bool
    let reduceMotion: Bool
    @State private var grown = false

    var body: some View {
        GardenGround { w, h in
            let slots = CGFloat(max(stages.count, 3))
            let slot = w / max(slots, 5) * (stages.count < 5 ? 1.25 : 1)
            let sizes = stages.map { GardenLayout.pixelSize(stage: $0, thirsty: false) }
            let maxH = CGFloat(sizes.map(\.height).max() ?? 155), maxW = CGFloat(sizes.map(\.width).max() ?? 283)
            let k = min((h * 0.72) / maxH, (slot - 6) / maxW)
            let baseline = h - 34
            let total = slot * CGFloat(stages.count)
            let start = (w - total) / 2
            ForEach(Array(stages.enumerated()), id: \.offset) { index, stage in
                let pw = CGFloat(sizes[index].width) * k, ph = CGFloat(sizes[index].height) * k
                let cx = start + slot * (CGFloat(index) + 0.5)
                let show = grown || reduceMotion
                ZStack {
                    groundShadow(width: pw, height: slot * 0.13 * 1.2).position(x: cx, y: baseline)
                    Image(GardenLayout.assetName(stage: stage, thirsty: false))
                        .resizable()
                        .frame(width: pw, height: ph)
                        .scaleEffect(show ? 1 : 0.01, anchor: .bottom)
                        .opacity(show ? 1 : 0)
                        .position(x: cx, y: baseline - ph / 2)
                        .animation(reduceMotion ? nil : .spring(response: 0.5, dampingFraction: 0.7).delay(0.12 * Double(index)), value: grown)
                }
            }
        }
        .onChange(of: active, initial: true) { _, on in grown = on }
    }
}

/// Page 2: one fruit tree, thirsty with its drop; after 0.8 s the drop falls and the tree revives.
private struct WateringTree: View {
    let active: Bool
    let reduceMotion: Bool
    @State private var watered = false
    @State private var dropFell = false

    var body: some View {
        GardenGround { w, h in
            let thirstySize = GardenLayout.pixelSize(stage: .fruitTree, thirsty: true)
            let normalSize = GardenLayout.pixelSize(stage: .fruitTree, thirsty: false)
            let k = min((h * 0.78) / CGFloat(max(thirstySize.height, normalSize.height)), (w * 0.6) / CGFloat(max(thirstySize.width, normalSize.width)))
            let baseline = h - 34
            let cx = w / 2
            let show = watered || reduceMotion
            ZStack {
                groundShadow(width: CGFloat(normalSize.width) * k, height: w * 0.045).position(x: cx, y: baseline)
                Image(GardenLayout.assetName(stage: .fruitTree, thirsty: true))
                    .resizable()
                    .frame(width: CGFloat(thirstySize.width) * k, height: CGFloat(thirstySize.height) * k)
                    .opacity(show ? 0 : 1)
                    .position(x: cx, y: baseline - CGFloat(thirstySize.height) * k / 2)
                Image(GardenLayout.assetName(stage: .fruitTree, thirsty: false))
                    .resizable()
                    .frame(width: CGFloat(normalSize.width) * k, height: CGFloat(normalSize.height) * k)
                    .opacity(show ? 1 : 0)
                    .position(x: cx, y: baseline - CGFloat(normalSize.height) * k / 2)
                if !reduceMotion {
                    Image(systemName: "drop.fill")
                        .font(.system(size: 22))
                        .foregroundStyle(Color(red: 0.25, green: 0.55, blue: 0.9))
                        .opacity(dropFell || watered ? 0 : 1)
                        .position(x: cx, y: dropFell ? baseline - CGFloat(normalSize.height) * k * 0.55 : 18)
                }
            }
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.7), value: watered)
            .animation(reduceMotion ? nil : .easeIn(duration: 0.5), value: dropFell)
        }
        .task(id: active) {
            watered = false
            dropFell = false
            guard active else { return }
            if reduceMotion { watered = true; return }
            try? await Task.sleep(for: .milliseconds(800))
            guard !Task.isCancelled else { return }
            dropFell = true
            try? await Task.sleep(for: .milliseconds(450))
            guard !Task.isCancelled else { return }
            watered = true
        }
    }
}

/// Page 3: a small Kelime Avı grid in the game's letters; GARDEN runs down-right and gets its green bar.
private struct SearchGrid: View {
    let active: Bool
    let reduceMotion: Bool
    @State private var drawn = false

    private static let letters: [[Character]] = [
        Array("GKTMEO"), Array("BAWLDS"), Array("NPRZUI"), Array("HCYDXV"), Array("JQEFEN"), Array("ULSOBN"),
    ]
    private let size = 6

    var body: some View {
        GeometryReader { geo in
            let side = min(geo.size.width, geo.size.height)
            let inset: CGFloat = 8
            let cell = (side - inset * 2) / CGFloat(size)
            let center = { (i: Int) in CGPoint(x: inset + (CGFloat(i) + 0.5) * cell, y: inset + (CGFloat(i) + 0.5) * cell) }
            ZStack(alignment: .topLeading) {
                Path { path in
                    path.move(to: center(0))
                    path.addLine(to: center(size - 1))
                }
                .trim(from: 0, to: drawn || reduceMotion ? 1 : 0)
                .stroke(Palette.green.opacity(0.32), style: StrokeStyle(lineWidth: cell * 0.8, lineCap: .round))
                ForEach(0..<size, id: \.self) { row in
                    ForEach(0..<size, id: \.self) { col in
                        let on = row == col
                        Text(String(Self.letters[row][col]))
                            .font(KelimeFont.ui(cell * 0.5, weight: on && (drawn || reduceMotion) ? .bold : .medium))
                            .foregroundStyle(on && (drawn || reduceMotion) ? Palette.greenInk : Palette.ink)
                            .frame(width: cell, height: cell)
                            .position(x: inset + (CGFloat(col) + 0.5) * cell, y: inset + (CGFloat(row) + 0.5) * cell)
                    }
                }
            }
            .frame(width: side, height: side)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Palette.line))
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .accessibilityHidden(true)
        .task(id: active) {
            drawn = false
            guard active, !reduceMotion else { return }
            try? await Task.sleep(for: .milliseconds(500))
            guard !Task.isCancelled else { return }
            withAnimation(.easeInOut(duration: 0.9)) { drawn = true }
        }
    }
}
