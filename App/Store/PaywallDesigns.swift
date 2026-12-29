import KelimeCore
import KelimeUI
import RevenueCat
import SwiftUI

/// Paywall designs drawn with the app's own pages, cards and type, to compare with the night
/// sky one (`PaywallView`). Opened from Geliştirici › Paywall tasarımları; the live paywall is
/// `WidgetPaywall`.
enum PaywallDesign: String, CaseIterable, Identifiable {
    case sky, wordCard, settings, widget, compare, puzzle

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sky: "Gece gökyüzü (eski)"
        case .wordCard: "Kelime kartı"
        case .settings: "Ayarlar listesi"
        case .widget: "Widget önizlemesi (kullanılan)"
        case .compare: "Ücretsiz / Pro tablosu"
        case .puzzle: "Bulmaca"
        }
    }

    var detail: String {
        switch self {
        case .sky: "Koyu, onboarding'deki gökyüzüyle"
        case .wordCard: "\"pro\" kelimesi Bugün'deki kart gibi; plan seçimi segmentli"
        case .settings: "Ayarlar'daki bölümler gibi sade, en yerli duran"
        case .widget: "Kilit ekranı widget'ı: Normal ile Çok sık yan yana"
        case .compare: "Neyin ücretsiz kalıp neyin Pro olduğu tek bakışta"
        case .puzzle: "Bulmaca ızgarasında PRO, özellikler kutucuklarda"
        }
    }
}

/// Geliştirici › Paywall tasarımları: opens each design over the app, as the paywall would.
struct PaywallGalleryView: View {
    @Environment(AppModel.self) private var app
    @State private var shown: PaywallDesign?
    @State private var trigger: PaywallTrigger = .base

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text("Her tasarım gerçek ürünler ve fiyatlarla açılır; satın alma da çalışır. Açılış sebebi başlığı ve öne çıkan özelliği değiştirir.")
                    .font(KelimeFont.ui(14, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink2)
                SettingsSection("AÇILIŞ SEBEBİ") {
                    SettingsRow("Tetikleyici") {
                        Picker("", selection: $trigger) {
                            ForEach(PaywallTrigger.allCases) { trigger in
                                Text(trigger.headline()).tag(trigger)
                            }
                        }
                        .labelsHidden()
                        .tint(Palette.ink2)
                    }
                }
                ForEach(PaywallDesign.allCases) { design in
                    Button { shown = design } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(design.title).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .headline))
                                Text(design.detail).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                            }
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(Palette.ink2)
                        }
                        .foregroundStyle(Palette.ink)
                        .surfaceCard(radius: 18, padding: 14)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
        }
        .screenBackground()
        .navigationTitle("Paywall tasarımları")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $shown) { design in
            PaywallDesignView(design: design, request: AppRouter.PaywallRequest(trigger: trigger)).environment(app)
        }
    }
}

struct PaywallDesignView: View {
    let design: PaywallDesign
    let request: AppRouter.PaywallRequest

    var body: some View {
        design(for: request).trackPaywall(request.trigger)
    }

    @ViewBuilder private func design(for request: AppRouter.PaywallRequest) -> some View {
        switch design {
        case .sky: PaywallView(request: request)
        case .wordCard: WordCardPaywall(request: request)
        case .settings: SettingsPaywall(request: request)
        case .widget: WidgetPaywall(request: request)
        case .compare: ComparePaywall(request: request)
        case .puzzle: PuzzlePaywall(request: request)
        }
    }
}

// MARK: - Shared pieces

enum PaywallPlan: CaseIterable {
    case monthly, annual, lifetime

    var title: String {
        switch self {
        case .monthly: "Aylık"
        case .annual: "Yıllık"
        case .lifetime: "Ömür boyu"
        }
    }
}

extension PurchaseManager {
    func package(_ plan: PaywallPlan) -> Package? {
        switch plan {
        case .monthly: monthly
        case .annual: annual
        case .lifetime: lifetime
        }
    }

    func price(_ plan: PaywallPlan) -> String? { package(plan)?.storeProduct.localizedPriceString }

    /// Short line under a plan: "ayda …", "7 gün deneme", "tek seferlik".
    func note(_ plan: PaywallPlan) -> String {
        switch plan {
        case .monthly: "Her ay yenilenir"
        case .annual:
            YearlyPlanTexts.note(yearlyIntro) ?? [offersTrial ? "7 gün deneme" : nil, annual?.storeProduct.localizedPricePerMonth.map { "ayda \($0)" }]
                .compactMap { $0 }.joined(separator: " · ")
        case .lifetime: "Tek seferlik ödeme"
        }
    }

