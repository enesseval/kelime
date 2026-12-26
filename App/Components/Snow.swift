import KelimeCore
import KelimeUI
import SwiftUI
import UIKit

// The snow of the campaign card and of the winter theme (docs/SYNC.md, 1.4.4 ekleri, madde 5 and 6).

extension EnvironmentValues {
    /// Cards wear snow. Off unless a screen belongs to the winter theme: rounds, paywalls,
    /// onboarding, the garden and widgets never set it.
    @Entry var winterCards = false
}

/// How snow lies on one edge of a view.
struct SnowCapStyle {
    /// The view's corner radius; the snow follows it.
    var radius: CGFloat
    /// How far the snow rises above the top edge, thinnest to thickest.
    var thinnest: CGFloat
    var thickest: CGFloat
    /// How far it reaches into the view; with its shadow no more than 2 pt.
    var inside: CGFloat = 1
    /// Cold blue in the light appearance, for a card lying on the cream page: white would be lost there.
    var frostInLight = false

    static func card(radius: CGFloat) -> SnowCapStyle { SnowCapStyle(radius: radius, thinnest: 4, thickest: 8) }
}

/// One cap's state. Lives with the view; leaving the screen brings the snow back.
@MainActor
@Observable
final class SnowModel {
    struct Flake {
        var x: CGFloat
        var y: CGFloat
        var born: TimeInterval
        var drift: CGFloat
        var size: CGFloat
    }

    static let columnWidth: CGFloat = 6
    static let flakeLife = 0.8

    var strip = SnowStrip(count: 0)
    var flakes: [Flake] = []
    /// Redraws every frame while true; still snow is a still picture.
    var animating = false
    /// Bumped to redraw once when the snow returns without animation.
    var redraw = 0
    @ObservationIgnored private var clock: Task<Void, Never>?
    @ObservationIgnored private var lastHaptic: TimeInterval = 0

    static var now: TimeInterval { Date.timeIntervalSinceReferenceDate }

    func fit(width: CGFloat) {
        let count = Int((width / Self.columnWidth).rounded(.up))
        if count != strip.count { strip = SnowStrip(count: count) }
    }

    /// Snow left under a finger at `x`.
    func hasSnow(x: CGFloat) -> Bool {
        let coverage = strip.coverage(at: Self.now, animated: !UIAccessibility.isReduceMotionEnabled)
        return SnowSweep.columns(x: x, width: Self.columnWidth, count: strip.count).contains { coverage[$0] > 0.05 }
    }

    /// The finger went from `from` to `to`. True when snow came off.
    @discardableResult
    func sweep(from: CGPoint, to: CGPoint, edge: CGFloat) -> Bool {
        let animated = !UIAccessibility.isReduceMotionEnabled
        let now = Self.now
        let steps = max(1, Int(abs(to.x - from.x) / (Self.columnWidth * 2)))
        var columns: Set<Int> = []
        for step in 0...steps {
            let x = from.x + (to.x - from.x) * CGFloat(step) / CGFloat(steps)
            columns.formUnion(SnowSweep.columns(x: x, width: Self.columnWidth, count: strip.count))
        }
        let fell = strip.brush(columns.sorted(), at: now, animated: animated)
        guard !fell.isEmpty else { return false }
        if now - lastHaptic >= 1 / SnowSweep.hapticsPerSecond {
            lastHaptic = now
            Haptics.light()
        }
        if animated {
            flakes.removeAll { now - $0.born > Self.flakeLife }
            for column in fell where column % 2 == 0 && flakes.count < 60 {
                flakes.append(Flake(x: (CGFloat(column) + 0.5) * Self.columnWidth, y: edge, born: now,
                                    drift: CGFloat.random(in: -10...10), size: CGFloat.random(in: 2...4)))
            }
        }
        runClock(animated: animated)
        return true
    }

