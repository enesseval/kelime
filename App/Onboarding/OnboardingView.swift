import KelimeCore
import KelimeUI
import SwiftUI

/// Six onboarding steps: welcome, the garden, level, the goal, where the learner heard of the app and the widget. The reminder is asked later, after the
/// first good moment (see ReminderAsk), where a yes is far more likely.
struct OnboardingView: View {
    @Environment(AppModel.self) private var app

    enum Step: Int, CaseIterable {
        // `language` comes after `garden` but stands last, so the other steps keep their numbers in the signal.
        case welcome, garden, level, goal, source, widget, language

        var signalNumber: Int { self == .language ? 8 : rawValue + 1 }
    }

    @State private var step: Step = .welcome
    @State private var enteringCode = false
    @State private var goal = GoalDraft()
    @State private var choices = OnboardingChoices(level: .a1)
    /// Levels with units; the others are shown as coming soon.
    @State private var levels: [CEFRLevel] = [.a1]
    @State private var finishing = false
    /// Level cards come in one after another.
    @State private var levelsShown = false
    @State private var showHomeSteps = false
    @State private var showPlacement = false
    /// Steps already reported as `onboarding.step`, and whether the placement test was opened.
    @State private var reportedSteps: Set<Step> = []
    @State private var placementOpened = false
    /// The language question is asked only in a build with words of another language.
    @State private var extraLanguages: [Language] = []
    @State private var language: LearningLanguage = .en

    private var steps: [Step] {
        var steps: [Step] = [.welcome, .garden]
        if !extraLanguages.isEmpty { steps.append(.language) }
        // Level and exam questions belong to English.
        if language.hasEnglish { steps += [.level, .goal] }
        return steps + [.source, .widget]
    }

