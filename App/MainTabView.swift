import KelimeCore
import KelimeUI
import StoreKit
import SwiftUI

/// The five tabs, each with its own navigation stack.
struct MainTabView: View {
    @Environment(AppModel.self) private var model
    @State private var importMessage: String?
    @Environment(\.requestReview) private var requestReview
    @Environment(\.horizontalSizeClass) private var sizeClass

    init() {
        Self.configureTabBarAppearance()
    }

    var body: some View {
        @Bindable var router = model.router
        TabView(selection: $router.tab) {
            NavigationStack(path: $router.todayPath) {
                TodayView().withRoutes()
            }
            .tabItem { Label("Bugün", systemImage: "sun.max") }
            .tag(AppTab.today)

            NavigationStack(path: $router.playPath) {
                PlayView().withRoutes()
            }
            .tabItem { Label("Oyna", systemImage: "square.grid.3x3") }
            .tag(AppTab.play)

            NavigationStack(path: $router.wordsPath) {
                WordsView().withRoutes()
            }
            .tabItem { Label("Kelimelerim", systemImage: "text.book.closed") }
            .tag(AppTab.words)

            // Keşfet is other people's English lists: not there while English is off.
            if model.learning.hasEnglish {
                NavigationStack(path: $router.discoverPath) {
                    DiscoverView().withRoutes()
                }
                .tabItem { Label("Keşfet", systemImage: "safari") }
                .tag(AppTab.discover)
            }

            NavigationStack(path: $router.settingsPath) {
                SettingsView().withRoutes()
            }
            .tabItem { Label("Profil", systemImage: Avatar.tabSymbol(model.account.profile)) }
            .tag(AppTab.settings)
        }
        .tint(Palette.accent)
        .modifier(GlassTabBarBehavior())
        .modifier(AdaptiveTabStyle())
        // Snow on the tabs and the pages opened from them. Before the sheets and covers below, so
        // rounds and paywalls are not part of the theme.
        .environment(\.winterCards, model.winterOn)
        .onOpenURL { url in
            // A shared .kelimelist file opens the list import.
            if url.isFileURL {
                Task { importMessage = await model.importList(from: url) }
                return
            }
            if !model.learning.hasEnglish && AppRouter.isListLink(url) {
                importMessage = LearningLanguage.englishListMessage
                return
            }
            model.openedByLink = true
            Task { await model.logWidgetOpen(url) }
            router.handle(url, hasPuzzle: model.learning.hasPuzzle)
        }
        .toast($importMessage)
        .onChange(of: model.pendingToast) { _, message in
            guard let message else { return }
            importMessage = message
            model.pendingToast = nil
        }
        .paywallPresentation(item: $router.paywall) { request in
            WidgetPaywall(request: request).trackPaywall(request.trigger).environment(model)
        }
        .sheet(item: $router.ydsPlan) { request in
            YDSPlanView(source: request.source).environment(model)
                // On iPad the form sheet is small already: the plan opens at full height there.
                .presentationDetents(sizeClass == .regular ? [.large] : [.medium, .large])
                .presentationDragIndicator(.visible)
        }
        .sheet(isPresented: $router.devInvite) { InviteView().environment(model) }
        .fullScreenCover(isPresented: $router.examQuizPresented) {
            ExamQuizView().environment(model)
        }
        .paywallPresentation(item: $router.devPaywall) { request in
            WidgetPaywall(request: request).environment(\.paywallSource, request.trigger).environment(model)
        }
        .sheet(isPresented: $router.devReminderAsk) {
            ReminderAskSheet(preview: true).environment(model)
        }
        .sheet(item: $router.trialSummary) { request in
            TrialSummaryView(request: request).environment(model)
        }
        .paywallPresentation(item: $router.designPreview) { design in
            PaywallDesignView(design: design, request: AppRouter.PaywallRequest(trigger: .base)).environment(model)
        }
        .fullScreenCover(item: $router.whatsNew, onDismiss: { model.welcomeClosed() }) { request in
            if request.languagePage {
                LanguageWelcomeView(request: request).environment(model)
            } else {
                WhatsNewView(request: request).environment(model)
            }
        }
        .fullScreenCover(isPresented: $router.reviewPresented) {
            QuickReviewView().environment(model)
        }
        .fullScreenCover(item: $router.puzzle) { request in
            CrosswordView(source: request.source).environment(model)
        }
        .fullScreenCover(item: $router.game) { game in
            switch game {
            case .wordSearch: WordSearchView().environment(model)
            case .match: MatchView().environment(model)
            case .sentence: SentenceView().environment(model)
            case .gapFill: GapFillView().environment(model)
            }
        }
        .sheet(isPresented: $router.weeklySummaryPresented) {
            WeeklySummaryView().environment(model).environment(\.winterCards, model.winterOn)
        }
        .sheet(isPresented: $router.lockFlowerPresented) {
            LockFlowerSheet().environment(model)
        }
        .onChange(of: router.currentScreen, initial: true) { _, name in ScreenLog.note(name) }
        .onChange(of: router.reviewAskToken) { _, _ in requestReview() }
        .onChange(of: router.roundOpen) { _, roundOpen in
            if !roundOpen { router.shareOffer = nil }
            if !roundOpen { Task { await model.presentTrialSummaryIfDue() } }
            // With another sheet up the ask would be refused; it waits for the next round.
            guard !roundOpen, !router.sheetShown, router.paywallMomentPending else { return }
            // The reminder card is shown over the result screen (`reminderAskSheet`), never after
            // it closes. Pro waits for the next good moment after the round.
            router.paywallMomentPending = false
            Task {
                // Let the round's cover finish closing first.
                try? await Task.sleep(for: .milliseconds(600))
                guard !router.sheetShown, !router.roundOpen else {
                    // Something opened meanwhile; ask after the next round instead.
                    router.paywallMomentPending = true
                    return
                }
                if !model.isPro, !ShareMoments.promptedToday(today: model.clock.today) {
                    router.showPaywall(.moment)
                    Analytics.send(.paywallMoment)
                }
            }
        }
    }