    /// Draws while flakes fall, rests through the wait, draws while the snow grows back.
    private func runClock(animated: Bool) {
        clock?.cancel()
        animating = animated
        clock = Task { [weak self] in
            if animated {
                try? await Task.sleep(for: .seconds(Self.flakeLife + 0.1))
                guard !Task.isCancelled else { return }
                self?.animating = false
            }
            try? await Task.sleep(for: .seconds(SnowStrip.regrowDelay - (animated ? Self.flakeLife + 0.1 : 0)))
            guard !Task.isCancelled, let self else { return }
            if animated, let full = strip.fullTime() {
                animating = true
                try? await Task.sleep(for: .seconds(max(0, full - Self.now) + 0.1))
                guard !Task.isCancelled else { return }
                animating = false
                flakes = []
            }
            redraw += 1
        }
    }

    func reset() {
        clock?.cancel()
        animating = false
        flakes = []
        strip = SnowStrip(count: strip.count)
        redraw += 1
    }
}

/// The drawing: the lying snow with its bluish underside, falling flakes, and a few flakes landing
/// while it grows back. Never takes touches and is hidden from VoiceOver.
private struct SnowLayer: View {
    let model: SnowModel
    let id: String
    let style: SnowCapStyle
    /// Room around the view's top edge for flakes.
    static let fallRoom: CGFloat = 40

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 30, paused: !model.animating)) { timeline in
            // `redraw` and the timeline's date make SwiftUI draw again.
            let tick = model.animating ? timeline.date.timeIntervalSinceReferenceDate : Double(model.redraw)
            Canvas { context, size in
                draw(context, size: size, tick: tick)
            }
        }
        .frame(height: style.thickest + style.inside + Self.fallRoom)
        .offset(y: -style.thickest)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func draw(_ context: GraphicsContext, size: CGSize, tick _: TimeInterval) {
        let width = size.width
        let count = Int((width / SnowModel.columnWidth).rounded(.up))
        guard count > 0 else { return }
        let now = SnowModel.now
        let coverage = model.strip.count == count
            ? model.strip.coverage(at: now, animated: !UIAccessibility.isReduceMotionEnabled)
            : Array(repeating: 1, count: count)
        let shape = SnowShape.profile(id: id, count: count)
        let top = style.thickest

        // Snow lying on the edge: it rises above the card, follows the rounded corners and thins
        // out to nothing before the edge turns down the side.
        var upper: [CGPoint] = [], lower: [CGPoint] = []
        let r = style.radius
        let start = r * 0.3, end = max(width - r * 0.3, start)
        for i in 0...count {
            let x = min(max(CGFloat(i) * SnowModel.columnWidth, start), end)
            let column = min(i, count - 1)
            let near = max(i - 1, 0)
            let amount = CGFloat((coverage[column] + coverage[near]) / 2)
            let edge = min(x, width - x)
            // The card's rounded top edge at this x.
            let dip = edge < r ? r - (r * r - (r - edge) * (r - edge)).squareRoot() : 0
            let taper = max(0, min(1, (edge - start) / max(r * 0.9, 1)))
            let rise = CGFloat(SnowShape.rise(shape[column], from: Double(style.thinnest), to: Double(style.thickest)))
            let base = top + dip
            upper.append(CGPoint(x: x, y: base - rise * taper.squareRoot() * amount))
            lower.append(CGPoint(x: x, y: base + style.inside * taper * amount))
        }

        var path = Path()
        path.addLines(upper + lower.reversed())
        path.closeSubpath()
        // The bluish underside first, the white snow over it.
        context.fill(path.offsetBy(dx: 0, dy: 1), with: .color(Color(light: 0xC4D8EE, dark: 0x9FB6D0)))
        context.fill(path, with: .color(Color(light: style.frostInLight ? 0xDCE9F5 : 0xFFFFFF, dark: 0xF4F8FD)))
        context.stroke(path, with: .color(Color(light: style.frostInLight ? 0xB9CDE0 : 0xC4D8EE, dark: 0xDCE9F5)),
                       lineWidth: style.frostInLight ? 0.75 : 0.5)

        let white = Color(light: 0xFFFFFF, dark: 0xF4F8FD), blue = Color(light: 0xB7CCE4, dark: 0xF4F8FD)
        func flake(_ x: CGFloat, _ y: CGFloat, _ d: CGFloat, _ opacity: Double) {
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d + 1, height: d + 1)), with: .color(blue.opacity(opacity)))
            context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(white.opacity(opacity)))
        }
        for f in model.flakes {
            let age = now - f.born
            guard age >= 0, age < SnowModel.flakeLife else { continue }
            let t = CGFloat(age / SnowModel.flakeLife)
            flake(f.x + f.drift * t, top + f.y + 30 * t * t, f.size, 1 - Double(t))
        }
        // While it grows back, a few flakes come down onto the bare places.
        if model.animating, !model.strip.isFull(at: now) {
            let bare = coverage.indices.filter { coverage[$0] > 0.02 && coverage[$0] < 0.98 }
            for n in 0..<min(4, bare.count) {
                let t = (now * 1.3 + Double(n) * 0.27).truncatingRemainder(dividingBy: 1)
                let column = bare[(n * 7 + Int(now * 1.3 + Double(n) * 0.27) * 5) % bare.count]
                flake((CGFloat(column) + 0.5) * SnowModel.columnWidth, top - 14 + 14 * CGFloat(t), 2.5, t)
            }
        }
    }
}