    var body: some View {
        ZStack {
            // The film draws its own sky; the steps after it keep one that follows the evening.
            if step != .welcome {
                OnboardingSky(hour: skyHour).animation(.easeInOut(duration: 1), value: skyHour)
            }
            VStack(spacing: 0) {
                if step != .welcome { topBar }
                Group {
                    switch step {
                    case .welcome: welcome
                    case .garden: gardenIntro
                    case .language: languagePage
                    case .level: level
                    case .goal: goalPage
                    case .source: sourcePage
                    case .widget: widgetGuide
                    }
                }
                .transition(.asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity))
            }
        }
        .background(Color.black)
        .preferredColorScheme(.dark)
        .animation(.snappy, value: step)
        .onAppear {
            // `-devscreen goal` (DevTools only): opens the goal page with YDS picked.
            if DevScreen.requested == "goal" { step = .goal; goal.select(.yds) }
        }
        .sheet(isPresented: $enteringCode) { InviteCodeEntryView().environment(app).presentationDetents([.medium]) }
        .onChange(of: step, initial: true) { old, new in
            // Leaving the level step without opening the test: it was skipped before it began.
            if old == .level, new == .goal, !placementOpened { Analytics.send(.placementSkipped(at: 0)) }
            ScreenLog.note("onboarding.\(new)")
            guard reportedSteps.insert(new).inserted else { return }
            Analytics.send(.onboardingStep(new.signalNumber, name: "\(new)"))
        }
        .task {
            #if DEBUG
            // Screenshots of one step: launch with `-onboardingStep widget` (Debug only).
            if let name = UserDefaults.standard.string(forKey: "onboardingStep"),
               let start = Step.allCases.first(where: { "\($0)" == name }) {
                step = start
            }
            #endif
            extraLanguages = await app.read { db in try LanguageDeck.available(db: db) } ?? []
            levels = await app.read { db in try Curriculum.levels(db: db) } ?? [.a1]
            if !levels.contains(choices.level), let first = levels.first { choices.level = first }
        }
    }

    // MARK: - Chrome

    private var topBar: some View {
        HStack {
            Button { go(-1) } label: {
                Image(systemName: "chevron.left").font(.system(size: 17, weight: .semibold)).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Geri")
            Spacer()
            HStack(spacing: 6) {
                ForEach(Array(steps.dropFirst().enumerated()), id: \.element) { index, s in
                    Capsule()
                        .fill(index + 1 <= position ? Palette.accent : Palette.surface2)
                        .frame(width: s == step ? 22 : 8, height: 8)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Adım \(position) / \(steps.count - 1)"))
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .foregroundStyle(Palette.ink)
        .padding(.horizontal, 8)
    }

    /// The sky of each step: dusk while choosing, night for the widget.
    private var skyHour: Double {
        switch step {
        case .welcome, .garden, .language, .level, .goal, .source: return 18.6
        case .widget: return 21
        }
    }

    /// The current step's place in this learner's steps (the intro is 0).
    private var position: Int { steps.firstIndex(of: step) ?? 0 }

    private func go(_ delta: Int) {
        let index = position + delta
        guard steps.indices.contains(index) else { return }
        var next = steps[index]
        // An invite code used before this page already says where the learner came from.
        if next == .source, app.invite.claimed {
            OnboardingSource.record(.invite)
            next = steps.indices.contains(index + delta) ? steps[index + delta] : next
        }
        step = next
    }

    // MARK: - Language

    private var languagePage: some View {
        page(title: LearningLanguage.question, subtitle: LearningLanguage.questionHint) {
            VStack(spacing: 10) {
                ForEach([Language.english] + extraLanguages, id: \.code) { option in
                    let picked = language.has(option.code)
                    Button {
                        // At least one stays picked.
                        if !picked || language.codes.count > 1 { language = language.with(option.code, on: !picked) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(option.name).font(KelimeFont.ui(17, weight: .semibold, relativeTo: .body))
                                if option != .english {
                                    Text(option.levels).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                                }
                            }
                            Spacer()
                            Image(systemName: picked ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 22))
                                .foregroundStyle(picked ? Palette.accent : Palette.ink2)
                                .accessibilityHidden(true)
                        }
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 64)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(picked ? Palette.accent : Palette.line, lineWidth: picked ? 2 : 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(picked ? .isSelected : [])
                }
            }
        } footer: {
            // Saved as it is answered: the last page's preview shows the language picked.
            Button("Devam") {
                Task {
                    await app.setLearningLanguage(language, signal: false)
                    go(1)
                }
            }
            .buttonStyle(PrimaryButtonStyle(height: 54))
        }
    }

    // MARK: - 4 Goal

    private var goalPage: some View {
        page(title: "İlerlemeni sana göre ayarlayalım",
             subtitle: "Hedefini seç; kelime listeni, Bugün ekranını ve geri sayımını buna göre hazırlayalım.") {
            GoalPicker(draft: $goal, glass: true, onNoDate: { saveGoal() })
        } footer: {
            Button("Benim için hazırla") { saveGoal() }
            .buttonStyle(PrimaryButtonStyle(height: 54))
        }
    }

    // MARK: - 5 Source

    private var sourcePage: some View {
        page(title: "Son bir soru: bizi nereden duydun?",
             subtitle: "Seni buraya getiren yolu bilmek, senin gibi daha çok kişiye ulaşmamızı sağlar.") {
            VStack(spacing: 10) {
                ForEach(HeardFrom.options, id: \.value) { option in
                    Button { chooseSource(option.value) } label: {
                        HStack {
                            Text(option.label).font(KelimeFont.ui(17, weight: .semibold, relativeTo: .body))
                            Spacer()
                        }
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 56)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.line))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        } footer: {
            Button("Geç") { chooseSource(.skipped) }
                .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                .foregroundStyle(Palette.ink2)
                .frame(minHeight: 44)
        }
    }

    private func saveGoal() {
        let choice = goal.choice
        Task { await app.setGoal(choice, source: "onboarding") }
        go(1)
    }

    private func chooseSource(_ value: HeardFrom) {
        OnboardingSource.record(value)
        go(1)
    }

    private func page<Content: View, Footer: View>(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder content: () -> Content,
        @ViewBuilder footer: () -> Footer
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(title)
                    .font(KelimeFont.english(36, relativeTo: .largeTitle))
                    .tracking(-0.7)
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
                if let subtitle {
                    Text(subtitle).font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(.white.opacity(0.75))
                }
                content()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 20)
            .frame(maxWidth: .infinity, alignment: .leading)
            .readableWidth(600)
        }
        .scrollIndicators(.hidden)
        // The buttons sit in the bottom inset: the content scrolls above them, never under.
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) { footer() }
                .readableWidth(600)
                .padding(.horizontal, 20)
                .padding(.top, 28)
                .padding(.bottom, 16)
                .background(LinearGradient(colors: [.clear, .black.opacity(0.75), .black.opacity(0.9)], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        }
    }

    /// A step that fits the screen without scrolling: `content` gets the height left between the
    /// title and the buttons, so the phone can size itself to it.
    private func fittedPage<Content: View, Footer: View>(
        title: String,
        subtitle: String? = nil,
        @ViewBuilder content: @escaping (CGFloat) -> Content,
        @ViewBuilder footer: () -> Footer
    ) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title)
                .font(KelimeFont.english(32, relativeTo: .largeTitle))
                .tracking(-0.6)
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle).font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(.white.opacity(0.75))
            }
            GeometryReader { geo in
                content(geo.size.height)
                    .frame(width: geo.size.width, height: geo.size.height)
            }
            HStack(spacing: 12) { footer() }
        }
        .readableWidth(600)
        .padding(.horizontal, 20)
        .padding(.top, 8)
        .padding(.bottom, 12)
    }

    // MARK: - 1 Welcome

    private var welcome: some View {
        CinematicIntro { go(1) }
    }

    // MARK: - 2 Garden

    private var gardenIntro: some View {
        page(title: "Her kelime bir bitki",
             subtitle: "Çalıştığın kelimeler bahçende büyür. Tekrar zamanı gelen bitki susar; sulamak için tekrar etmen yeter.") {
            OnboardingGardenArt()
        } footer: {
            Button("Devam") { go(1) }.buttonStyle(PrimaryButtonStyle(height: 54))
        }
    }

    // MARK: - 3 Level

    private var level: some View {
        page(title: "Seviyen hangisi?", subtitle: "Emin değilsen 2 dakikalık testle bulalım; seviyeni sonra Ayarlar'dan da değiştirebilirsin.") {
            Button { placementOpened = true; showPlacement = true } label: {
                HStack(spacing: 10) {
                    Image(systemName: "sparkles")
                    Text("Seviyemi bilmiyorum · 2 dk test")
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 13, weight: .semibold))
                }
                .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 18)
                .frame(minHeight: 56)
                .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.accent.opacity(0.6)))
            }
            .buttonStyle(.plain)
            .fullScreenCover(isPresented: $showPlacement) {
                PlacementTestView(available: levels) { result in choices.level = result }
                    .environment(app)
            }
            VStack(spacing: 10) {
                ForEach(Array(CEFRLevel.allCases.enumerated()), id: \.element) { index, level in
                    let available = levels.contains(level)
                    Button { choices.level = level } label: {
                        HStack(alignment: .firstTextBaseline, spacing: 14) {
                            Text(level.rawValue).font(KelimeFont.english(28, relativeTo: .title))
                            Text(LevelSamples.words(for: level).joined(separator: ", "))
                                .font(KelimeFont.english(18, relativeTo: .body, italic: true))
                                .foregroundStyle(Palette.ink2)
                                .lineLimit(1)
                            Spacer()
                            if !available {
                                Text("Yakında")
                                    .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
                                    .foregroundStyle(Palette.ink2)
                            }
                        }
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 64)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(choices.level == level ? Palette.accent : Palette.line, lineWidth: choices.level == level ? 2 : 1))
                        .contentShape(Rectangle())
                        .opacity(available ? 1 : 0.45)
                    }
                    .buttonStyle(.plain)
                    .disabled(!available)
                    .accessibilityAddTraits(choices.level == level ? .isSelected : [])
                    .opacity(levelsShown ? 1 : 0)
                    .offset(y: levelsShown ? 0 : 24)
                    .animation(.spring(response: 0.55, dampingFraction: 0.8).delay(Double(index) * 0.07), value: levelsShown)
                }
            }
            .onAppear { levelsShown = true }
        } footer: {
            Button("Devam") { go(1) }.buttonStyle(PrimaryButtonStyle(height: 54))
        }
    }

    // MARK: - 4 Widget guide

    private var widgetGuide: some View {
        fittedPage(title: "Widget'ı ekle", subtitle: "En önemli adım bu: kelimeler kilit ekranında görünsün. 30 saniye sürer.") { height in
            VStack(spacing: 10) {
                // The step caption (about 74 pt) and the home-screen link (44 pt) take the rest.
                WidgetAddAnimation(height: max(240, height - 128), word: language.main.samples.first?.displayWord ?? "serendipity",
                                   meaning: language.main.samples.first?.meaning ?? "mutlu tesadüf")
                Button("Ana ekrana eklemek için") { showHomeSteps = true }
                    .font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(Palette.accent)
                    .frame(minHeight: 44)
            }
        } footer: {
            Button("Davet kodun var mı?") { enteringCode = true }
                .font(KelimeFont.ui(14, relativeTo: .footnote))
                .foregroundStyle(Palette.ink2)
                .frame(minHeight: 36)
            Button("Sonra") { finish() }.buttonStyle(GlassButtonStyle()).disabled(finishing)
            Button("Ekledim") { finish() }.buttonStyle(PrimaryButtonStyle(height: 54)).disabled(finishing)
        }
        .sheet(isPresented: $showHomeSteps) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Ana ekrana ekle").font(KelimeFont.english(28, relativeTo: .title))
                ForEach(Array(WidgetGuideSteps.Place.home.steps.enumerated()), id: \.offset) { index, step in
                    Text("\(index + 1). \(step)").font(KelimeFont.ui(16, relativeTo: .body))
                }
                Spacer(minLength: 0)
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .presentationDetents([.height(300)])
        }
    }

    private func finish() {
        guard !finishing else { return }
        finishing = true
        Task { await app.completeOnboarding(choices) }
    }
}

