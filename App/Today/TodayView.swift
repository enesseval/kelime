import KelimeCore
import KelimeUI
import SwiftUI
import WidgetKit

/// Everything Bugün shows, read in one go.
struct TodayData: Sendable {
    var hero: WordItem?
    var stats: WeekStats
    /// "YDS'ye 42 gün", when the user set an exam date in Ayarlar.
    var examCountdown: String?
    /// What the widget draws from, e.g. "B1 kursu · YDS".
    var widgetSources: String
    var course: CourseState?
    var examCard: ExamGoalCard?
    /// An exam is the goal (the one-time goal card is for learners without one).
    var examSet: Bool
    /// Words in Yanlışlarım.
    var mistakes: Int
    /// The lock-screen countdown (Live Activity) is switched on.
    var lockCountdownOn: Bool
    /// The mini exam of this week and of the latest earlier solved week, in percent.
    var quizThisWeek: Int?
    var quizLastWeek: Int?
    /// Words learned in the YDS list (the after-exam card).
    var ydsLearned: Int
    var streak: StreakStatus
    /// Last week's summary, when it's a new week and the learner hasn't opened it yet.
    var weeklySummary: WeeklySummary?
    /// The garden: every studied word as a plant.
    var plants: [Plant]
    var learning: LearningLanguage
    /// The topics of each learned language beyond English.
    var topics: [[LanguageDeck.Topic]]

    static func load(db: Database, clock: AppClock) throws -> TodayData {
        let prefs = try Preferences.load(db)
        var heroID = try WidgetQueue.current(db: db, clock: clock)?.cardID
        if heroID == nil {
            heroID = try CardQueries.candidates(in: prefs.entitledDecks, db: db).first?.cardID
        }
        let stats = try StatsQueries.week(db: db, clock: clock)
        let exam = try ExamCountdown.daysLeft(db: db, clock: clock)
        let courses = try Curriculum.levels(db: db)
        let learning = try LearningLanguage.current(db: db)
        // Own lists are English: not drawn from while English is off.
        let lists = learning.hasEnglish ? try UserLists.summaries(db: db).filter { $0.list.enabled && $0.total > 0 }.map(\.list.title) : []
        let decks = prefs.enabledDecks.isEmpty && !lists.isEmpty ? [] : prefs.entitledDecks
        let sources = decks.map { deck in
            deck.level.map { courses.contains($0) ? "\($0.rawValue) kursu" : $0.rawValue } ?? deck.title
        } + lists
        return TodayData(
            hero: try heroID.flatMap { try WordQueries.item(id: $0, db: db) },
            stats: stats,
            examCountdown: exam.map { "\(ExamCountdownLine.toExam($0.exam)) \($0.days) gün" },
            widgetSources: sources.joined(separator: " · "),
            course: learning.hasEnglish ? try Curriculum.state(db: db) : nil,
            examCard: try ExamGoal.card(db: db, clock: clock),
            examSet: try ExamGoal.current(db: db, clock: clock) != nil,
            mistakes: try Mistakes.count(db: db),
            lockCountdownOn: try Settings.bool(.examCountdownOn, in: db),
            quizThisWeek: try ExamQuiz.thisWeek(today: clock.today, db: db),
            quizLastWeek: try ExamQuiz.lastWeek(today: clock.today, db: db),
            ydsLearned: try YDSPlan.learnedCount(db: db),
            streak: try Streak.status(db: db, clock: clock),
            weeklySummary: try WeeklySummary.isNew(db: db, clock: clock)
                ? try WeeklySummary.lastWeek(db: db, clock: clock).nonEmpty : nil,
            plants: try Garden.plants(db: db, today: clock.today),
            learning: learning,
            topics: try learning.extras.map { try LanguageDeck.topics($0, db: db) }
        )
    }
}

struct TodayView: View {
    @Environment(AppModel.self) private var model
    @State private var data: TodayData?
    @State private var visible = false
    @Environment(\.scenePhase) private var scenePhase
    @State private var showGuide = false
    @State private var goalCardClosed = false
    @State private var toast: String?
    @State private var afterExamVisible = false
    @State private var bannerState = CampaignStore.bannerState()