    func ctaTitle(_ plan: PaywallPlan) -> String {
        switch plan {
        case .annual:
            if offersTrial { return "7 gün denemeyi başlat" }
            if let text = YearlyPlanTexts.button(yearlyIntro) { return text }
            return price(.annual).map { "Abone ol · \($0)/yıl" } ?? "Abone ol"
        case .monthly: return price(.monthly).map { "Abone ol · \($0)/ay" } ?? "Abone ol"
        case .lifetime: return price(.lifetime).map { "Satın al · \($0)" } ?? "Satın al"
        }
    }

    /// "%33 indirim" on the lifetime plan while the campaign runs.
    var campaignDiscount: String? {
        guard let campaign, let product = lifetime?.storeProduct else { return nil }
        return campaign.discountLabel(price: product.priceDecimalNumber.decimalValue, currency: product.currencyCode)
    }

    /// "%41 tasarruf" on the annual plan.
    var savingBadge: String? { annualSaving.map { "%\($0) tasarruf" } }
}

/// Set by the iPad card presentation: the paywall sits in a compact card (content-sized,
/// fixed-height widget preview) and closes through `paywallClose` (fade out, then dismiss).
private struct PaywallCardKey: EnvironmentKey { static let defaultValue = false }
private struct PaywallCloseKey: EnvironmentKey { nonisolated(unsafe) static let defaultValue: (() -> Void)? = nil }
private struct PaywallContentHeightKey: PreferenceKey {
    nonisolated(unsafe) static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}
extension EnvironmentValues {
    fileprivate var paywallCard: Bool {
        get { self[PaywallCardKey.self] }
        set { self[PaywallCardKey.self] = newValue }
    }
    fileprivate var paywallClose: (() -> Void)? {
        get { self[PaywallCloseKey.self] }
        set { self[PaywallCloseKey.self] = newValue }
    }
}

/// "Geri yükle · Koşullar · Gizlilik" under a buy button (App Store guideline 3.1.2).
struct LegalLinksRow: View {
    @Environment(\.openURL) private var openURL
    var termsTitle = "Koşullar"
    let restore: () -> Void

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 18) { links }
            VStack(spacing: 8) { links }
        }
        .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
        .foregroundStyle(Palette.ink2)
        .frame(minHeight: 28)
    }

    @ViewBuilder private var links: some View {
        Button("Geri yükle", action: restore).fixedSize()
        Button(termsTitle) { openURL(Legal.termsURL) }.fixedSize()
        Button("Gizlilik") { openURL(Legal.privacyURL) }.fixedSize()
    }
}