extension RotationInterval {
    /// Turkish label. No exact interval is promised: iOS decides when a widget really reloads.
    var label: String {
        switch self {
        case .thirtyMinutes: "Çok sık"
        case .oneHour: "Sık"
        case .threeHours: "Normal"
        case .daily: "Günde bir"
        }
    }

    /// The choices in Ayarlar: normal is free, the faster ones are Pro.
    static let choices: [RotationInterval] = [.threeHours, .oneHour, .thirtyMinutes]
}

/// A phone lock screen with the rectangular widget, for onboarding.
struct LockScreenMockup: View {
    let entry: WidgetSnapshot
    var wallpaper: Wallpaper = .dark

    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 40, style: .continuous).fill(wallpaper.background)
            VStack(spacing: 4) {
                Text(TurkishDate.lockScreen(.now))
                    .font(KelimeFont.ui(14, weight: .semibold))
                    .opacity(0.85)
                Text("9:41")
                    .font(.system(size: 72, weight: .semibold, design: .rounded))
                    .opacity(0.92)
                // One widget under the clock, on the left, as on a real lock screen.
                RectangularWidgetView(entry: entry)
                    .padding(10)
                    .frame(width: 172, height: 76)
                    .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, 22)
                    .padding(.top, 10)
            }
            .foregroundStyle(.white)
            .padding(.top, 34)
        }
        .frame(maxWidth: 260)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Kilit ekranında \(entry.card?.displayWord ?? "") kelimesi"))
    }
}

