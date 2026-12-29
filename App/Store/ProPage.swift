import KelimeCore
import KelimeUI
import SwiftUI

/// The Pro page (docs/V1_5_PLAN.md §5 and §8), for every reason it opens: the lock screen with
/// the app's one widget, three lines, the three plans and the buy button.
struct WidgetPaywall: View {
    let request: AppRouter.PaywallRequest
    @State private var plan: PaywallPlan
    @Environment(AppModel.self) private var app

    init(request: AppRouter.PaywallRequest) {
        self.request = request
        // The campaign opens with the lifetime plan chosen.
        _plan = State(initialValue: request.trigger == .newyear ? .lifetime : .annual)
    }

    /// The preview's sizes, largest first: it gives way before anything scrolls.
    private static let previews: [(scale: CGFloat, height: CGFloat)] = [(1, 272), (1, 228), (0.84, 192), (0.7, 160), (0.68, 150)]

    var body: some View {
        PaywallFrame(plan: $plan, steps: Self.previews.count) { step in
            // Small screens: one-line headline and tighter rows, so the plans stay in view.
            let compact = step == Self.previews.count - 1
            VStack(spacing: compact ? 5 : 8) {
                if let campaign = app.purchases.campaign {
                    Text(campaign.paywallStrip)
                        .font(KelimeFont.ui(12, weight: .bold, relativeTo: .caption))
                        .foregroundStyle(Palette.greenInk)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 5)
                        .padding(.horizontal, 12)
                        .background(Palette.greenBackground, in: Capsule())
                }
                Text(app.learning.wording(PaywallText.headline(request.trigger, german: app.germanCount, deck: request.deck)))
                    .font(KelimeFont.english(compact ? 27 : 33, relativeTo: .largeTitle))
                    .tracking(-0.8)
                    .lineLimit(compact ? 1 : nil)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(Palette.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Text(PaywallText.germanReason(request.trigger, german: app.germanCount, learning: app.learning)
                    ?? app.learning.wording(paywallSubtitle(request.trigger)))
                    .font(KelimeFont.ui(compact ? 13 : 15, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, 12)

            PaywallLockScreen(
                cards: SampleContent.paywallWords(learning: app.learning, german: app.germanCount),
                scale: Self.previews[step].scale, height: Self.previews[step].height)

            VStack(alignment: .leading, spacing: compact ? 4 : 9) {
                ForEach(PaywallText.bullets(request.trigger, german: app.germanCount, learning: app.learning), id: \.self) { line in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .heavy))
                            .foregroundStyle(Palette.greenInk)
                            .frame(width: compact ? 18 : 21, height: compact ? 18 : 21)
                            .background(Palette.greenBackground, in: Circle())
                            .alignmentGuide(.firstTextBaseline) { $0[.bottom] - 6 }
                        Text(app.learning.wording(line))
                            .font(KelimeFont.ui(compact ? 13.5 : 15, weight: .medium, relativeTo: .subheadline))
                            .foregroundStyle(Palette.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            PlanTiles(plan: $plan, compact: compact)
        }
    }
}

/// The upper half of a locked iPhone: date, clock and the app's own rectangular widget, at its
/// real size and on the left under the clock. One word at a time, a new one every 2,5 s.
private struct PaywallLockScreen: View {
    let cards: [Card]
    var scale: CGFloat = 1
    var height: CGFloat = 272
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme
    @State private var tick = 0

    var body: some View {
        let card = cards[tick % cards.count]
        ZStack(alignment: .top) {
            UnevenRoundedRectangle(topLeadingRadius: 44, topTrailingRadius: 44, style: .continuous)
                .fill(Color(white: 0.045))
            screen(card)
                .clipShape(UnevenRoundedRectangle(topLeadingRadius: 37, topTrailingRadius: 37, style: .continuous))
                .padding(.top, 7)
        }
        .frame(width: 286, height: 272)
        .frame(height: height / scale, alignment: .top)
        .clipped()
        .overlay {
            if scheme == .dark {
                UnevenRoundedRectangle(topLeadingRadius: 44, topTrailingRadius: 44, style: .continuous)
                    .strokeBorder(.white.opacity(0.2))
            }
        }
        .scaleEffect(scale, anchor: .top)
        .frame(width: 286 * scale, height: height, alignment: .top)
        // A picture of a phone: its own text does not grow with the text size.
        .dynamicTypeSize(.large)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Kilit ekranında \(card.displayWord) kelimesi: \(card.primaryMeaning)"))
        .task(id: cards.map(\.id)) {
            tick = 0
            while !reduceMotion && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(2.5))
                withAnimation(.easeInOut(duration: 0.35)) { tick += 1 }
            }
        }
    }

    private func screen(_ card: Card) -> some View {
        // The wallpaper's circles are bigger than the screen: drawn as its background, they do not
        // widen the content.
        VStack(spacing: 0) {
            Capsule().fill(.black).frame(width: 78, height: 22).padding(.top, 9)
            Text(TurkishDate.lockScreen(.now))
                .font(.system(size: 15, weight: .semibold))
                .padding(.top, 8)
            Text("9:41")
                .font(.system(size: 74, weight: .semibold, design: .rounded))
                .opacity(0.95)
            RectangularWidgetView(entry: SampleContent.snapshot(card, state: .new))
                .id(card.id)
                .transition(.opacity)
                .padding(10)
                .frame(width: 170, height: 76)
                .background(.white.opacity(0.17), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .scaleEffect(0.82, anchor: .topLeading)
                .frame(maxWidth: .infinity, alignment: .topLeading)
                .padding(.leading, 20)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .frame(width: 272, height: 265)
        .background {
            ZStack {
                LinearGradient(colors: [Color(hex: 0x8B7BB8), Color(hex: 0xC9B3CF), Color(hex: 0x5A5BB0)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                Circle().fill(Color(hex: 0x1D1A45)).frame(width: 230).offset(x: 125, y: -130)
                Circle().fill(Color(hex: 0x5B74C9)).frame(width: 320).offset(x: -130, y: 190)
            }
        }
    }
}

private extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255)
    }
}