    /// The one-time goal card: after the learner finished onboarding before 1.4.3, no exam picked.
    private func showGoalCard(_ data: TodayData) -> Bool {
        data.learning.hasEnglish && !goalCardClosed && GoalCardRule.shouldShow(
            onboardingDone: !model.showOnboarding, seen: GoalCardState.seen, examSet: data.examSet,
            sharePromptToday: ShareMoments.promptedToday(today: model.clock.today))
    }

    var body: some View {
        ReadableScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                // `-devscreen mistakes` (DevTools only): the card at the top, to look at it in a simulator.
                if DevScreen.requested == "mistakes", let data { MistakesCard(count: data.mistakes) }
                // `-devscreen shots-*` (DevTools only): the YDS and Zorlandığın kelimeler cards right under
                // the header, so one store screenshot shows both (the real order puts them lower).
                if DevScreen.isShots, let data {
                    if let card = data.examCard {
                        ExamPlanCard(card: card, lockCountdownOn: data.lockCountdownOn, quizThisWeek: data.quizThisWeek, quizLastWeek: data.quizLastWeek)
                    }
                    if Mistakes.showsCard(count: data.mistakes) { MistakesCard(count: data.mistakes) }
                }
                InviteBanner()
                if let data {
                    if !DevScreen.isShots, let campaign = model.purchases.campaign, (model.purchases.price(.lifetime) != nil || model.purchases.devCampaignPreview),
                       campaign.bannerVisible(isLifetime: model.purchases.isLifetime, state: bannerState, today: model.clock.today) {
                        CampaignBanner(campaign: campaign) { bannerState = CampaignStore.bannerState() }
                    }
                    if !DevScreen.isShots, model.showsWidgetPrompt {
                        WidgetPromptCard {
                            Analytics.signal("widget.prompt.tapped", ["source": "today"])
                            showGuide = true
                        } onClose: {
                            model.dismissWidgetPrompt()
                        }
                        .onAppear { model.noteWidgetPromptShown() }
                        .onChange(of: model.clock.today) { model.noteWidgetPromptShown() }
                    }
                    if model.winterOfferDue {
                        WinterOfferCard {
                            model.closeWinterOffer(open: true)
                        } onClose: {
                            model.closeWinterOffer(open: false)
                        }
                        .onAppear { model.noteWinterOfferShown() }
                    }
                    if afterExamVisible && data.learning.hasEnglish {
                        AfterExamCard(learned: data.ydsLearned) { afterExamVisible = false }
                    }
                    if showGoalCard(data) {
                        GoalCard { choice in
                            goalCardClosed = true
                            if let choice { toast = choice.readyToast }
                        }
                            .onAppear { GoalCardState.noteShown(today: model.clock.today) }
                    }
                    if let summary = data.weeklySummary {
                        WeeklySummaryCard(summary: summary) { model.router.weeklySummaryPresented = true }
                    }
                    if let hero = data.hero {
                        Button { model.router.openWord(hero.id) } label: { HeroCard(item: hero) }
                            .buttonStyle(.plain)
                    }
                    GardenCard(plants: data.plants)
                    Button { model.router.openLists() } label: {
                        HStack(spacing: 6) {
                            (Text("Widget'ında: ").foregroundStyle(Palette.ink2) + Text(data.widgetSources).foregroundStyle(Palette.ink).fontWeight(.semibold))
                                .lineLimit(1)
                                .truncationMode(.tail)
                            Spacer(minLength: 8)
                            Text("Değiştir").foregroundStyle(Palette.accent).fontWeight(.semibold)
                        }
                        .font(KelimeFont.ui(13, relativeTo: .footnote))
                        .padding(.horizontal, 4)
                        .frame(minHeight: 32)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Widget'ında \(data.widgetSources). Listeleri değiştir")
                    if let course = data.course {
                        CurrentUnitCard(course: course)
                    }
                    ForEach(data.topics, id: \.first?.id) { list in
                        if let language = list.first?.language {
                            TopicsRow(language: language, named: data.learning.codes.count > 1, topics: list)
                        }
                    }
                    if !DevScreen.isShots {
                        if let card = data.examCard {
                            ExamPlanCard(card: card, lockCountdownOn: data.lockCountdownOn, quizThisWeek: data.quizThisWeek, quizLastWeek: data.quizLastWeek)
                        }
                        if Mistakes.showsCard(count: data.mistakes) {
                            MistakesCard(count: data.mistakes)
                        }
                    }
                    WeekStatsRow(stats: data.stats)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 24)
        }
        .winterSky()
        .screenBackground()
        .hiddenNavigationBar()
        .task(id: model.dataVersion) {
            let clock = model.clock
            data = await model.read { db in try TodayData.load(db: db, clock: clock) }
            let shownKey = "ydsplan.afterExamShown"
            if !afterExamVisible, YDSPlan.afterExamCardDue(owned: model.purchases.ydsPlanOwned, isPro: model.isPro, now: AppClock.system.now,
                                                          shown: UserDefaults.standard.bool(forKey: shownKey), ends: model.purchases.ydsPlanEnds) {
                UserDefaults.standard.set(true, forKey: shownKey)
                afterExamVisible = true
            }
            await model.refreshWidgetState()
        }
        .onAppear { visible = true }
        .onDisappear { visible = false }
        // Checked when Bugün comes up, the app turns active or the flower is earned; with something
        // else on screen it waits for the next such moment.
        .task(id: [visible, scenePhase == .active, model.lockFlower.earned, model.tapsRouted, model.router.tab == .today]) {
            guard visible, scenePhase == .active else { return }
            await model.presentLockFlowerIfDue()
        }
        .sheet(isPresented: $showGuide) { WidgetGuideView().environment(model) }
        .toast($toast)
    }