/// Sample wallpapers for the previews: light photo, dark photo, solid color.
enum Wallpaper: String, CaseIterable, Identifiable {
    case light, dark, solid
    var id: String { rawValue }

    var label: String {
        switch self {
        case .light: "Açık"
        case .dark: "Koyu"
        case .solid: "Düz renk"
        }
    }

    var background: LinearGradient {
        switch self {
        case .light:
            LinearGradient(colors: [Color(light: 0xC9B79C, dark: 0xC9B79C), Color(light: 0x7E9AA8, dark: 0x7E9AA8)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .dark:
            LinearGradient(colors: [Color(light: 0x2A2E33, dark: 0x2A2E33), Color(light: 0x14171B, dark: 0x14171B)], startPoint: .top, endPoint: .bottom)
        case .solid:
            LinearGradient(colors: [Color(light: 0x5B6C8F, dark: 0x5B6C8F)], startPoint: .top, endPoint: .bottom)
        }
    }

    /// Home-screen backdrop behind home widgets.
    var homeBackground: LinearGradient {
        switch self {
        case .light:
            LinearGradient(colors: [Color(light: 0xE4DCCD, dark: 0xE4DCCD), Color(light: 0xCBD6DC, dark: 0xCBD6DC)], startPoint: .topLeading, endPoint: .bottomTrailing)
        case .dark, .solid:
            background
        }
    }
}

/// The secondary onboarding button, next to the primary one: glass on the sky.
struct GlassButtonStyle: ButtonStyle {
    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Rectangle())
    }
}

/// A slice of the Gündüz background with the horizon in it and three plants on the ground:
/// Filiz, Çiçek and Meyveli ağaç at one scale, bottoms on one baseline, a soft shadow under each.
struct OnboardingGardenArt: View {
    private let height: CGFloat = 230

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let imageHeight = w * GardenLayout.backgroundAspect
            // The horizon (37.5% of the picture) sits a third of the way down the slice.
            let top = imageHeight * GardenLayout.horizonFraction - height * 0.34
            let cell = w / 3
            let k = cell / 480
            let baseline = height - 34
            ZStack(alignment: .topLeading) {
                Image(GardenLayout.backgroundName(.day))
                    .resizable()
                    .frame(width: w, height: imageHeight)
                    .offset(y: -top)
                ForEach(Array([PlantStage.sprout, .flower, .fruitTree].enumerated()), id: \.offset) { index, stage in
                    let size = GardenLayout.pixelSize(stage: stage, thirsty: false)
                    let pw = CGFloat(size.width) * k, ph = CGFloat(size.height) * k
                    let cx = cell * (CGFloat(index) + 0.5)
                    Ellipse()
                        .fill(Color(red: 0x28 / 255, green: 0x46 / 255, blue: 0x1E / 255).opacity(0.24))
                        .frame(width: pw, height: cell * CGFloat(GardenLayout.shadowHeight))
                        .position(x: cx, y: baseline)
                    Image(GardenLayout.assetName(stage: stage, thirsty: false))
                        .resizable()
                        .frame(width: pw, height: ph)
                        .position(x: cx, y: baseline - ph / 2)
                }
            }
            .frame(width: w, height: height, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}