/// What every design shares: the close button, the buy button with its fixed two-line note and
/// the restore and legal links, the purchase itself and closing once Pro.
struct PaywallFrame<Content: View>: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @Environment(\.paywallCard) private var card
    @Environment(\.paywallClose) private var paywallClose
    @Environment(\.paywallSource) private var source
    @State private var contentHeight: CGFloat = 0
    @Binding var plan: PaywallPlan
    /// Above 0, the page stands on one screen without scrolling: `content` is tried at each step
    /// (0 the largest preview) and only if none fits does the content scroll. Nothing is cut.
    var steps = 0
    @ViewBuilder let content: (Int) -> Content
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var working = false
    @State private var toast: String?
    @State private var step = 0
    @State private var overflows = false

    init(plan: Binding<PaywallPlan>, steps: Int, @ViewBuilder content: @escaping (Int) -> Content) {
        _plan = plan
        self.steps = steps
        self.content = content
    }

    init(plan: Binding<PaywallPlan>, @ViewBuilder content: () -> Content) {
        _plan = plan
        let built = content()
        self.content = { _ in built }
    }

    private var purchases: PurchaseManager { app.purchases }

    var body: some View {
        Group {
            if steps == 0 {
                scrolling.safeAreaInset(edge: .bottom, spacing: 0) { footer(divided: true) }
            } else if typeSize.isAccessibilitySize {
                // Very large text: the buy button scrolls with the rest, so the legal lines are never cut.
                ScrollView {
                    VStack(spacing: 0) {
                        stack(steps - 2)
                        footer(divided: false)
                    }
                }
            } else {
                // Measured, not `ViewThatFits`: that builds its choices off the main thread while
                // the preview animates, which traps.
                VStack(spacing: 0) {
                    GeometryReader { area in
                        ScrollView {
                            stack(step)
                                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { fit($0, in: area.size.height) }
                        }
                        .scrollIndicators(.hidden)
                        .scrollBounceBehavior(.basedOnSize)
                        .onChange(of: area.size.height) { _, height in fit(contentHeight, in: height) }
                    }
                    footer(divided: overflows)
                }
            }
        }
        .overlay(alignment: .topTrailing) {
            Button { closePaywall() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 34, height: 34)
                    .background(Palette.surface2, in: Circle())
            }
            .frame(width: 44, height: 44)
            .padding(.trailing, 12)
            .padding(.top, 8)
            .accessibilityLabel("Kapat")
        }
        .screenBackground()
        .toast($toast)
        .trackPricesFailed(source)
        .task { await purchases.loadProducts() }
        .onChange(of: purchases.isPro) { _, pro in if pro { closePaywall() } }
        .onChange(of: plan) { _, new in Analytics.send(.paywallPlanSelected(plan: new.signalName, source: source)) }
    }

    private func stack(_ step: Int) -> some View {
        VStack(spacing: compact(step) ? 8 : 14) { content(step) }
            .padding(.horizontal, 20)
            .padding(.top, compact(step) ? 40 : 46)
            .padding(.bottom, 4)
            .readableWidth(700)
            .frame(maxWidth: .infinity)
    }

    /// The last step is the small-screen layout: everything a little tighter.
    private func compact(_ step: Int) -> Bool { steps > 0 && step == steps - 1 }

    /// Takes the next smaller preview while the content is taller than its room.
    private func fit(_ content: CGFloat, in room: CGFloat) {
        contentHeight = content
        let tall = content > room + 1 && room > 0
        if tall && step < steps - 1 { step += 1 } else { overflows = tall }
    }

    /// The chosen plan's price in words, right under the button.
    private var billingLine: String? {
        guard let price = purchases.price(plan) else { return nil }
        let kind: PaywallText.Plan = switch plan {
        case .monthly: .monthly
        case .annual: .annual
        case .lifetime: .lifetime
        }
        return PaywallText.billing(kind, price: price, intro: purchases.yearlyIntro)
    }

    /// Under the button: what is billed and when (App Store guideline 3.1.2), two lines for
    /// every plan.
    private var legalNote: String {
        switch plan {
        case .lifetime:
            return "Tek seferlik ödeme; abonelik değildir, yenilenmez. Satın alımın Geri yükle ile her cihazına gelir."
        case .annual where YearlyPlanTexts.legal(purchases.yearlyIntro) != nil:
            return YearlyPlanTexts.legal(purchases.yearlyIntro) ?? ""
        case .annual where purchases.offersTrial:
            let price = purchases.price(.annual).map { "yılda \($0)" } ?? "yıllık ücret"
            return "7 gün deneme, sonra \(price). Deneme bitmeden en az 24 saat önce iptal edersen ücret alınmaz."
        case .annual, .monthly:
            return "Abonelik, dönem bitmeden en az 24 saat önce iptal edilmezse yenilenir. Ayarlar › Apple Kimliği › Abonelikler'den yönetilir."
        }
    }

    private func closePaywall() {
        if let paywallClose { paywallClose() } else { dismiss() }
    }

    private var scrolling: some View {
        ScrollView {
            VStack(spacing: 20) { content(0) }
                .padding(.horizontal, 20)
                .padding(.top, 56)
                .padding(.bottom, 12)
                .readableWidth(700)
                .background(GeometryReader { Color.clear.preference(key: PaywallContentHeightKey.self, value: $0.size.height) })
        }
        .scrollIndicators(.hidden)
        // In the iPad card the scroll area is as tall as its content (up to the card's maximum).
        .frame(maxHeight: card && contentHeight > 0 ? contentHeight : .infinity)
        .onPreferenceChange(PaywallContentHeightKey.self) { contentHeight = $0 }
    }

    private func footer(divided: Bool) -> some View {
        let tight = compact(step) && !typeSize.isAccessibilitySize
        return VStack(spacing: tight ? 4 : 6) {
            BuyButton(package: purchases.package(plan), title: steps > 0 && plan == .annual && purchases.offersTrial ? PaywallText.trialButton : purchases.ctaTitle(plan), height: tight ? 48 : 54, working: working) { Task { await buy() } }
            if let billingLine {
                Text(billingLine)
                    .font(KelimeFont.ui(13.5, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(Palette.ink)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text(legalNote)
                .font(KelimeFont.ui(11, relativeTo: .caption2))
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
                .lineLimit(2...)
                .fixedSize(horizontal: false, vertical: true)
            YDSPlanLink(trigger: source)
            LegalLinksRow { Task { await restore() } }
        }
        .padding(.horizontal, 20)
        .padding(.top, divided ? 12 : 6)
        .padding(.bottom, 6)
        .readableWidth(700)
        .background(divided ? Palette.background.opacity(0.97) : .clear, ignoresSafeAreaEdges: .all)
        .overlay(alignment: .top) { if divided { Rectangle().fill(Palette.line).frame(height: 1) } }
    }

    private func buy() async {
        guard let package = purchases.package(plan) else { return }
        working = true
        defer { working = false }
        switch await purchases.purchase(package, source: source) {
        case .purchased: dismiss()
        case .pending: toast = "Satın alma onay bekliyor"
        case .failed: toast = purchases.lastError
        case .cancelled: break
        }
    }

    private func restore() async {
        working = true
        defer { working = false }
        toast = purchases.restoreMessage(await purchases.restore())
    }
}

/// The features in the order that puts the paywall's reason first.
private func orderedFeatures(for trigger: PaywallTrigger) -> [PaywallView.Feature] {
    let focus: String? = switch trigger {
    case .lists: "lists"
    case .share: "share"
    case .examPlan: "exam"
    case .rotation: "rotation"
    case .personalPuzzle, .archive: "puzzle"
    case .discover: "discover"
    case .base, .moment, .trialEnded, .garden, .newyear, .ydsplan, .afterExam, .language: nil
    case .mistakes: "puzzle"
    }
    guard let focus else { return PaywallView.features }
    return PaywallView.features.filter { $0.id == focus } + PaywallView.features.filter { $0.id != focus }
}

private func isFocus(_ feature: PaywallView.Feature, _ trigger: PaywallTrigger) -> Bool {
    trigger != .base && orderedFeatures(for: trigger).first?.id == feature.id
}

/// Plan rows as on Ayarlar: one card, a radio per plan.
private struct PlanList: View {
    @Environment(AppModel.self) private var app
    @Binding var plan: PaywallPlan

    var body: some View {
        VStack(spacing: 0) {
            ForEach(Array(PaywallPlan.allCases.enumerated()), id: \.element) { index, option in
                if index > 0 { Divider().overlay(Palette.line) }
                Button { withAnimation(.snappy) { plan = option } } label: {
                    HStack(spacing: 12) {
                        Image(systemName: plan == option ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 22))
                            .foregroundStyle(plan == option ? Palette.accent : Palette.ink2.opacity(0.5))
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 6) {
                                Text(option.title).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .headline))
                                if option == .annual, let badge = app.purchases.savingBadge { SavingBadge(text: badge) }
                            }
                            Text(app.purchases.note(option)).font(KelimeFont.ui(12, relativeTo: .caption)).foregroundStyle(Palette.ink2)
                        }
                        Spacer()
                        PriceText(price: app.purchases.price(option))
                    }
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 64)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(plan == option ? .isSelected : [])
            }
        }
        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.line))
    }
}