    private var header: some View {
        HStack(alignment: .bottom) {
            ScreenTitle(title: "Bugün", kicker: TurkishDate.header(model.clock.now))
            Spacer()
            if let streak = data?.streak, streak.current > 0 || streak.longest > 0 {
                NavigationLink(value: Route.streak) { StreakBadge(status: streak) }
                    .buttonStyle(.plain)
                    .padding(.bottom, 4)
            }
            if let countdown = data?.examCountdown {
                Text(countdown)
                    .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
                    .foregroundStyle(Palette.ink2)
                    .padding(.vertical, 7)
                    .padding(.horizontal, 11)
                    .overlay(Capsule().strokeBorder(Palette.line))
                    .padding(.bottom, 4)
            }
        }
    }
}

/// "ŞU AN WIDGET'INDA": the current widget card, large.
struct HeroCard: View {
    let item: WordItem

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("ŞU AN WIDGET'INDA")
                    .font(KelimeFont.ui(11, weight: .semibold, relativeTo: .caption2))
                    .tracking(0.9)
                    .foregroundStyle(Palette.ink2)
                Spacer()
                LevelChip(item.card.level)
                StateDot(item.state, size: 10)
            }
            item.card.wordText(article: Palette.accent)
                .font(KelimeFont.english(58, relativeTo: .largeTitle))
                .tracking(-1.4)
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            ReadingLine(item.card, long: true, font: KelimeFont.ui(15, relativeTo: .subheadline))
            (Text(item.card.pos.label).font(KelimeFont.english(17, relativeTo: .body, italic: true)).foregroundStyle(Palette.ink2)
                + Text("  ") + Text(item.card.meaning).font(KelimeFont.ui(17, relativeTo: .body)))
            Rectangle().fill(Palette.line).frame(height: 1)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.card.shownExample).font(KelimeFont.english(19, relativeTo: .body, italic: true))
                Text(item.card.exampleTR).font(KelimeFont.ui(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink2)
            }
        }
        .foregroundStyle(Palette.ink)
        .surfaceCard(radius: 26, padding: 21)
        .accessibilityElement(children: .combine)
        .accessibilityHint("Kelime detayını açar")
    }
}