    /// Before iOS 26: the flat bar from the design (page background, hairline, accent for the
    /// selected tab). On iOS 26 and later the system's Liquid Glass bar is used as is.
    private static func configureTabBarAppearance() {
        if #available(iOS 26, *) { return }
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(Palette.background)
        appearance.shadowColor = UIColor(Palette.line)
        let normal = UIColor(Palette.ink2)
        let selected = UIColor(Palette.accent)
        for item in [appearance.stackedLayoutAppearance, appearance.inlineLayoutAppearance, appearance.compactInlineLayoutAppearance] {
            item.normal.iconColor = normal
            item.normal.titleTextAttributes = [.foregroundColor: normal]
            item.selected.iconColor = selected
            item.selected.titleTextAttributes = [.foregroundColor: selected]
        }
        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}

/// On iOS 26 the glass tab bar shrinks while scrolling down, leaving more room for content.
private struct GlassTabBarBehavior: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26, *) {
            content.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            content
        }
    }
}

/// On iPadOS 18 and later the tabs sit in a bar at the top that the learner can fold out into
/// a sidebar; on an iPhone this is the ordinary bottom tab bar. iOS 17 keeps the plain tabs.
private struct AdaptiveTabStyle: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18, *) {
            content.tabViewStyle(.sidebarAdaptable)
        } else {
            content
        }
    }
}

extension View {
    /// Destinations reachable from any tab.
    func withRoutes() -> some View {
        navigationDestination(for: Route.self) { route in
            switch route {
            case .word(let id): WordDetailView(cardID: id)
            case .language(let code): if let language = Languages.named(code) { LanguageView(language: language) }
            case .topics(let code): if let language = Languages.named(code) { TopicsView(language: language) }
            case .topic(let topic): if let language = Languages.named(topic.language) { TopicView(language: language, name: topic.name) }
            case .puzzleArchive: PuzzleArchiveView()
            case .widgetMode: WidgetModePickerView()
            case .widgetLog: WidgetLogView()
            case .usageCounters: UsageCountersView()
            case .autoTest: AutoTestView()
            case .rotation: RotationPickerView()
            case .unit(let id): UnitView(unitID: id)
            case .userList(let id): UserListView(listID: id)
            case .story(let unit, let story): StoryView(unitID: unit, storyID: story).environment(\.winterCards, false)
            case .sharedList(let id): SharedListView(listID: id)
            case .paywallGallery: PaywallGalleryView().environment(\.winterCards, false)
            case .streak: StreakView()
            case .garden: GardenView().environment(\.winterCards, false)
            }
        }
    }
}

/// What the Oyna cards show next to each game.
struct PlayData: Sendable {
    var puzzle: DailyPuzzleInfo?
    var strugglingCount: Int
    /// Words in Yanlışlarım.
    var mistakes: Int
    var matchBest: Int
    var gapFillBest: Int
    /// Archive puzzles a free learner can still open this week.
    var archiveRemaining: Int
    /// The language of the games, and whether a grid can be made in it at all.
    var playCode: String
    var hasPuzzle: Bool
    /// Off for a language without Latin letters.
    var letterGames: Bool
    /// The free game rounds: whether this install is limited, and today's finished rounds.
    var gamesLimited: Bool
    var gamesUsed: Int

