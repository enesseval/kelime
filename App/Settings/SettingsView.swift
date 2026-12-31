import KelimeCore
import KelimeUI
import SwiftUI

struct SettingsData: Sendable {
    var prefs: Preferences
    /// Levels with units; the others come as they are built.
    var levels: [CEFRLevel]
    /// The optional exam countdown.
    var exam: (exam: DeckID, date: LocalDate?)?
    /// The lock-screen countdown (Live Activity).
    var lockCountdown: Bool
    var reminderMinutes: Int?
    var speechRate: Float
    /// The languages beyond English in this build; none: no language section.
    var languages: [Language]

    static func load(db: Database) throws -> SettingsData {
        SettingsData(
            prefs: try Preferences.load(db),
            levels: try Curriculum.levels(db: db),
            exam: try ExamGoal.current(db: db),
            lockCountdown: try Settings.bool(.examCountdownOn, in: db),
            reminderMinutes: try Settings.int(.reminderTime, in: db),
            speechRate: try Settings.string(.speechRate, in: db).flatMap(Float.init) ?? 0.9,
            languages: try LanguageDeck.available(db: db)
        )
    }
}

struct SettingsView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.openURL) private var openURL
    @State private var data: SettingsData?
    @State private var showGuide = false
    @State private var toast: String?
    @State private var confirmReset = false
    @State private var sendingFeedback = false
    @State private var inviting = false
    @State private var pickingGoal = false
    @State private var enteringCode = false
    @AppStorage(ShareMoments.enabledKey) private var shareMoments = true
    @AppStorage(CampaignStore.enabledKey) private var campaignNotifications = true
    @State private var dayOffset = DevClock.dayOffset

    var body: some View {
        ReadableScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ScreenTitle(title: "Profil")
                AccountSection()
                if PurchaseManager.isOnSale { proSection }
                if let data {
                    if !data.languages.isEmpty { languageSection(data.languages) }
                    // Level and exams belong to English.
                    if app.learning.hasEnglish { levelSection(data) }
                    widgetSection(data)
                    reminderSection(data)
                    resetSection
                    appSection
                    if DevTools.isAvailable { developerSection }
                    about
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 6)
            .padding(.bottom, 24)
        }
        .winterSky()
        .screenBackground()
        .hiddenNavigationBar()
        .task(id: app.dataVersion) {
            await app.refreshWidgetState()
            data = await app.read { db in try SettingsData.load(db: db) }
        }
        .sheet(isPresented: $showGuide) { WidgetGuideView().environment(app) }
        .sheet(isPresented: $sendingFeedback) { FeedbackForm(card: nil).environment(app) }
        .sheet(isPresented: $pickingGoal) { GoalSheet().environment(app) }
        .sheet(isPresented: $inviting) { InviteView().environment(app) }
        .sheet(isPresented: $enteringCode) { InviteCodeEntryView().environment(app).presentationDetents([.medium]) }
        .toast($toast)
        .onChange(of: campaignNotifications) { _, on in
            Analytics.signal("campaign.notifications.toggle", ["on": on ? "true" : "false"])
            Task {
                if on {
                    await CampaignStore.syncNotifications(campaign: app.purchases.campaign,
                                                          lifetimePrice: app.purchases.lifetimeCampaignPrice, discounted: app.purchases.campaignDiscounted,
                                                          isLifetime: app.purchases.isLifetime)
                } else {
                    CampaignStore.cancelAll()
                }
            }
        }
    }

    // MARK: - Sections

    /// A switch per language; the last one that is on cannot be turned off.
    private func languageSection(_ extras: [Language]) -> some View {
        SettingsSection(LearningLanguage.settingsSection) {
            ForEach([Language.english] + extras, id: \.code) { language in
                if language != .english { Divider().overlay(Palette.line) }
                SettingsRow(language.name) {
                    Toggle(language.name, isOn: Binding(
                        get: { app.learning.has(language.code) },
                        set: { on in Task { await app.setLearningLanguage(app.learning.with(language.code, on: on)) } }
                    ))
                    .labelsHidden()
                    .tint(Palette.green)
                    .disabled(app.learning.codes == [language.code])
                }
            }
        }
    }

    private func levelSection(_ data: SettingsData) -> some View {
        SettingsSection("SEVİYE VE SINAV") {
            SettingsRow("Seviye") {
                Menu {
                    ForEach(CEFRLevel.allCases, id: \.self) { level in
                        if data.levels.contains(level) {
                            Button(level.rawValue) { Task { await setLevel(level) } }
                        } else {
                            Button("\(level.rawValue) · yakında") {}.disabled(true)
                        }
                    }
                } label: { valueLabel(data.prefs.level.rawValue) }
            }
            Divider().overlay(Palette.line)
            SettingsRow("Hedef") {
                Button { pickingGoal = true } label: { valueLabel(data.exam?.exam.rawValue ?? "Günlük İngilizce") }
                    .buttonStyle(.plain)
            }
            if let exam = data.exam {
                Divider().overlay(Palette.line)
                SettingsRow("Sınav") {
                    Menu {
                        ForEach(ExamCountdown.exams, id: \.self) { kind in
                            Button(kind.rawValue) { Task { await setExam((kind, exam.date)) } }
                        }
                    } label: { valueLabel(exam.exam.rawValue) }
                }
                Divider().overlay(Palette.line)
                SettingsRow("Sınav tarihi") {
                    if let date = exam.date {
                        DatePicker("", selection: Binding(
                            get: { date.startDate(in: .current) },
                            set: { picked in Task { await setExam((exam.exam, LocalDate(picked, calendar: .current))) } }
                        ), in: Date.now..., displayedComponents: .date)
                        .labelsHidden()
                        .environment(\.locale, Locale(identifier: "tr_TR"))
                    } else {
                        Button("Tarihi seç") {
                            let soon = LocalDate(Calendar.current.date(byAdding: .month, value: 2, to: .now) ?? .now, calendar: .current)
                            Task { await setExam((exam.exam, soon)) }
                        }
                        .foregroundStyle(Palette.accent)
                    }
                }
            }
            if let exam = data.exam, exam.date != nil {
                Divider().overlay(Palette.line)
                SettingsRow("Kilit ekranında geri sayım") {
                    Toggle("", isOn: Binding(
                        get: { data.lockCountdown && app.unlocksExamPlan(for: data.exam?.exam) },
                        set: { on in
                            if on && !app.unlocksExamPlan(for: data.exam?.exam) {
                                if data.exam?.exam == .yds { app.offerYDSPlan(source: "countdown", fallback: .examPlan) } else { app.router.showPaywall(.examPlan) }
                            } else {
                                Task { await app.write(rebuildQueue: false) { db in try Settings.set(.examCountdownOn, on, in: db) } }
                            }
                        }
                    ))
                    .labelsHidden()
                    .tint(Palette.green)
                }
            }
        }
    }

    private func widgetSection(_ data: SettingsData) -> some View {
        SettingsSection("WIDGET") {
            NavigationLink(value: Route.rotation) {
                SettingsRowLabel("Değişim sıklığı", value: data.prefs.effectiveRotation.label)
            }
            .buttonStyle(.plain)
            Divider().overlay(Palette.line)
            NavigationLink(value: Route.widgetMode) {
                SettingsRowLabel("Kilit ekranı görünümü", value: data.prefs.defaultWidgetMode.label)
            }
            .buttonStyle(.plain)
            Divider().overlay(Palette.line)
            SettingsRow("Gösterilecekler") {
                Menu {
                    ForEach(WidgetContent.allCases, id: \.self) { content in
                        Button(content.label) {
                            Task { await app.setWidgetContent(content) }
                        }
                    }
                } label: { valueLabel(data.prefs.widgetContent.label) }
            }
            Divider().overlay(Palette.line)
            Button {
                Analytics.signal("widget.prompt.tapped", ["source": "settings"])
                showGuide = true
            } label: {
                HStack(spacing: 6) {
                    Text("Widget nasıl eklenir?")
                        .foregroundStyle(Palette.accent)
                    Spacer(minLength: 8)
                    if let present = app.widgetPresent {
                        if !present {
                            Circle().fill(Palette.amber).frame(width: 8, height: 8).accessibilityHidden(true)
                        }
                        Text(present ? WidgetPrompt.installed : WidgetPrompt.notInstalled)
                            .foregroundStyle(Palette.ink2)
                    }
                }
                    .font(KelimeFont.ui(15, relativeTo: .body))
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func reminderSection(_ data: SettingsData) -> some View {
        SettingsSection("HATIRLATMA VE TELAFFUZ") {
            SettingsRow("Günlük hatırlatma") {
                Toggle("", isOn: Binding(
                    get: { data.reminderMinutes != nil },
                    set: { on in Task { await setReminder(on ? (data.reminderMinutes ?? 20 * 60 + 30) : nil) } }
                ))
                .labelsHidden()
                .tint(Palette.green)
            }
            if let minutes = data.reminderMinutes {
                Divider().overlay(Palette.line)
                SettingsRow("Saat") {
                    DatePicker("", selection: Binding(
                        get: { Calendar.current.date(from: DateComponents(hour: minutes / 60, minute: minutes % 60)) ?? .now },
                        set: { date in
                            let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                            Task { await setReminder((c.hour ?? 20) * 60 + (c.minute ?? 30)) }
                        }
                    ), displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "tr_TR"))
                }
            }
            Divider().overlay(Palette.line)
            SettingsRow("Paylaşım önerileri") {
                Toggle("", isOn: $shareMoments)
                    .labelsHidden()
                    .tint(Palette.green)
            }
            Divider().overlay(Palette.line)
            SettingsRow("Kampanya bildirimleri", subtitle: "İndirim ve özel tekliflerden haberdar ol") {
                Toggle("", isOn: $campaignNotifications)
                    .labelsHidden()
                    .tint(Palette.green)
            }
            Divider().overlay(Palette.line)
            SettingsRow("Ses ve hız") {
                Menu {
                    ForEach([Float(0.8), 0.9, 1.0], id: \.self) { rate in
                        Button(String(format: "%.1f×", rate)) {
                            Task { await app.setSetting(.speechRate, String(rate)) }
                            Speaker.shared.rateMultiplier = rate
                            if let sample = app.learning.main.samples.first { Speaker.shared.speak(sample) } else { Speaker.shared.speak("reluctant") }
                        }
                    }
                } label: { valueLabel(String(format: "\(app.learning.codes.compactMap { Languages.named($0)?.name }.joined(separator: ", ")) · %.1f×", data.speechRate)) }
            }
        }
    }

    /// Feedback, the legal pages and restoring purchases, as plain rows.
    /// A fixed way to Pro, so nobody has to find a locked feature first (App Review couldn't).
    /// Pro users see their plan and a link to manage the subscription instead.
    @ViewBuilder private var proSection: some View {
        if app.isPro {
            SettingsSection("ÜYELİK") {
                SettingsRow("Kilit Kelime Pro") {
                    Label(app.purchases.planLabel, systemImage: app.purchases.trialDaysLeft == nil ? "checkmark.seal.fill" : "clock")
                        .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                        .foregroundStyle(Palette.greenInk)
                }
                if app.purchases.trialDaysLeft != nil {
                    Divider().overlay(Palette.line)
                    linkRow("Pro'ya geç", systemImage: "sparkles") { app.router.showPaywall(.base) }
                } else {
                    Divider().overlay(Palette.line)
                    linkRow("Aboneliği yönet", systemImage: "creditcard") {
                        openURL(URL(string: "https://apps.apple.com/account/subscriptions")!)
                    }
                }
            }
        } else {
            Button { app.router.showPaywall(.base) } label: {
                HStack(spacing: 14) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 20, weight: .semibold))
                        .foregroundStyle(Palette.onAccent)
                        .frame(width: 44, height: 44)
                        .background(Palette.accent, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Kilit Kelime Pro").font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                        Text(app.learning.hasEnglish ? "Sınırsız liste, sınav planı, sana özel bulmaca ve daha fazlası" : app.learning.proLineWithoutEnglish)
                            .font(KelimeFont.ui(13, relativeTo: .footnote))
                            .foregroundStyle(Palette.ink2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.ink2.opacity(0.6))
                }
                .foregroundStyle(Palette.ink)
                .padding(16)
                .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .winterSnow(id: "settings-pro", radius: 16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Pro planlarını gösterir")
            if app.purchases.ydsPlanActive {
                SettingsSection("ÜYELİK") {
                    SettingsRow(YDSPlan.settingsRow) {
                        Image(systemName: "checkmark.seal.fill").foregroundStyle(Palette.greenInk)
                    }
                }
            }
        }
    }

    private var appSection: some View {
        SettingsSection("UYGULAMA") {
            if WinterTheme.isSeason(app.clock.today) {
                SettingsRow(WinterTheme.toggleTitle, subtitle: WinterTheme.toggleSubtitle) {
                    Toggle(WinterTheme.toggleTitle, isOn: Binding(
                        get: { app.winterOn },
                        set: { on in
                            app.setWinterTheme(on)
                            Analytics.signal("winter.toggle", ["on": on ? "true" : "false"])
                        }
                    ))
                        .labelsHidden()
                        .tint(Palette.green)
                }
                Divider().overlay(Palette.line)
            }
            AppIconRow()
            Divider().overlay(Palette.line)
            linkRow("Uygulamayı değerlendir", systemImage: "star") {
                ReviewAsk.noteRateRowTapped()
                Analytics.signal("review.opened")
                openURL(ReviewAsk.writeReviewURL)
            }
            Divider().overlay(Palette.line)
            linkRow(InviteRules.title, systemImage: "gift") { inviting = true }
            if InviteRules.showsCodeRow(installDay: ShareMoments.installDay(today: app.clock.today), today: app.clock.today, claimed: app.invite.claimed) {
                Divider().overlay(Palette.line)
                linkRow("Davet kodum var", systemImage: "ticket") { enteringCode = true }
            }
            Divider().overlay(Palette.line)
            linkRow("Öneri gönder", systemImage: "bubble.left") { sendingFeedback = true }
            Divider().overlay(Palette.line)
            linkRow("Gizlilik politikası", systemImage: "hand.raised") { openURL(Legal.privacyURL) }
            Divider().overlay(Palette.line)
            linkRow("Kullanım koşulları", systemImage: "doc.text") { openURL(Legal.termsURL) }
            if PurchaseManager.isOnSale {
                Divider().overlay(Palette.line)
                linkRow("Satın alımları geri yükle", systemImage: "arrow.clockwise") {
                    Task {
                        let outcome = await app.purchases.restore()
                        toast = app.purchases.restoreMessage(outcome)
                    }
                }
            }
        }
    }

    private func linkRow(_ title: String, systemImage: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: systemImage)
                    .font(.system(size: 15))
                    .foregroundStyle(Palette.ink2)
                    .frame(width: 22)
                Text(title).font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(Palette.ink)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Palette.ink2.opacity(0.6))
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var resetSection: some View {
        SettingsSection("BAŞTAN BAŞLA") {
            Button { confirmReset = true } label: {
                Text("İlerlemeyi sıfırla")
                    .font(KelimeFont.ui(15, relativeTo: .body))
                    .foregroundStyle(Palette.amberInk)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .confirmationDialog("İlerlemen sıfırlansın mı?", isPresented: $confirmReset, titleVisibility: .visible) {
                Button("Sıfırla ve baştan başla", role: .destructive) { Task { await app.resetProgress() } }
                Button("Vazgeç", role: .cancel) {}
            } message: {
                Text("Öğrendiğin ve zorlandığın kelimeler, bölümler, bulmacalar ve seçimlerin silinir; seviyeni yeniden seçersin.")
            }
        }
    }

    /// Debug and TestFlight only (see DevTools).
    private var developerSection: some View {
        SettingsSection("GELİŞTİRİCİ") {
            if PurchaseManager.isOnSale {
                Toggle(isOn: Binding(
                    get: { DevTools.forcePro },
                    set: { on in
                        DevTools.forcePro = on
                        Task {
                            await app.purchases.refreshEntitlement()
                            toast = on ? "Tüm Pro özellikleri açık" : "Ücretsiz sürüm gibi davranıyor"
                        }
                    }
                )) {
                    Text("Pro'yu aç (satın almadan)")
                        .font(KelimeFont.ui(15, relativeTo: .body))
                        .foregroundStyle(Palette.ink)
                }
                .tint(Palette.accent)
                .padding(.horizontal, 16)
                .frame(minHeight: 50)
                Divider().overlay(Palette.line)
                Button { Task { toast = await app.createSampleLists() } } label: {
                    Text("Örnek listeler oluştur")
                        .font(KelimeFont.ui(15, relativeTo: .body))
                        .foregroundStyle(Palette.accent)
                        .padding(.horizontal, 16)
                        .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().overlay(Palette.line)
                NavigationLink(value: Route.paywallGallery) {
                    SettingsRowLabel("Paywall tasarımları", value: "6")
                }
                .buttonStyle(.plain)
                Divider().overlay(Palette.line)
                Button { Task { await app.purchases.refreshEntitlement() } } label: {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("RevenueCat durumu · yenile").font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(Palette.ink)
                        Text(app.purchases.diagnostics).font(KelimeFont.ui(12, relativeTo: .caption)).foregroundStyle(Palette.ink2)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                Divider().overlay(Palette.line)
            }
            NavigationLink(value: Route.autoTest) {
                SettingsRowLabel("Otomatik test", value: "")
            }
            .buttonStyle(.plain)
            Divider().overlay(Palette.line)
            NavigationLink(value: Route.usageCounters) {
                SettingsRowLabel("Kullanım sayaçları", value: "")
            }
            .buttonStyle(.plain)
            Divider().overlay(Palette.line)
            NavigationLink(value: Route.widgetLog) {
                SettingsRowLabel("Widget günlüğü ve ölçüm modu", value: "")
            }
            .buttonStyle(.plain)
            Divider().overlay(Palette.line)
            devButton("Bugünün bulmacalarını sıfırla") {
                let clock = app.clock
                await app.write(rebuildQueue: false) { db in try DevTools.resetTodaysPuzzles(db: db, clock: clock) }
                toast = "Bulmacalar sıfırlandı"
            }
            Divider().overlay(Palette.line)
            Toggle(isOn: Binding(
                get: { app.actsAsNewUser },
                set: { on in
                    Task {
                        await app.setActsAsNewUser(on)
                        toast = on ? "Yeni kullanıcı: günde 2 oyun; Pro anahtarı kapandı" : "Kurulumun kendi kararı geçerli"
                    }
                }
            )) {
                Text("Yeni kullanıcı gibi davran")
                    .font(KelimeFont.ui(15, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
            }
            .tint(Palette.accent)
            .padding(.horizontal, 16)
            .frame(minHeight: 50)
            Divider().overlay(Palette.line)
            if PurchaseManager.isOnSale {
                devButton("Denemeyi yeniden başlat") {
                    await app.purchases.devSetTrial(expired: false)
                    toast = "Deneme şimdi başladı"
                }
                Divider().overlay(Palette.line)
                devButton("Denemeyi bitir (özet hazır)") {
                    await app.purchases.devSetTrial(expired: true)
                    toast = "Deneme bitti, özet hazır"
                }
                Divider().overlay(Palette.line)
                devButton("Denemeyi şimdi bitir") {
                    await app.devEndTrialNow()
                    toast = "Deneme bitti; uygulamaya dönünce bitiş ekranı kurallara göre çıkar"
                }
                Divider().overlay(Palette.line)
            }
            VStack(alignment: .leading, spacing: 0) {
                Text("Uygulama günü: \(dayOffset >= 0 ? "+" : "")\(dayOffset)")
                    .font(KelimeFont.ui(15, relativeTo: .body))
                    .foregroundStyle(Palette.ink)
                    .padding(.horizontal, 16)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                HStack(spacing: 0) {
                    ForEach([("+1 gün", 1), ("+3 gün", 3)], id: \.1) { title, days in
                        devButton(title) { await skipDays(days) }
                    }
                    devButton("Sıfırla") { await skipDays(nil) }
                }
            }
            Divider().overlay(Palette.line)
            devButton("3. gün teklifi") { await app.devShowTrialSummary() }
            Divider().overlay(Palette.line)
            devButton("Yeni dil sayfası (1.5)") { await app.devShowWhatsNew(languagePage: true) }
            Divider().overlay(Palette.line)
            devButton("Yenilikler (1.4.0)") { await app.devShowWhatsNew() }
            Divider().overlay(Palette.line)
            devButton("Ödeme ekranını aç") { app.devShowPaywall(.base) }
            Divider().overlay(Palette.line)
            devButton("Ödeme ekranını aç (Bahçe temaları)") { app.devShowPaywall(.garden) }
            Divider().overlay(Palette.line)
            devButton("Bildirim sorusunu aç") { app.devShowReminderAsk() }
            Divider().overlay(Palette.line)
            devButton("Bildirimi 5 sn sonra gönder") { toast = await app.devSendReminderSoon() }
            Divider().overlay(Palette.line)
            devButton("Bildirim sorusunu sıfırla") {
                app.devResetReminderAsk()
                toast = "Soru sayacı sıfırlandı"
            }
            Divider().overlay(Palette.line)
            devButton("Tanıtımı yeniden göster") {
                await app.restartOnboarding()
            }
        }
    }

    private func skipDays(_ days: Int?) async {
        await app.devSkipDays(days)
        dayOffset = DevClock.dayOffset
        toast = days == nil ? "Gerçek güne dönüldü" : "Uygulama günü: +\(dayOffset)"
    }

    private func devButton(_ title: String, action: @escaping () async -> Void) -> some View {
        Button { Task { await action() } } label: {
            Text(title)
                .font(KelimeFont.ui(15, relativeTo: .body))
                .foregroundStyle(Palette.accent)
                .padding(.horizontal, 16)
                .frame(maxWidth: .infinity, minHeight: 50, alignment: .leading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var about: some View {
        VStack(spacing: 4) {
            Text("\(AppDisplayName.value) v\(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")")
                .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
            Text("Kelime listesi: New General Service List, CC BY-SA 4.0")
            Text("İçerik yapay zekâ ile üretildi ve kontrol edildi")
        }
        .font(KelimeFont.ui(12, relativeTo: .caption))
        .foregroundStyle(Palette.ink2)
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .padding(.top, 4)
    }

    // MARK: - Actions

    private func setLevel(_ level: CEFRLevel) async {
        await app.changeLevel(to: level)
    }

    private func setExam(_ exam: (DeckID, LocalDate?)?) async {
        await app.write(rebuildQueue: false) { db in
            try ExamGoal.apply(exam.map { .exam($0.0, date: $0.1) } ?? .daily, db: db)
        }
    }

    private func setReminder(_ minutes: Int?) async {
        if let minutes {
            var allowed = await Reminder.isAuthorized()
            if !allowed { allowed = await Reminder.requestAuthorization() }
            guard allowed else {
                toast = "Bildirim izni Ayarlar'dan açılabilir"
                return
            }
            await app.setSetting(.reminderTime, String(minutes))
            await app.rescheduleReminder()
        } else {
            Reminder.cancel()
            await app.setSetting(.reminderTime, nil)
        }
    }

    private func valueLabel(_ text: String) -> some View {
        HStack(spacing: 4) {
            Text(text)
            Image(systemName: "chevron.up.chevron.down").font(.system(size: 11, weight: .semibold))
        }
        .font(KelimeFont.ui(15, relativeTo: .body))
        .foregroundStyle(Palette.ink2)
        .frame(minHeight: 44)
    }
}

/// Grouped card with an uppercase caption, as in the design.
struct SettingsSection<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content

    init(_ title: String, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    /// Snow lies on the card: the title keeps clear of it (up to 8 high, and 6 above that).
    @Environment(\.winterCards) private var snowy

    var body: some View {
        VStack(alignment: .leading, spacing: snowy ? 14 : 6) {
            Text(title)
                .font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption))
                .tracking(0.7)
                .foregroundStyle(Palette.ink2)
                .padding(.leading, 4)
            VStack(spacing: 0) { content }
                .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Palette.line))
                .winterSnow(id: "settings-\(title)", radius: 16)
        }
    }
}

struct SettingsRow<Trailing: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder let trailing: Trailing

    init(_ title: String, subtitle: String? = nil, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.subtitle = subtitle
        self.trailing = trailing()
    }

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(Palette.ink)
                if let subtitle {
                    Text(subtitle).font(KelimeFont.ui(12, relativeTo: .caption)).foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            trailing
        }
        .padding(.horizontal, 16)
        // A one-line row stays 50 high; a row with a subtitle grows and keeps room above and below.
        .padding(.vertical, 10)
        .frame(minHeight: 50)
    }
}

struct SettingsRowLabel: View {
    let title: String
    let value: String

    init(_ title: String, value: String) {
        self.title = title
        self.value = value
    }

    var body: some View {
        HStack {
            Text(title).font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(Palette.ink)
            Spacer()
            Text("\(value) ›").font(KelimeFont.ui(15, relativeTo: .body)).foregroundStyle(Palette.ink2)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 50)
        .contentShape(Rectangle())
    }
}