/// Puts a pan recognizer on the enclosing scroll view for drags that start on this view's snow.
/// The view itself takes no touches, so taps reach the card or button as before; the page's own
/// pans wait for it and get the drag as soon as it turns out to be vertical.
private struct SnowSweeper: UIViewRepresentable {
    let model: SnowModel
    let style: SnowCapStyle
    var onSweep: () -> Void

    func makeUIView(context: Context) -> Anchor { Anchor() }

    func updateUIView(_ view: Anchor, context: Context) {
        view.model = model
        view.style = style
        view.onSweep = onSweep
    }

    static func dismantleUIView(_ view: Anchor, coordinator: ()) { view.detach() }

    final class Anchor: UIView, UIGestureRecognizerDelegate {
        var model: SnowModel?
        var style = SnowCapStyle.card(radius: 0)
        var onSweep: () -> Void = {}
        private var pan: UIPanGestureRecognizer?
        private var last = CGPoint.zero

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            isAccessibilityElement = false
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("not used") }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            detach()
            guard window != nil else { return }
            let pan = UIPanGestureRecognizer(target: self, action: #selector(panned))
            pan.maximumNumberOfTouches = 1
            pan.delegate = self
            host?.addGestureRecognizer(pan)
            self.pan = pan
        }

        func detach() {
            if let pan { pan.view?.removeGestureRecognizer(pan) }
            pan = nil
        }

        /// The scroll view this lies in, else its screen's view (a sheet without scrolling).
        private var host: UIView? {
            var view = superview
            var responder: UIResponder? = self
            while let current = view {
                if current is UIScrollView { return current }
                view = current.superview
            }
            while let current = responder {
                if let controller = current as? UIViewController { return controller.view }
                responder = current.next
            }
            return nil
        }

        /// The band a finger can reach the snow in.
        private var reach: CGRect {
            let radius = CGFloat(SnowSweep.radius)
            return CGRect(x: 0, y: -style.thickest - radius, width: bounds.width,
                          height: style.thickest + style.inside + radius * 2)
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            let point = touch.location(in: self)
            guard reach.contains(point), touch.location(in: nil).x > CGFloat(SnowSweep.backSwipeEdge),
                  model?.hasSnow(x: point.x) == true else { return false }
            // A sideways scroller keeps its own drag.
            var view = touch.view
            while let current = view, current !== recognizer.view {
                if let scroll = current as? UIScrollView, scroll.contentSize.width > scroll.bounds.width + 1 { return false }
                view = current.superview
            }
            return true
        }

        override func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let move = pan.translation(in: self)
            return SnowSweep.starts(dx: move.x, dy: move.y)
        }

        func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer) -> Bool {
            // The page's scroll (and the swipe back on iOS 26) wait until this one says no.
            other is UIPanGestureRecognizer && other.view !== nil && !(other.delegate is Anchor)
        }

        @objc private func panned(_ pan: UIPanGestureRecognizer) {
            guard let model, pan.state == .began || pan.state == .changed else { return }
            let point = pan.location(in: self)
            if pan.state == .began {
                let move = pan.translation(in: self)
                last = CGPoint(x: point.x - move.x, y: point.y - move.y)
                Haptics.prepare()
            }
            if reach.contains(point), model.sweep(from: last, to: point, edge: 0) { onSweep() }
            last = point
        }
    }
}