/// Bugün's exam card, for everyone when the goal is an exam: title, the list line and "Çalış"
/// (Quick Review on the exam list, free). Pro (the trial included) also gets the daily plan; free
/// learners see it locked ("Günlük plan ve mini sınav") and tapping it opens the paywall.
struct ExamPlanCard: View {
    @Environment(AppModel.self) private var model
    let card: ExamGoalCard
    var lockCountdownOn = false
    var quizThisWeek: Int?
    var quizLastWeek: Int?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(card.title).font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
            Text(card.listLine)
                .font(KelimeFont.ui(14, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink2)
            if unlocked, let plan = card.plan {
                if plan.remaining == 0 {
                    Text("Listedeki bütün kelimeleri öğrendin 🎉").font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                } else {
                    (Text("Bugün ").foregroundStyle(Palette.ink2)
                        + Text("\(min(plan.doneToday, plan.dailyTarget)) / \(plan.dailyTarget) kelime").fontWeight(.semibold)
                        + Text(" · kalan \(plan.remaining)").foregroundStyle(Palette.ink2))
                        .font(KelimeFont.ui(16, relativeTo: .body))
                    ThinProgressBar(fraction: plan.fraction, color: Palette.green)
                }
            } else if !unlocked {
                Button {
                    if card.exam == .yds { model.offerYDSPlan(source: "today", fallback: .examPlan) } else { model.router.showPaywall(.examPlan) }
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "lock.fill").font(.system(size: 12))
                        Text(YDSPlan.lockedLine).font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                        Spacer()
                        Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                    }
                    .foregroundStyle(Palette.ink2)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            HStack(spacing: 10) {
                Button("Çalış") { model.router.startQuickReview(deck: card.exam) }
                    .buttonStyle(PrimaryButtonStyle(height: 44))
                if unlocked, let plan = card.plan, !plan.listOnWidget {
                    Button("Widget'a ekle") { Task { await model.setDeck(card.exam, enabled: true) } }
                        .buttonStyle(OutlineButtonStyle())
                }
            }
            // Suggested once there is an exam date (the plan exists) and the learner is Pro.
            if ExamQuiz.available(isPro: model.isPro, planActive: model.purchases.ydsPlanActive, goal: card.exam) {
                quizRow
            }
            if unlocked, card.plan != nil, !lockCountdownOn {
                Button("Kilit ekranında geri sayım göster") {
                    Task { await model.write(rebuildQueue: false) { db in try Settings.set(.examCountdownOn, true, in: db) } }
                }
                .buttonStyle(OutlineButtonStyle())
            }
        }
        .foregroundStyle(Palette.ink)
        .surfaceCard()
    }

    /// The exam plan line and the countdown are open: Pro, or the YDS plan on the YDS card.
    private var unlocked: Bool { model.unlocksExamPlan(for: card.exam) }

    /// The weekly mini exam: "Bu haftanın mini denemesi · 20 soru" + Başla, or this week's result.
    @ViewBuilder private var quizRow: some View {
        if let rate = quizThisWeek {
            Button { model.router.examQuizPresented = true } label: {
                HStack {
                    Text(ExamQuiz.doneLine(rate: rate, previous: quizLastWeek))
                        .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                    Spacer()
                    Image(systemName: "chevron.right").font(.system(size: 12, weight: .semibold))
                }
                .foregroundStyle(Palette.ink)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        } else {
            HStack {
                Text(ExamQuiz.rowTitle).font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                Spacer(minLength: 8)
                Button(ExamQuiz.startButton) { model.router.examQuizPresented = true }
                    .buttonStyle(OutlineButtonStyle())
            }
        }
    }
}