/// Three plan tiles side by side; one under the other at very large text.
struct PlanTiles: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dynamicTypeSize) private var typeSize
    @Binding var plan: PaywallPlan
    var compact = false

    var body: some View {
        let layout = typeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: 14)) : AnyLayout(HStackLayout(spacing: 8))
        layout {
            ForEach(PaywallPlan.allCases, id: \.self) { option in
                let selected = plan == option
                Button { withAnimation(.snappy) { plan = option } } label: {
                    VStack(spacing: compact ? 3 : 6) {
                        Text(option.title).font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                        if option == .lifetime, app.purchases.campaignDiscounted, let campaign = app.purchases.campaign {
                            Text(app.purchases.lifetimeWasStoreText ?? campaign.lifetimeWas)
                                .font(KelimeFont.ui(12, relativeTo: .caption))
                                .strikethrough()
                                .foregroundStyle(Palette.ink2)
                        }
                        PriceText(price: app.purchases.price(option), size: 18)
                        Text(note(option))
                            .font(KelimeFont.ui(11, relativeTo: .caption2))
                            .foregroundStyle(Palette.ink2)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .foregroundStyle(Palette.ink)
                    .padding(.vertical, compact ? 8 : 14)
                    .padding(.horizontal, 6)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(selected ? Palette.accentSoft : Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(selected ? Palette.accent : Palette.line, lineWidth: selected ? 2 : 1))
                    .overlay(alignment: .top) {
                        if option == .annual, let badge = app.purchases.savingBadge { SavingBadge(text: badge).offset(y: -9) }
                        if option == .lifetime, let label = app.purchases.campaignDiscount { SavingBadge(text: label).offset(y: -9) }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 8)
    }

    private func note(_ plan: PaywallPlan) -> String {
        switch plan {
        case .monthly: "her ay"
        case .annual:
            YearlyPlanTexts.note(app.purchases.yearlyIntro)
                ?? app.purchases.annual?.storeProduct.localizedPricePerMonth.map { "ayda \($0)" } ?? "her yıl"
        case .lifetime: "tek ödeme"
        }
    }
}

private struct SavingBadge: View {
    let text: String

    var body: some View {
        Text(text)
            .font(KelimeFont.ui(10, weight: .bold))
            .foregroundStyle(Palette.greenInk)
            .padding(.vertical, 3)
            .padding(.horizontal, 7)
            .background(Palette.greenBackground, in: Capsule())
    }
}

private struct PriceText: View {
    @Environment(AppModel.self) private var app
    let price: String?
    var size: CGFloat = 17

    var body: some View {
        if let price {
            Text(price).font(KelimeFont.ui(size, weight: .bold, relativeTo: .headline)).minimumScaleFactor(0.7).lineLimit(1)
        } else if app.purchases.loadingProducts {
            ProgressView()
        } else {
            Text("—").font(KelimeFont.ui(size, weight: .bold)).foregroundStyle(Palette.ink2)
        }
    }
}

private struct Kicker: View {
    var text = "KİLİT KELİME PRO"

    var body: some View {
        Text(text)
            .font(KelimeFont.ui(12, weight: .bold, relativeTo: .caption))
            .tracking(1.2)
            .foregroundStyle(Palette.accent)
    }
}

func paywallSubtitle(_ trigger: PaywallTrigger) -> String {
    switch trigger {
    case .lists: "Ücretsizde bir listen var. Pro ile istediğin kadar liste oluştur."
    case .share: "Listeni linkle gönder ya da Keşfet'te herkese aç."
    case .rotation: "Kilit ekranında gün boyu daha çok kelime."
    case .personalPuzzle: "Zorlandığın ve öğrendiğin kelimelerden karışık bir bulmaca."
    case .archive: "Haftada 2 bulmaca ücretsiz. Pro ile kaçırdığın günlerin hepsini çöz."
    case .examPlan: "Sınav gününe kadar her gün kaç kelime çalışman gerektiğini görelim."
    case .discover: "Diğer öğrencilerin hazırladığı listeleri ekle; widget'ında dönsün."
    case .base, .ydsplan, .afterExam: "Kurs, sınav listeleri ve Hızlı Tekrar ücretsiz kalır; Pro bunlara ek özellikler açar."
    case .language: PaywallText.subtitle(Languages.extras.map { LanguageCount(language: $0, count: 0) })
    case .moment: "Birkaç gündür buradasın. Ücretsiz olan her şey öyle kalır; Pro daha fazlasını açar."
    case .trialEnded: "Ücretsiz olan her şey öyle kalır; Pro denemede kullandıklarını geri açar."
    case .garden: "Gece ve Sonbahar temaları Pro ile açılır; bahçen ve Gündüz teması ücretsiz."
    case .mistakes: "Zorlandığın kelimelerin hepsini tekrar et."
    case .newyear: "Ömür boyu Pro yılbaşına özel fiyatla."
    }
}

// MARK: - 1. Kelime kartı

/// "pro" as a word on Bugün's card, the features as its senses, plans in a segmented control.
struct WordCardPaywall: View {
    let request: AppRouter.PaywallRequest
    @Environment(AppModel.self) private var app
    @State private var plan: PaywallPlan = .annual

    var body: some View {
        PaywallFrame(plan: $plan) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("KİLİT KELİME PRO")
                        .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
                        .tracking(0.7)
                        .foregroundStyle(Palette.ink2)
                    Spacer()
                    Text("PRO")
                        .font(KelimeFont.ui(11, weight: .bold))
                        .foregroundStyle(Palette.onAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Palette.accent, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                }
                Text("pro").font(KelimeFont.english(64, relativeTo: .largeTitle)).tracking(-1.5)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Text("sıfat").font(KelimeFont.english(20, relativeTo: .title3)).italic().foregroundStyle(Palette.ink2)
                    Text(request.trigger == .base ? "bir adım önde; daha çok kelime, daha çok liste" : request.trigger.headline(deck: request.deck).lowercased(with: Locale(identifier: "tr_TR")))
                        .font(KelimeFont.ui(19, relativeTo: .title3))
                }
                Rectangle().fill(Palette.line).frame(height: 1).padding(.vertical, 4)
                Text("Every word sticks a little faster.").font(KelimeFont.english(21, relativeTo: .title3)).italic()
                Text(paywallSubtitle(request.trigger)).font(KelimeFont.ui(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(padding: 22)

            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(orderedFeatures(for: request.trigger).enumerated()), id: \.element.id) { index, feature in
                    if index > 0 { Rectangle().fill(Palette.line).frame(height: 1).padding(.leading, 44) }
                    HStack(alignment: .top, spacing: 14) {
                        Text("\(index + 1)")
                            .font(KelimeFont.english(20, relativeTo: .body))
                            .foregroundStyle(isFocus(feature, request.trigger) ? Palette.accent : Palette.ink2)
                            .frame(width: 30, alignment: .leading)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(feature.title).font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                            Text(feature.detail).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                        }
                    }
                    .foregroundStyle(Palette.ink)
                    .padding(.vertical, 11)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 4)

            VStack(spacing: 8) {
                SegmentedPicker(options: PaywallPlan.allCases, selection: $plan) { $0.title }
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(plan.title).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .headline))
                            if plan == .annual, let badge = app.purchases.savingBadge { SavingBadge(text: badge) }
                        }
                        Text(app.purchases.note(plan)).font(KelimeFont.ui(12, relativeTo: .caption)).foregroundStyle(Palette.ink2)
                    }
                    Spacer()
                    PriceText(price: app.purchases.price(plan), size: 22)
                }
                .foregroundStyle(Palette.ink)
                .surfaceCard(radius: 16, padding: 16)
            }
        }
    }
}