private struct SnowCap: ViewModifier {
    let id: String
    let style: SnowCapStyle
    var onSweep: () -> Void
    @State private var model = SnowModel()
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
            .background {
                GeometryReader { geo in
                    SnowSweeper(model: model, style: style, onSweep: onSweep)
                        .onAppear { model.fit(width: geo.size.width) }
                        .onChange(of: geo.size.width) { _, width in model.fit(width: width) }
                }
            }
            .overlay(alignment: .top) { SnowLayer(model: model, id: id, style: style) }
            .onDisappear { model.reset() }
            .onChange(of: scenePhase) { _, phase in if phase == .background { model.reset() } }
    }
}

private struct WinterCardSnow: ViewModifier {
    let id: String
    let radius: CGFloat
    @Environment(\.winterCards) private var winter

    func body(content: Content) -> some View {
        if winter {
            content.modifier(SnowCap(id: id, style: .card(radius: radius), onSweep: {}))
        } else {
            content
        }
    }
}

extension View {
    /// Snow that can be brushed away, whatever the theme (the campaign card).
    func snowCap(id: String, style: SnowCapStyle, onSweep: @escaping () -> Void = {}) -> some View {
        modifier(SnowCap(id: id, style: style, onSweep: onSweep))
    }

    /// The winter theme's snow on a card's top edge; `id` fixes its shape.
    func winterSnow(id: String, radius: CGFloat) -> some View {
        modifier(WinterCardSnow(id: id, radius: radius))
    }

    /// 18 slow flakes behind a tab's header, in the winter theme.
    func winterSky() -> some View { modifier(WinterSky()) }
}

private struct WinterSky: ViewModifier {
    @Environment(\.winterCards) private var winter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.background(alignment: .top) {
            if winter, !reduceMotion { Snowfall() }
        }
    }
}

/// The falling snow's own time. Its display link is in the default run loop mode only, so it stands
/// still while a page is being scrolled (the fall made scrolling stutter) and goes on from there.
@MainActor @Observable private final class SnowfallClock {
    private(set) var time: TimeInterval = 0
    @ObservationIgnored private var link: CADisplayLink?
    @ObservationIgnored private var last: CFTimeInterval?

    func run(_ on: Bool) {
        guard on != (link != nil) else { return }
        link?.invalidate()
        link = nil
        last = nil
        guard on else { return }
        let link = CADisplayLink(target: self, selector: #selector(step))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: 30, preferred: 30)
        link.add(to: .main, forMode: .default)
        self.link = link
    }

    @objc private func step(_ link: CADisplayLink) {
        // Capped, so the flakes do not jump by the time a scroll took.
        if let last { time += min(link.timestamp - last, 1.0 / 20) }
        last = link.timestamp
    }
}

struct Snowfall: View {
    var height: CGFloat = 220
    @Environment(\.scenePhase) private var scenePhase
    @State private var visible = false
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var clock = SnowfallClock()

    var body: some View {
        Group {
            // Read outside the canvas, so each step draws it again.
            let time = clock.time
            Canvas { context, size in
                for i in 0..<18 {
                    let h = GardenLayout.hash("flake\(i)")
                    func unit(_ shift: UInt64) -> Double { Double((h >> shift) & 0xFFFF) / 65535 }
                    let d = 2 + 2 * unit(0)
                    let speed = 9 + 11 * unit(16)
                    let y = (unit(32) * height + time * speed).truncatingRemainder(dividingBy: height)
                    let x = unit(48) * size.width + sin(time * 0.5 + Double(i)) * 6
                    // Fades out towards the bottom of the band.
                    let opacity = (0.25 + 0.25 * unit(8)) * min(1, (height - y) / 40)
                    context.fill(Path(ellipseIn: CGRect(x: x, y: y, width: d, height: d)), with: .color(.white.opacity(opacity)))
                }
            }
        }
        .frame(height: height)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .onAppear { visible = true }
        .onDisappear { visible = false }
        .onChange(of: visible && !lowPower && scenePhase == .active, initial: true) { _, falls in clock.run(falls) }
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: DispatchQueue.main)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }
}

/// Draws the whole app dark while the winter theme is switched on, in one place: the windows carry
/// the style, so sheets, covers, bars and alerts follow, and `.unspecified` gives the phone's look back
/// at once. The phone's own appearance is read from the window scene, which the override does not touch.
struct AppearanceControl: UIViewRepresentable {
    let forceDark: Bool
    let onSystemDark: (Bool) -> Void

