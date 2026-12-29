import KelimeCore
import KelimeUI
import SwiftUI
import UIKit

/// The app's side of `ShareMomentPolicy`: state in UserDefaults (like `PaywallMoment` and
/// `ReviewAsk`), the setting, signals and the share sheet's result.
enum ShareMoments {
    static let enabledKey = "shareMoments.enabled"
    private static let stateKey = "shareMoments.state"
    private static let installKey = "shareMoments.installDay"

    static var enabled: Bool {
        get { UserDefaults.standard.object(forKey: enabledKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey: enabledKey) }
    }

    static func load() -> ShareMomentState {
        guard let data = UserDefaults.standard.data(forKey: stateKey),
              let state = try? JSONDecoder().decode(ShareMomentState.self, from: data) else { return ShareMomentState() }
        return state
    }

    static func save(_ state: ShareMomentState) {
        UserDefaults.standard.set(try? JSONEncoder().encode(state), forKey: stateKey)
    }

    /// The first day this install opened the app (an update counts from its first launch).
    static func installDay(today: LocalDate) -> LocalDate {
        let defaults = UserDefaults.standard
        if let raw = defaults.string(forKey: installKey), let day = LocalDate(string: raw) { return day }
        defaults.set(today.string, forKey: installKey)
        return today
    }

    /// Call once at launch. An update from an older version moves the install day back to the
    /// oldest day the database knows (first study or answer), so it is not counted as new.
    static func noteLaunch(today: LocalDate, earliest: LocalDate? = nil) {
        let first = installDay(today: today)
        if let earliest, earliest < first { UserDefaults.standard.set(earliest.string, forKey: installKey) }
    }

    static func promptedToday(today: LocalDate) -> Bool { load().promptedToday(today) }

    private static func day(of date: Date?) -> LocalDate? { date.map { LocalDate($0, calendar: .current) } }

    /// The offer for the result screen that is opening, or nil.
    static func evaluate(_ facts: ShareMomentFacts, today: LocalDate, inOnboarding: Bool) -> ShareMomentOffer? {
        let defaults = UserDefaults.standard
        let context = ShareMomentPolicy.Context(
            today: today, installDay: installDay(today: today), inOnboarding: inOnboarding, enabled: enabled,
            // The goal card on Bugün wins over a share prompt the same day.
            paywallShownToday: day(of: defaults.object(forKey: "paywall.lastShown") as? Date) == today || GoalCardState.shownToday(today),
            ratingShownToday: day(of: defaults.object(forKey: "reviewAsk.last") as? Date) == today)
        var state = load()
        let offer = ShareMomentPolicy.evaluate(facts, context: context, state: &state)
        save(state)
        if let offer { Analytics.signal("share.prompt.shown", ["moment": offer.moment.rawValue]) }
        return offer
    }

    /// "Şimdi değil".
    static func dismissed(_ offer: ShareMomentOffer, today: LocalDate) {
        var state = load()
        ShareMomentPolicy.noteDismissed(&state, today: today)
        save(state)
        Analytics.signal("share.prompt.dismissed", ["moment": offer.moment.rawValue])
    }

    /// The share sheet was cancelled: counts as a dismissal, sends nothing.
    static func cancelled(today: LocalDate) {
        var state = load()
        ShareMomentPolicy.noteDismissed(&state, today: today)
        save(state)
    }

    static func completed(kind: String, moment: String, activity: UIActivity.ActivityType?) {
        var state = load()
        ShareMomentPolicy.noteCompleted(&state)
        save(state)
        Analytics.signal("share.completed", ["kind": kind, "moment": moment, "target": target(activity)])
    }

    /// `instagram`, `whatsapp`, `x`, `telegram`, `messages`, `copy`, `save`, `other`.
    static func target(_ activity: UIActivity.ActivityType?) -> String {
        let raw = (activity?.rawValue ?? "").lowercased()
        if raw.contains("instagram") { return "instagram" }
        if raw.contains("whatsapp") { return "whatsapp" }
        if raw.contains("twitter") || raw.hasSuffix(".x") || raw.contains("com.atebits") { return "x" }
        if raw.contains("telegram") || raw.contains("ph.telegra") { return "telegram" }
        if raw.contains("message") { return "messages" }
        if activity == .copyToPasteboard { return "copy" }
        if activity == .saveToCameraRoll { return "save" }
        return "other"
    }