    static func load(db: Database, clock: AppClock) throws -> PlayData {
        let puzzle = try DailyPuzzleInfo.load(db: db, clock: clock)
        let playCode = try LearningLanguage.playCode(db: db)
        return PlayData(
            puzzle: puzzle,
            strugglingCount: try StatsQueries.week(db: db, clock: clock).strugglingNow,
            mistakes: try Mistakes.count(db: db),
            matchBest: try Settings.int(.matchBest, in: db) ?? 0,
            gapFillBest: try GamePool.best(.gapFill, db: db),
            archiveRemaining: try ArchiveQuota.remaining(today: clock.today, db: db),
            playCode: playCode,
            hasPuzzle: playCode == Language.english.code || puzzle != nil,
            letterGames: Languages.named(playCode)?.hasPuzzle ?? true,
            gamesLimited: try GameQuota.isLimited(db: db),
            gamesUsed: try GameQuota.used(today: clock.today, db: db)
        )
    }
}

/// Which language the games are in: two side by side, more in a row that scrolls.
struct PlayLanguagePicker: View {
    let codes: [String]
    let selected: String
    let pick: (String) -> Void

    var body: some View {
        let title = { (code: String) in Languages.named(code)?.name ?? code }
        if codes.count == 2 {
            SegmentedPicker(options: codes, selection: Binding(get: { selected }, set: { pick($0) }), label: title)
        } else {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(codes, id: \.self) { code in
                        Button { pick(code) } label: {
                            Text(title(code))
                                .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .subheadline))
                                .foregroundStyle(code == selected ? Palette.onAccent : Palette.ink)
                                .padding(.horizontal, 16)
                                .frame(minHeight: 44)
                                .background(code == selected ? Palette.accent : Palette.surface, in: Capsule())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(code == selected ? .isSelected : [])
                    }
                }
            }
        }
    }
}