    func makeUIView(context: Context) -> Probe { Probe() }

    func updateUIView(_ view: Probe, context: Context) {
        view.forceDark = forceDark
        view.onSystemDark = onSystemDark
        view.apply()
    }

    final class Probe: UIView {
        var forceDark = false
        var onSystemDark: (Bool) -> Void = { _ in }
        private var registration: (any UITraitChangeRegistration)?
        private weak var observed: UIWindowScene?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            isUserInteractionEnabled = false
            apply()
        }

        override init(frame: CGRect) {
            super.init(frame: frame)
            // Puts the style back if a screen with its own scheme reset the window's.
            _ = registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (probe: Probe, _: UITraitCollection) in probe.apply() }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("not used") }

        func apply() {
            guard let scene = window?.windowScene else { return }
            if observed !== scene {
                observed = scene
                registration = scene.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { [weak self] (_: UIWindowScene, _: UITraitCollection) in
                    self?.report()
                }
            }
            let style: UIUserInterfaceStyle = forceDark ? .dark : .unspecified
            for window in scene.windows where window.overrideUserInterfaceStyle != style {
                window.overrideUserInterfaceStyle = style
            }
            report()
        }

        /// After the current view update: the model must not change inside it.
        private func report() {
            guard let style = observed?.traitCollection.userInterfaceStyle else { return }
            DispatchQueue.main.async { [onSystemDark] in onSystemDark(style == .dark) }
        }
    }
}

/// The one-time card for a light phone.
struct WinterOfferCard: View {
    let onOpen: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "snowflake")
                    .font(KelimeFont.ui(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Palette.accent)
                    .accessibilityHidden(true)
                Text(WinterTheme.offerTitle)
                    .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onClose) {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.ink2)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Kapat")
                .padding(.top, -12).padding(.trailing, -12)
            }
            Text(WinterTheme.offerText)
                .font(KelimeFont.ui(14, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Button(WinterTheme.offerButton, action: onOpen)
                .buttonStyle(PrimaryButtonStyle(height: 44))
        }
        .foregroundStyle(Palette.ink)
        .surfaceCard(snow: false)
    }
}

extension AppModel {
    var winterOn: Bool {
        WinterTheme.isOn(today: clock.today, choice: winterChoice, systemDark: systemDark, storeShots: DevScreen.isShots)
    }

    var forcesDark: Bool {
        // `dataVersion` rises when the app comes to the front, so the season ends without a restart.
        _ = dataVersion
        return WinterTheme.forcesDark(today: clock.today, choice: winterChoice, storeShots: DevScreen.isShots)
    }

    /// The switch in Profil and the card's "Aç".
    func setWinterTheme(_ on: Bool) {
        winterChoice = on
        UserDefaults.standard.set(on, forKey: Self.winterThemeKey)
    }

    var winterOfferDue: Bool {
        // The reminder goes first: not on a day it was or is on screen, nor before WidgetKit answered.
        let reminderToday = widgetPresent == nil || showsWidgetPrompt || widgetPrompt.shownDays.contains(clock.today)
        return !welcomeThisLaunch && WinterTheme.offerDue(today: clock.today, choice: winterChoice, systemDark: systemDark,
                                    closed: winterOfferClosed, widgetReminderToday: reminderToday,
                                    storeShots: DevScreen.isShots)
    }

    func noteWinterOfferShown() {
        guard router.tab == .today, router.todayPath.isEmpty,
              !UserDefaults.standard.bool(forKey: "winter.offerShown") else { return }
        UserDefaults.standard.set(true, forKey: "winter.offerShown")
        Analytics.signal("winter.offer", ["action": "shown"])
    }

    /// The offer is done with, without a choice.
    func hideWinterOffer() {
        winterOfferClosed = true
        UserDefaults.standard.set(true, forKey: Self.winterOfferKey)
    }

    func closeWinterOffer(open: Bool) {
        hideWinterOffer()
        if open { setWinterTheme(true) }
        Analytics.signal("winter.offer", ["action": open ? "on" : "dismissed"])
    }
}