    /// Card kind for `share.card` and `share.completed`.
    static func kind(_ moment: ShareMoment) -> String {
        switch moment {
        case .streak, .listDone, .exam, .words: "Kilometre taşı"
        case .weekly: "Haftalık özet"
        case .puzzle: "Bulmaca sonucu"
        case .round: "Sonuç"
        }
    }
}

/// The system share sheet with the result of the share.
struct ActivitySheet: UIViewControllerRepresentable {
    let items: [Any]
    /// Called when the sheet closes: the chosen activity, or nil when it was cancelled.
    var onFinish: (_ completed: Bool, _ activity: UIActivity.ActivityType?) -> Void = { _, _ in }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { activity, completed, _, _ in onFinish(completed, activity) }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// Share text of a manual share: summary, pitch and the link with its source.
@MainActor
func shareText(summary: String, source: String) -> String {
    LearnedWording.apply(ShareLinkBuilder.text(summary: summary, source: source, code: InviteManager.cachedCode))
}

/// A 9:16 milestone card in the look of the streak card: small label, big number, one line.
struct MilestoneShareCard: View {
    let offer: ShareMomentOffer
    let style: ShareCardStyle

    private var label: String {
        switch offer.moment {
        case .streak: "SERİ"
        case .words: "KELİME"
        case .exam: offer.name ?? ""
        default: "LİSTE"
        }
    }

    private var line: String {
        switch offer.moment {
        case .streak: "gün üst üste"
        case .words: "kelime öğrendim"
        case .exam: "\(offer.name ?? "") kelimesi öğrendim"
        default: "\(Self.shortened(offer.name ?? "")) tamam"
        }
    }

    /// 24 characters at most, then "…".
    static func shortened(_ name: String) -> String {
        name.count > 24 ? String(name.prefix(23)) + "…" : name
    }

    var body: some View {
        ShareFrame(style: style) {
            Spacer().frame(height: 40)
            Text(label)
                .font(KelimeFont.ui(14, weight: .bold))
                .tracking(1.4)
                .foregroundStyle(Palette.ink2)
            Text("\(offer.number)")
                .font(KelimeFont.english(140))
                .tracking(-4)
                .minimumScaleFactor(0.5)
                .lineLimit(1)
                .padding(.top, 4)
            Text(line).font(KelimeFont.ui(22, weight: .semibold))
        }
    }
}

/// The inline card on a result screen (not a modal): the moment's title, a line, "Paylaş" and
/// "Şimdi değil". `card` draws the share image for moments that are not milestones.
struct ShareMomentCard: View {
    @Environment(AppModel.self) private var model
    var card: ((ShareCardStyle) -> AnyView)?
    @State private var items: [Any]?

    var body: some View {
        if let offer = model.router.shareOffer {
            VStack(alignment: .leading, spacing: 12) {
                Text(offer.title)
                    .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                Text(ShareMomentOffer.subtitle)
                    .font(KelimeFont.ui(14, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 12) {
                    Button("Paylaş") { share(offer) }
                        .buttonStyle(PrimaryButtonStyle(height: 44))
                    Button("Şimdi değil") {
                        ShareMoments.dismissed(offer, today: model.clock.today)
                        model.router.shareOffer = nil
                    }
                    .font(KelimeFont.ui(15, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink2)
                    .frame(minHeight: 44)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .surfaceCard(padding: 16)
            .sheet(isPresented: Binding(get: { items != nil }, set: { if !$0 { items = nil } })) {
                ActivitySheet(items: items ?? []) { completed, activity in
                    if completed {
                        ShareMoments.completed(kind: ShareMoments.kind(offer.moment), moment: offer.moment.rawValue, activity: activity)
                    } else {
                        ShareMoments.cancelled(today: model.clock.today)
                    }
                    model.router.shareOffer = nil
                }
                .presentationDetents([.medium, .large])
            }
        }
    }

    @MainActor private func share(_ offer: ShareMomentOffer) {
        Analytics.signal("share.prompt.tapped", ["moment": offer.moment.rawValue])
        Analytics.signal("share.card", ["kind": ShareMoments.kind(offer.moment), "moment": offer.moment.rawValue])
        let style = ShareCardStyle.light
        let content: AnyView = card?(style) ?? AnyView(MilestoneShareCard(offer: offer, style: style))
        let renderer = ImageRenderer(content: content)
        renderer.scale = 3
        let text = shareText(summary: offer.summary, source: offer.moment.rawValue)
        var shared: [Any] = []
        if let image = renderer.uiImage { shared.append(image) }
        shared.append(text)
        items = shared
    }
}