/// After the exam, once, for a plan owner without Pro (§8.5).
struct AfterExamCard: View {
    @Environment(AppModel.self) private var model
    let learned: Int
    let onClose: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                Text(YDSPlan.afterExamTitle).font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                Text(YDSPlan.afterExamText(learned: learned))
                    .font(KelimeFont.ui(14, relativeTo: .subheadline))
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                Button(YDSPlan.afterExamButton) {
                    onClose()
                    model.router.showPaywall(.afterExam)
                }
                .buttonStyle(PrimaryButtonStyle(height: 44))
            }
            Button(action: onClose) {
                Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(Palette.ink2).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Kapat")
        }
        .foregroundStyle(Palette.ink)
        .surfaceCard()
    }
}

/// The year-end card at the top of Bugün (§7.3; look: docs/SYNC.md, 1.4.4 ekleri). It keeps the
/// same dark green and gold in light and dark mode.
struct CampaignBanner: View {
    @Environment(AppModel.self) private var model
    let campaign: NewYearCampaign
    let onDismiss: () -> Void

    private let gold = Color(light: 0xF2C14E, dark: 0xF2C14E)
    private let cream = Color(light: 0xFBF7EC, dark: 0xFBF7EC)
    private let mist = Color(light: 0xC9D8C8, dark: 0xC9D8C8)
    private let buttonInk = Color(light: 0x1B1916, dark: 0x1B1916)

    var body: some View {
        let price = model.purchases.lifetimeCampaignPrice ?? ""
        let old = campaign.oldPriceText(discounted: model.purchases.campaignDiscounted)
        VStack(alignment: .leading, spacing: 8) {
            ZStack(alignment: .topTrailing) {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { kicker; daysLeft }
                    VStack(alignment: .leading, spacing: 6) { kicker; daysLeft }
                }
                .padding(.trailing, 36)
                .frame(maxWidth: .infinity, minHeight: 28, alignment: .leading)
                // The × sits in the card's top-right corner, 8 pt from the edges.
                Button {
                    CampaignStore.dismiss(today: model.clock.today)
                    Analytics.signal("campaign.banner.dismissed", [:])
                    onDismiss()
                } label: {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).foregroundStyle(mist).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Kapat")
                .padding(.top, -8).padding(.trailing, -8)
            }
            Text(NewYearCampaign.bannerProduct)
                .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                .foregroundStyle(cream)
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 10) { priceTexts(price, old: old) }
                VStack(alignment: .leading, spacing: 2) { priceTexts(price, old: old) }
            }
            Text(campaign.untilLine)
                .font(KelimeFont.ui(13, relativeTo: .footnote))
                .foregroundStyle(mist)
            Button {
                Analytics.signal("campaign.banner.tapped", [:])
                model.router.showPaywall(.newyear)
            } label: {
                Text(NewYearCampaign.bannerButton)
                    .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(buttonInk)
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(gold, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .snowCap(id: "campaign-button", style: SnowCapStyle(radius: 14, thinnest: 4, thickest: 6), onSweep: noteSwept)
            .padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            ZStack {
                // #143524 to #1C4A33, shaded with black: a gradient between two dark greens came out
                // grey in the simulator.
                Color(.sRGB, red: 0x1C / 255.0, green: 0x4A / 255.0, blue: 0x33 / 255.0)
                LinearGradient(colors: [.black.opacity(0.29), .black.opacity(0)], startPoint: .topLeading, endPoint: .bottomTrailing)
                CampaignSnow()
            }
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        // Snow whatever the theme: the card is dark in every appearance.
        .snowCap(id: "campaign-card", style: SnowCapStyle(radius: 22, thinnest: 6, thickest: 10, frostInLight: true), onSweep: noteSwept)
        .onAppear { if !price.isEmpty { Analytics.signal("campaign.banner.shown", [:]) } }
    }

    /// `campaign.snow.swept`, once a day.
    private func noteSwept() {
        let key = "campaign.snow.sweptOn", today = model.clock.today.string
        guard UserDefaults.standard.string(forKey: key) != today else { return }
        UserDefaults.standard.set(today, forKey: key)
        Analytics.signal("campaign.snow.swept", [:])
    }

    private var kicker: some View {
        Text(NewYearCampaign.bannerTitle)
            .font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(gold)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var daysLeft: some View {
        Text(campaign.daysLeftLabel(today: model.clock.today))
            .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
            .foregroundStyle(gold)
            .padding(.vertical, 4)
            .padding(.horizontal, 10)
            .overlay(Capsule().strokeBorder(gold))
    }

    @ViewBuilder private func priceTexts(_ price: String, old: String?) -> some View {
        Text(price)
            .font(KelimeFont.ui(30, weight: .bold, relativeTo: .title))
            .foregroundStyle(cream)
        if let old {
            Text(old)
                .font(KelimeFont.ui(16, relativeTo: .body))
                .strikethrough()
                .foregroundStyle(mist)
                .accessibilityLabel("\(NewYearCampaign.oldPriceSpoken) \(old)")
        }
    }
}

/// The still snow of the campaign card: 12 white dots in the right half, behind the text.
private struct CampaignSnow: View {
    /// x and y as fractions of the card, diameter in points, opacity.
    private static let dots: [(x: CGFloat, y: CGFloat, size: CGFloat, opacity: Double)] = [
        (0.56, 0.12, 3, 0.12), (0.69, 0.07, 2, 0.16), (0.82, 0.30, 4, 0.10), (0.94, 0.38, 2, 0.14),
        (0.62, 0.34, 2, 0.09), (0.74, 0.47, 5, 0.08), (0.89, 0.55, 3, 0.16), (0.55, 0.59, 4, 0.08),
        (0.79, 0.16, 2, 0.11), (0.96, 0.21, 3, 0.09), (0.67, 0.66, 3, 0.13), (0.93, 0.68, 4, 0.11),
    ]

    var body: some View {
        GeometryReader { geo in
            ForEach(Array(Self.dots.enumerated()), id: \.offset) { _, dot in
                Circle()
                    .fill(.white.opacity(dot.opacity))
                    .frame(width: dot.size, height: dot.size)
                    .position(x: geo.size.width * dot.x, y: geo.size.height * dot.y)
            }
        }
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }
}

/// Bugün's Yanlışlarım card: shown from 3 words on.
struct MistakesCard: View {
    @Environment(AppModel.self) private var model
    let count: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(Mistakes.cardTitle).font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
            Text(Mistakes.cardLine(count)).font(KelimeFont.ui(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink2)
            Button(Mistakes.cardButton) {
                Analytics.signal("mistakes.opened", ["count": "\(count)", "source": "today"])
                model.router.startMistakes(source: "today")
            }
            .buttonStyle(PrimaryButtonStyle(height: 44))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Palette.ink)
        .surfaceCard()
    }
}