// MARK: - 2. Ayarlar listesi

/// The plainest: sections and rows exactly like Ayarlar.
struct SettingsPaywall: View {
    let request: AppRouter.PaywallRequest
    @State private var plan: PaywallPlan = .annual

    var body: some View {
        PaywallFrame(plan: $plan) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker()
                Text(request.trigger.headline(deck: request.deck))
                    .font(KelimeFont.ui(32, weight: .bold, relativeTo: .largeTitle))
                    .tracking(-0.6)
                Text(paywallSubtitle(request.trigger)).font(KelimeFont.ui(15, relativeTo: .subheadline)).foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, alignment: .leading)

            SettingsSection("PRO İLE GELENLER") {
                ForEach(Array(orderedFeatures(for: request.trigger).enumerated()), id: \.element.id) { index, feature in
                    if index > 0 { Divider().overlay(Palette.line) }
                    HStack(spacing: 12) {
                        Image(systemName: feature.symbol)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(Palette.accent)
                            .frame(width: 30, height: 30)
                            .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(feature.title).font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(Palette.ink)
                            Text(feature.detail).font(KelimeFont.ui(12, relativeTo: .caption)).foregroundStyle(Palette.ink2)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                }
            }
            SettingsSection("ÜCRETSİZ KALANLAR") {
                Text("Kurs ve bölümler · sınav listeleri · sınırsız Hızlı Tekrar · günün bulmacası · bir kendi listen · Keşfet'e göz atmak")
                    .font(KelimeFont.ui(13, relativeTo: .footnote))
                    .foregroundStyle(Palette.ink2)
                    .padding(16)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            VStack(alignment: .leading, spacing: 6) {
                Text("PLAN")
                    .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
                    .tracking(0.7)
                    .foregroundStyle(Palette.ink2)
                    .padding(.leading, 4)
                PlanList(plan: $plan)
            }
        }
    }
}