/// Oyna: the six games as equal cards, then the Pro crossword extras.
struct PlayView: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(AppModel.self) private var model
    @State private var data: PlayData?

    var body: some View {
        ReadableScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenTitle(title: "Oyna")
                if model.learning.codes.count > 1, let data {
                    PlayLanguagePicker(codes: model.learning.codes, selected: data.playCode) { code in
                        Task { await model.setPlayLanguage(code) }
                    }
                }
                if let left = gamesLeft {
                    Text(GameQuota.line(left: left))
                        .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(left == 0 ? Palette.amberInk : Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                    gameCard("Hızlı Tekrar", reviewSubtitle, highlight: (data?.strugglingCount ?? 0) > 0, unlimited: true) {
                        icon("bolt.fill")
                    } action: { Task { await model.startQuickReview() } }
                    // Words too few for a whole grid: no puzzle cards at all.
                    if data?.hasPuzzle != false {
                        gameCard("Günün Bulmacası", puzzleSubtitle) {
                            PuzzleThumbnail.fitted(cells: data?.puzzle?.thumbnail ?? PuzzleThumbnail.sample, side: 28,
                                                   pending: Palette.accent.opacity(0.55))
                                .fixedSize()
                                .frame(width: 44, height: 44)
                                .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        } action: { model.router.openPuzzle() }
                    }
                    if data?.letterGames != false {
                        freeGameCard("Kelime Avı", "Anlamından bul") {
                            icon("square.grid.3x3.middle.filled")
                        } action: { model.router.openGame(.wordSearch) }
                    }
                    freeGameCard("Eşleştir", (data?.matchBest ?? 0) > 0 ? "60 saniye · en iyi \(data!.matchBest)" : "60 saniye") {
                        icon("rectangle.2.swap")
                    } action: { model.router.openGame(.match) }
                    freeGameCard("Cümle Kur", "Karışık kelimelerden cümle yap") {
                        icon("text.word.spacing")
                    } action: { model.router.openGame(.sentence) }
                    freeGameCard("Boşluğu Doldur", (data?.gapFillBest ?? 0) > 0 ? "60 saniye · en iyi \(data!.gapFillBest)" : "60 saniye") {
                        icon("square.and.pencil")
                    } action: { model.router.openGame(.gapFill) }
                }

                VStack(spacing: 0) {
                    proRow(Mistakes.playTitle(data?.mistakes ?? 0),
                           (data?.mistakes ?? 0) == 0 ? Mistakes.playEmptyLine : Mistakes.cardLine(data?.mistakes ?? 0), locked: false) {
                        guard let count = data?.mistakes, count > 0 else { return }
                        Analytics.signal("mistakes.opened", ["count": "\(count)", "source": "play"])
                        model.router.startMistakes(source: "play")
                    }
                    .opacity((data?.mistakes ?? 0) == 0 ? 0.5 : 1)
                    if data?.hasPuzzle != false {
                    Rectangle().fill(Palette.line).frame(height: 1).padding(.leading, 20)
                    proRow("Bulmaca arşivi", archiveSubtitle, locked: false) {
                        if model.isPro || (data?.archiveRemaining ?? 1) > 0 {
                            model.router.openArchive()
                        } else {
                            model.router.showPaywall(.archive)
                        }
                    }
                    Rectangle().fill(Palette.line).frame(height: 1).padding(.leading, 20)
                    proRow("Sana Özel Bulmaca", "Zorlandığın ve öğrendiğin kelimelerden") {
                        if model.isPro {
                            model.purchases.noteTrialUse(.personalPuzzle)
                            model.router.openPersonalPuzzle()
                        } else {
                            model.router.showPaywall(.personalPuzzle)
                        }
                    }
                    }
                }
                .foregroundStyle(Palette.ink)
                .surfaceCard(padding: 0)
                .padding(.top, 6)
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .winterSky()
        .screenBackground()
        .hiddenNavigationBar()
        .task(id: model.dataVersion) {
            let clock = model.clock
            data = await model.read { db in try PlayData.load(db: db, clock: clock) }
        }
    }

    private func icon(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 20, weight: .semibold))
            .foregroundStyle(Palette.accent)
            .frame(width: 44, height: 44)
            .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    /// One game: the same size for all six, so none looks like an extra.
    private func gameCard(_ title: String, _ subtitle: String, highlight: Bool = false, unlimited: Bool = false, pro: Bool = false,
                          @ViewBuilder art: () -> some View, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    art().frame(height: 44, alignment: .leading)
                    Spacer(minLength: 4)
                    if unlimited {
                        Text("Sınırsız")
                            .font(KelimeFont.ui(11, weight: .bold, relativeTo: .caption2))
                            .foregroundStyle(Palette.greenInk)
                            .padding(.vertical, 3)
                            .padding(.horizontal, 7)
                            .background(Palette.green.opacity(0.18), in: Capsule())
                    } else if pro {
                        ProBadge()
                    }
                }
                Spacer(minLength: 16)
                Text(title)
                    .font(KelimeFont.english(23, relativeTo: .title2))
                    .lineLimit(1)
                    // Large system text shrinks the title instead of cutting it.
                    .minimumScaleFactor(0.5)
                Text(subtitle)
                    .font(KelimeFont.ui(13, weight: highlight ? .semibold : .regular, relativeTo: .footnote))
                    .foregroundStyle(highlight ? Palette.amberInk : Palette.ink2)
                    .lineLimit(dynamicTypeSize.isAccessibilitySize ? 4 : 2, reservesSpace: true)
                    .padding(.top, 4)
            }
            .frame(maxWidth: .infinity, minHeight: 150, alignment: .topLeading)
            .foregroundStyle(Palette.ink)
            .surfaceCard(padding: 16, snowID: "game-\(title)")
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// Free rounds left today; nil without a limit.
    private var gamesLeft: Int? {
        guard let data, data.gamesLimited, !model.isPro else { return nil }
        return max(0, GameQuota.freePerDay - data.gamesUsed)
    }

    /// One of the four games that share the free rounds: "Sınırsız" without a limit, PRO once
    /// today's rounds are used up.
    private func freeGameCard(_ title: String, _ subtitle: String, @ViewBuilder art: () -> some View,
                              action: @escaping () -> Void) -> some View {
        gameCard(title, subtitle, unlimited: gamesLeft == nil, pro: gamesLeft == 0, art: art, action: action)
    }

    private var reviewSubtitle: String {
        let count = data?.strugglingCount ?? 0
        return count > 0 ? "\(count) zorlandığın kelime seni bekliyor" : "10 kelime · 2 dakika"
    }

    /// Free learners see how many of the week's two archive puzzles are left.
    private var archiveSubtitle: String {
        guard !model.isPro, let left = data?.archiveRemaining else { return "Geçmiş günlerin bulmacaları" }
        return "Haftada \(ArchiveQuota.freePerWeek) bulmaca · bu hafta \(left) hakkın var"
    }

    /// `locked: false` keeps the row open for everyone (no PRO badge).
    private func proRow(_ title: String, _ subtitle: String, locked: Bool = true, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(title).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .headline))
                    Text(subtitle).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                }
                Spacer()
                if model.isPro || !locked {
                    Image(systemName: "chevron.right").foregroundStyle(Palette.ink2)
                } else {
                    ProBadge()
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var puzzleSubtitle: String {
        guard let puzzle = data?.puzzle else { return "İpuçları Türkçe" }
        return puzzle.completed ? "Tamamlandı · yarın yenisi" : "\(puzzle.solved)/\(puzzle.total) kelime çözüldü"
    }
}