struct OutlineButtonStyle: ButtonStyle {
    func makeBody(configuration: ButtonStyleConfiguration) -> some View {
        configuration.label
            .font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Palette.ink)
            .padding(.horizontal, 16)
            .frame(minHeight: 44)
            .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Palette.line))
            .opacity(configuration.isPressed ? 0.7 : 1)
            .contentShape(Rectangle())
    }
}

/// 8 × 10 crossword thumbnail (or `fitted` to its letters); letter cells are tinted, solved words green.
struct PuzzleThumbnail: View {
    var cell: CGFloat
    var gap: CGFloat
    /// Letter cells and whether they are solved. Defaults to the design's sample grid.
    var cells: [Int: Bool] = PuzzleThumbnail.sample
    /// Letter cells not solved yet.
    var pending: Color = Palette.surface2
    var columns = 8
    var rows = 10

    /// Only the letters' own box, its longer side `side` points, so it sits centred in a square.
    static func fitted(cells: [Int: Bool], side: CGFloat, pending: Color) -> PuzzleThumbnail {
        let shape = DailyPuzzleSummary.trimmed(cells)
        let count = CGFloat(max(shape.columns, shape.rows, 1))
        let gap: CGFloat = 0.6
        // A very small shape keeps small squares rather than a few big blocks.
        let cell = min(5, (side - gap * (count - 1)) / count)
        return PuzzleThumbnail(cell: cell, gap: gap, cells: shape.cells, pending: pending,
                               columns: shape.columns, rows: shape.rows)
    }