// MARK: - 4. Ücretsiz / Pro tablosu

/// What stays free and what Pro adds, side by side.
struct ComparePaywall: View {
    let request: AppRouter.PaywallRequest
    @State private var plan: PaywallPlan = .annual

    private let rows: [(String, String, String)] = [
        ("Kurs, bölümler ve hikâyeler", "✓", "✓"),
        ("Sınav listeleri (YDS, YÖKDİL, IELTS)", "✓", "✓"),
        ("Hızlı Tekrar", "Sınırsız", "Sınırsız"),
        ("Günün bulmacası", "✓", "✓"),
        ("Kendi listen", "1", "Sınırsız"),
        ("Keşfet'ten liste eklemek", "—", "✓"),
        ("Listeni paylaşmak", "—", "✓"),
        ("Widget'ta yeni kelime", "Günde 4", "Günde 24"),
        ("Sınav planı", "—", "✓"),
        ("Sana özel bulmaca ve arşiv", "—", "✓"),
    ]

    var body: some View {
        PaywallFrame(plan: $plan) {
            VStack(alignment: .leading, spacing: 6) {
                Kicker()
                Text(request.trigger.headline(deck: request.deck))
                    .font(KelimeFont.english(34, relativeTo: .largeTitle))
                    .tracking(-0.8)
                Text(paywallSubtitle(request.trigger)).font(KelimeFont.ui(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(spacing: 0) {
                HStack {
                    Spacer()
                    Text("Ücretsiz").frame(width: 70)
                    Text("Pro").foregroundStyle(Palette.accent).frame(width: 70)
                }
                .font(KelimeFont.ui(12, weight: .bold, relativeTo: .caption))
                .foregroundStyle(Palette.ink2)
                .padding(.horizontal, 14)
                .frame(minHeight: 40)
                ForEach(rows, id: \.0) { row in
                    Divider().overlay(Palette.line)
                    HStack {
                        Text(row.0).font(KelimeFont.ui(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink)
                        Spacer(minLength: 8)
                        cell(row.1, pro: false)
                        cell(row.2, pro: true)
                    }
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                }
            }
            .background(alignment: .trailing) {
                Rectangle().fill(Palette.accentSoft).frame(width: 70).padding(.trailing, 14)
            }
            .background(Palette.surface)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.line))

            PlanTiles(plan: $plan)
        }
    }

    private func cell(_ value: String, pro: Bool) -> some View {
        Group {
            switch value {
            case "✓": Image(systemName: "checkmark").fontWeight(.bold).foregroundStyle(pro ? Palette.accent : Palette.greenInk)
            case "—": Text("—").foregroundStyle(Palette.ink2.opacity(0.6))
            default: Text(value).font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption)).foregroundStyle(pro ? Palette.accent : Palette.ink2)
            }
        }
        .frame(width: 70)
    }
}

// MARK: - 5. Bulmaca

/// PRO spelled in a crossword grid; each feature is a clue.
struct PuzzlePaywall: View {
    let request: AppRouter.PaywallRequest
    @State private var plan: PaywallPlan = .annual
    @State private var revealed = 0
    /// WORDS down, PRO across its R; WIN and SET complete the grid.
    private let grid: [[Character?]] = [
        [nil, "W", "I", "N", nil],
        [nil, "O", nil, nil, nil],
        ["P", "R", "O", nil, nil],
        [nil, "D", nil, nil, nil],
        [nil, "S", "E", "T", nil],
    ]

    var body: some View {
        PaywallFrame(plan: $plan) {
            VStack(spacing: 18) {
                VStack(spacing: 3) {
                    ForEach(0..<grid.count, id: \.self) { row in
                        HStack(spacing: 3) {
                            ForEach(0..<grid[row].count, id: \.self) { column in
                                cell(grid[row][column], highlighted: row == 2 && column < 3, index: row * 5 + column)
                            }
                        }
                    }
                }
                VStack(spacing: 6) {
                    Text(request.trigger.headline(deck: request.deck))
                        .font(KelimeFont.english(32, relativeTo: .largeTitle))
                        .tracking(-0.8)
                        .multilineTextAlignment(.center)
                    Text(paywallSubtitle(request.trigger))
                        .font(KelimeFont.ui(14, relativeTo: .subheadline))
                        .foregroundStyle(Palette.ink2)
                        .multilineTextAlignment(.center)
                }
                .foregroundStyle(Palette.ink)
            }
            .task {
                for step in 1...25 {
                    try? await Task.sleep(for: .milliseconds(45))
                    withAnimation(.snappy) { revealed = step }
                }
            }

            VStack(alignment: .leading, spacing: 0) {
                Text("İPUÇLARI")
                    .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
                    .tracking(0.7)
                    .foregroundStyle(Palette.ink2)
                    .padding(.bottom, 8)
                ForEach(Array(orderedFeatures(for: request.trigger).enumerated()), id: \.element.id) { index, feature in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text("\(index + 1)").font(KelimeFont.ui(12, weight: .bold)).foregroundStyle(Palette.accent).frame(width: 18)
                        Text(feature.title).font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                            + Text(" · " + feature.detail).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                    }
                    .foregroundStyle(Palette.ink)
                    .padding(.vertical, 6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(radius: 18, padding: 16)

            PlanList(plan: $plan)
        }
    }

    private func cell(_ letter: Character?, highlighted: Bool, index: Int) -> some View {
        ZStack {
            if let letter {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(highlighted ? Palette.accent : Palette.surface)
                    .overlay(RoundedRectangle(cornerRadius: 6, style: .continuous).strokeBorder(highlighted ? .clear : Palette.line))
                Text(String(letter))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(highlighted ? Palette.onAccent : Palette.ink)
                    .opacity(index < revealed ? 1 : 0)
                    .scaleEffect(index < revealed ? 1 : 0.6)
            }
        }
        .frame(width: 42, height: 42)
        .accessibilityHidden(true)
    }
}

// MARK: - Presentation

/// iPad: the paywall is a phone-sized card centred on a dimmed, blurred app (a screen within the
/// screen), in both orientations and on iOS 17 and 18. It sits in a full-screen cover with a
/// clear background. The system slide is switched off (see `paywallPresentation`); the dim
/// layer fades in and the card rises, and both reverse on close.
private struct PaywallCardCover<Content: View>: View {
    let close: () -> Void
    @ViewBuilder let content: Content
    @State private var shown = false

    var body: some View {
        GeometryReader { geo in
            let margin: CGFloat = 24
            let width = min(520, max(320, geo.size.width - margin * 2))
            let height = min(860, geo.size.height * 0.88, geo.size.height - margin * 2)
            ZStack {
                // Swallows taps: tapping outside the card does nothing (the x closes it).
                Rectangle()
                    .fill(.ultraThinMaterial)
                    .overlay(Color.black.opacity(0.5))
                    .ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture {}
                    .opacity(shown ? 1 : 0)
                content
                    .environment(\.paywallCard, true)
                    .environment(\.paywallClose, closeAnimated)
                    .frame(width: width)
                    .frame(maxHeight: height)
                    .background(Palette.background)
                    .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .shadow(color: .black.opacity(0.35), radius: 30, y: 10)
                    .offset(y: shown ? 0 : 24)
                    .opacity(shown ? 1 : 0)
            }
            .frame(width: geo.size.width, height: geo.size.height)
        }
        .presentationBackground(.clear)
        .onAppear { withAnimation(.easeOut(duration: 0.3)) { shown = true } }
    }

    private func closeAnimated() {
        withAnimation(.easeIn(duration: 0.22)) { shown = false }
        Task {
            try? await Task.sleep(for: .milliseconds(230))
            close()
        }
    }
}

extension View {
    /// Presents the paywall. iPhone: the usual sheet. iPad: a centred card over a dimmed,
    /// blurred background (see `PaywallCardCover`), the same on iOS 17 and 18. The cover is
    /// presented and dismissed without the system animation (the binding is set with animations
    /// disabled); the card animates itself.
    @ViewBuilder
    func paywallPresentation<Item: Identifiable, Content: View>(
        item: Binding<Item?>, @ViewBuilder content: @escaping (Item) -> Content
    ) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            let quiet = Binding<Item?>(
                get: { item.wrappedValue },
                set: { value in
                    var t = Transaction(); t.disablesAnimations = true
                    withTransaction(t) { item.wrappedValue = value }
                })
            fullScreenCover(item: quiet) { value in
                PaywallCardCover(close: { quiet.wrappedValue = nil }) { content(value) }
            }
        } else {
            sheet(item: item) { content($0) }
        }
    }

    @ViewBuilder
    func paywallPresentation<Content: View>(
        isPresented: Binding<Bool>, @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        if UIDevice.current.userInterfaceIdiom == .pad {
            let quiet = Binding<Bool>(
                get: { isPresented.wrappedValue },
                set: { value in
                    var t = Transaction(); t.disablesAnimations = true
                    withTransaction(t) { isPresented.wrappedValue = value }
                })
            fullScreenCover(isPresented: quiet) {
                PaywallCardCover(close: { quiet.wrappedValue = false }) { content() }
            }
        } else {
            sheet(isPresented: isPresented, content: content)
        }
    }
}