    static let sample: [Int: Bool] = {
        var cells: [Int: Bool] = [:]
        func word(_ r: Int, _ c: Int, _ length: Int, across: Bool) {
            for i in 0..<length { cells[(across ? r : r + i) * 8 + (across ? c + i : c)] = false }
        }
        word(0, 2, 6, across: true); word(0, 3, 7, across: false); word(3, 0, 8, across: true)
        word(3, 5, 7, across: false); word(9, 1, 7, across: true)
        return cells
    }()

    var body: some View {
        Grid(horizontalSpacing: gap, verticalSpacing: gap) {
            ForEach(0..<rows, id: \.self) { row in
                GridRow {
                    ForEach(0..<columns, id: \.self) { col in
                        RoundedRectangle(cornerRadius: cell * 0.22)
                            .fill(color(cells[row * columns + col]))
                            .frame(width: cell, height: cell)
                    }
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func color(_ solved: Bool?) -> Color {
        switch solved {
        case nil: .clear
        case false?: pending
        case true?: Palette.green
        }
    }
}

struct WeekStatsRow: View {
    let stats: WeekStats

    var body: some View {
        ProportionalHStack(weights: [1, 1, 1.4], spacing: 1) {
            stat("\(stats.learnedThisWeek)", "bu hafta öğrenildi", color: Palette.ink)
            stat("\(stats.strugglingNow)", "zorlanılan", color: Palette.amberInk)
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 5) {
                    ForEach(stats.days, id: \.date) { day in
                        VStack(spacing: 4) {
                            Circle()
                                .strokeBorder(Palette.green, lineWidth: 1.5)
                                .background(Circle().fill(day.reviewed ? Palette.green : .clear))
                                .frame(width: 11, height: 11)
                            Text(day.initial).font(KelimeFont.ui(9, relativeTo: .caption2)).foregroundStyle(Palette.ink2)
                        }
                    }
                }
                Spacer(minLength: 0)
                if stats.streak >= 2 {
                    Text("\(stats.streak) gün üst üste").font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption)).foregroundStyle(Palette.greenInk)
                } else {
                    Text("bu hafta").font(KelimeFont.ui(12, relativeTo: .caption)).foregroundStyle(Palette.ink2)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .background(Palette.surface)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Bu hafta \(stats.days.filter(\.reviewed).count) gün tekrar" + (stats.streak >= 2 ? ", \(stats.streak) gün üst üste" : "")))
        }
        .background(Palette.line)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(Palette.line))
        .winterSnow(id: "week-stats", radius: 18)
    }

    private func stat(_ value: String, _ label: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).font(KelimeFont.ui(24, weight: .semibold, relativeTo: .title2)).foregroundStyle(color)
            Text(label).font(KelimeFont.ui(12, relativeTo: .caption)).foregroundStyle(Palette.ink2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .background(Palette.surface)
        .accessibilityElement(children: .combine)
    }
}

/// Lays children side by side with widths proportional to `weights` and a shared height
/// (the tallest child's), like CSS `grid-template-columns: 1fr 1fr 1.4fr`.
struct ProportionalHStack: Layout {
    var weights: [CGFloat]
    var spacing: CGFloat = 0

    private func widths(total: CGFloat, count: Int) -> [CGFloat] {
        let w = (0..<count).map { $0 < weights.count ? weights[$0] : 1 }
        let sum = w.reduce(0, +)
        let available = max(total - spacing * CGFloat(count - 1), 0)
        return w.map { available * $0 / sum }
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let total = proposal.width ?? 360
        let ws = widths(total: total, count: subviews.count)
        let height = zip(subviews, ws).map { $0.sizeThatFits(ProposedViewSize(width: $1, height: nil)).height }.max() ?? 0
        return CGSize(width: total, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        for (view, w) in zip(subviews, widths(total: bounds.width, count: subviews.count)) {
            view.place(at: CGPoint(x: x, y: bounds.minY), proposal: ProposedViewSize(width: w, height: bounds.height))
            x += w + spacing
        }
    }
}
