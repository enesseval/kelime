import Foundation
import GRDB
import KelimeCore
import Observation
import RevenueCat
import SwiftUI
import UIKit
import UserNotifications

/// Geliştirici › "Otomatik test" (docs/V1_4_3_PLAN.md §9): runs the 1.4.3 scenarios in an isolated
/// temporary database with a virtual clock, reads live RevenueCat / store / Supabase data without
/// buying anything, never stops at a failure, and writes `Documents/autotest-{date}.log`.
/// Only where `DevTools.isAvailable`. Launch with `-autotest 1` to run it without taps.
@MainActor
@Observable
final class AutoTestRunner {
    enum Outcome: String { case passed = "geçti", failed = "kaldı", skipped = "atlandı" }

    struct Result: Identifiable {
        let id = UUID()
        let group: String
        let name: String
        let outcome: Outcome
        let note: String
        let seconds: Double
    }

    private struct Skip: Error { let reason: String }
    private struct Fail: Error { let reason: String }

    private(set) var results: [Result] = []
    private(set) var running = false
    private(set) var finished = false
    private(set) var logURL: URL?
    private(set) var current = ""

    var passed: Int { results.filter { $0.outcome == .passed }.count }
    var failed: Int { results.filter { $0.outcome == .failed }.count }
    var skipped: Int { results.filter { $0.outcome == .skipped }.count }
    var summary: String { "\(passed) geçti · \(failed) kaldı · \(skipped) atlandı" }

    /// The `-autotest 1` launch switch (DevTools only).
    static var launchRequested: Bool { DevTools.isAvailable && UserDefaults.standard.integer(forKey: "autotest") == 1 }

    private let purchases: PurchaseManager
    private let cardsURL: URL?
    private var group = ""

    init(purchases: PurchaseManager) {
        self.purchases = purchases
        self.cardsURL = Bundle.main.url(forResource: "cards", withExtension: "json", subdirectory: "Content")
    }

    // MARK: Plumbing

    private func step(_ name: String, _ body: () async throws -> String) async {
        current = name
        let started = Date()
        var outcome = Outcome.passed
        var note = ""
        do { note = try await body() }
        catch let skip as Skip { outcome = .skipped; note = skip.reason }
        catch let fail as Fail { outcome = .failed; note = fail.reason }
        catch { outcome = .failed; note = "\(error)" }
        results.append(Result(group: group, name: name, outcome: outcome, note: note, seconds: Date().timeIntervalSince(started)))
    }

    private func expect(_ condition: Bool, _ message: @autoclosure () -> String) throws {
        if !condition { throw Fail(reason: message()) }
    }

    private func isolatedDatabase() async throws -> AppDatabase {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent("autotest-\(UUID().uuidString)")
        let db = try AppDatabase.open(at: directory.appendingPathComponent("test.sqlite"))
        guard let cardsURL else { throw Skip(reason: "Paketteki kelime dosyası yok") }
        _ = try await ContentImporter.importIfNeeded(try Data(contentsOf: cardsURL), into: db)
        return db
    }

    /// A clock frozen at day `n` after 2027-01-04 (UTC+3, noon).
    nonisolated private func clock(day n: Int, minute: Int = 0) -> AppClock {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        let base = calendar.date(from: DateComponents(year: 2027, month: 1, day: 4, hour: 12))!
        let date = calendar.date(byAdding: .day, value: n, to: base)!.addingTimeInterval(TimeInterval(minute * 60))
        let frozen = calendar
        return AppClock(now: { date }, calendar: { frozen })
    }

    private func answer(_ db: AppDatabase, _ id: String, _ correct: Bool, day: Int, minute: Int = 0, source: ReviewSource = .quickReview) async throws {
        let c = clock(day: day, minute: minute)
        try await db.writer.write { db in
            _ = try LearningStore.record(.answered(correct: correct), cardID: id, source: source, clock: c, db: db)
        }
    }

    // MARK: Run

    func run() async {
        guard !running else { return }
        running = true
        finished = false
        results = []
        let started = Date()
        await groupA(); await groupB(); await groupC(); await groupD()
        await groupE(); await groupF(); await groupG(); await groupH(); await groupI()
        current = ""
        running = false
        finished = true
        writeLog(started: started)
    }

    // A. Onboarding setting writes.
    private func groupA() async {
        group = "A Hedef"
        await step("YDS: tarih sorulmadan 28 Mart 2027 yazılır") {
            let db = try await isolatedDatabase()
            try await db.writer.write { db in try ExamGoal.apply(.exam(.yds, date: ExamGoal.defaultDate(for: .yds)), db: db) }
            let (exam, date) = try await db.reader.read { db in (try Settings.string(.exam, in: db), try Settings.date(.examDate, in: db)) }
            try expect(exam == DeckID.yds.rawValue, "exam=\(exam ?? "nil")")
            try expect(date == ExamGoal.ydsDate, "tarih=\(date?.string ?? "nil")")
            return "exam=yds, tarih=\(ExamGoal.ydsDate.string)"
        }
        await step("YDS bilgi satırı ve düğme metni") {
            let line = ExamGoal.ydsInfoLine(date: ExamGoal.ydsDate, today: AppClock.system.today)
            try expect(line.hasPrefix("YDS 2027/1 · 28 Mart 2027 · "), line)
            try expect(line.hasSuffix(" gün kaldı"), line)
            try expect(ExamGoal.ydsOtherDateButton == "Farklı bir tarihe gireceğim", "düğme metni")
            return line
        }
        await step("YÖKDİL tarihle ve tarihsiz yazılır") {
            let db = try await isolatedDatabase()
            try await db.writer.write { db in try ExamGoal.apply(.exam(.yokdil, date: LocalDate(year: 2027, month: 4, day: 11)), db: db) }
            let d1 = try await db.reader.read { db in try Settings.date(.examDate, in: db) }
            try expect(d1 == LocalDate(year: 2027, month: 4, day: 11), "tarih=\(d1?.string ?? "nil")")
            try await db.writer.write { db in try ExamGoal.apply(.exam(.yokdil, date: nil), db: db) }
            let (exam, d2) = try await db.reader.read { db in (try Settings.string(.exam, in: db), try Settings.date(.examDate, in: db)) }
            try expect(exam == DeckID.yokdil.rawValue && d2 == nil, "exam=\(exam ?? "nil") tarih=\(d2?.string ?? "nil")")
            return "tarihli ve tarihsiz"
        }
        await step("Günlük İngilizce ayarları temizler") {
            let db = try await isolatedDatabase()
            try await db.writer.write { db in
                try ExamGoal.apply(.exam(.yds, date: ExamGoal.ydsDate), db: db)
                try ExamGoal.apply(.daily, db: db)
            }
            let exam = try await db.reader.read { db in try Settings.string(.exam, in: db) }
            try expect(exam == nil, "exam=\(exam ?? "nil")")
            return "exam temiz"
        }
    }

    // B. Update import.
    private func groupB() async {
        group = "B Güncelleme"
        await step("Paket içeriği boş veritabanına alınır, ikinci alım değiştirmez") {
            let db = try await isolatedDatabase()
            let first = try await db.reader.read { db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card") ?? 0 }
            try expect(first > 2000, "kart sayısı \(first)")
            _ = try await ContentImporter.importIfNeeded(try Data(contentsOf: cardsURL!), into: db)
            let second = try await db.reader.read { db in try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card") ?? 0 }
            try expect(first == second, "\(first) -> \(second)")
            return "\(first) kart"
        }
        await step("Eski yanlışlar son 30 günden Zorlandıklar listesine alınır") {
            let db = try await isolatedDatabase()
            let id = try await db.reader.read { db in try String.fetchOne(db, sql: "SELECT id FROM card ORDER BY id LIMIT 1") ?? "" }
            let c = clock(day: 0)
            try await db.writer.write { db in
                _ = try LearningStore.record(.answered(correct: false), cardID: id, source: .widget, clock: c, db: db)
                try Mistakes.importHistory(db: db, today: c.today)
            }
            let n = try await db.reader.read { db in try Mistakes.count(db: db) }
            try expect(n >= 1, "liste \(n)")
            return "liste \(n)"
        }
    }

    // C. Struggling list: entry, exit, limit.
    private func groupC() async {
        group = "C Zorlandıklar"
        await step("Yanlış girer; iki farklı günde doğru çıkarır") {
            let db = try await isolatedDatabase()
            let id = try await db.reader.read { db in try String.fetchOne(db, sql: "SELECT id FROM card ORDER BY id LIMIT 1") ?? "" }
            try await answer(db, id, false, day: 0)
            func inList() async throws -> Bool { try await db.reader.read { db in try Mistakes.entries(db: db).contains { $0.cardID == id } } }
            try expect(try await inList(), "girmedi")
            try await answer(db, id, true, day: 0, minute: 5)
            try await answer(db, id, true, day: 1)
            try expect(!(try await inList()), "iki günde çıkmadı")
            return "girdi, çıktı"
        }
        await step("Zorlanılan kart ile kural girişi tek listede, çift sayılmaz") {
            let db = try await isolatedDatabase()
            let ids = try await db.reader.read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 3") }
            try await answer(db, ids[0], false, day: 0, source: .widget)       // struggling only
            try await answer(db, ids[1], false, day: 0)                          // both
            try await answer(db, ids[2], false, day: 0, source: .game)
            let (count, entries) = try await db.reader.read { db in (try Mistakes.count(db: db), try Mistakes.entries(db: db).count) }
            try expect(count == entries, "count=\(count) entries=\(entries)")
            try expect(count == 3, "beklenen 3, bulunan \(count)")
            return "\(count) kelime"
        }
        await step("Ücretsiz 10 sınırı ve metinler") {
            let db = try await isolatedDatabase()
            let ids = try await db.reader.read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 14") }
            for (i, id) in ids.enumerated() { try await answer(db, id, false, day: i, source: .game) }
            let (round, locked, total) = try await db.reader.read { db in
                (try Mistakes.roundCardIDs(db: db, isPro: false).count, try Mistakes.lockedIDs(db: db, isPro: false).count, try Mistakes.count(db: db))
            }
            try expect(total == 14, "toplam \(total)")
            try expect(round <= Mistakes.roundMax, "tur \(round)")
            try expect(locked == 4, "kilitli \(locked)")
            try expect(Mistakes.limitLine(14) == "14 zorlandığın kelime var, ilk 10'unu çalışıyorsun.", Mistakes.limitLine(14))
            try expect(Mistakes.playTitle(14) == "Zorlandıkların · 14", Mistakes.playTitle(14))
            return "toplam 14, kilitli 4, tur \(round)"
        }
        await step("Pro'da kilit yok") {
            let db = try await isolatedDatabase()
            let ids = try await db.reader.read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 12") }
            for (i, id) in ids.enumerated() { try await answer(db, id, false, day: i, source: .game) }
            let locked = try await db.reader.read { db in try Mistakes.lockedIDs(db: db, isPro: true).count }
            try expect(locked == 0, "kilitli \(locked)")
            return "kilitli 0"
        }
    }

    // D. Share moments.
    private func groupD() async {
        group = "D Paylaşım"
        let facts = ShareMomentFacts(streakDays: 7)
        await step("Kurulum günü ve ertesi gün öneri yok, 2. günden sonra var") {
            var state = ShareMomentState()
            let install = clock(day: 0).today
            func offer(_ day: Int) -> ShareMomentOffer? {
                var s = state
                let r = ShareMomentPolicy.evaluate(facts, context: .init(today: clock(day: day).today, installDay: install), state: &s)
                if day == 2 { state = s }
                return r
            }
            try expect(offer(0) == nil && offer(1) == nil, "ilk 2 günde öneri çıktı")
            try expect(offer(2) != nil, "3. günde (kurulumdan 2 gün sonra) öneri çıkmadı")
            return "0-1 sessiz, 2. gün açık"
        }
        await step("7 günde en çok 3 öneri") {
            var state = ShareMomentState()
            let install = clock(day: 0).today
            var shown = 0
            let milestones = [3, 7, 14, 30, 50]
            for (i, streak) in milestones.enumerated() {
                let f = ShareMomentFacts(streakDays: streak)
                if ShareMomentPolicy.evaluate(f, context: .init(today: clock(day: 10 + i).today, installDay: install), state: &state) != nil { shown += 1 }
            }
            try expect(shown == ShareMomentPolicy.maxPerWeek, "gösterilen \(shown)")
            return "\(shown) öneri"
        }
        await step("Reddetme sessizliği öneriyi susturur") {
            var state = ShareMomentState()
            let install = clock(day: 0).today
            state.silentUntil = clock(day: 20).today
            let r = ShareMomentPolicy.evaluate(facts, context: .init(today: clock(day: 10).today, installDay: install), state: &state)
            try expect(r == nil, "sessizlikte öneri çıktı")
            return "sessiz"
        }
        await step("Ayar kapalıyken öneri yok") {
            var state = ShareMomentState()
            let r = ShareMomentPolicy.evaluate(facts, context: .init(today: clock(day: 10).today, installDay: clock(day: 0).today, enabled: false), state: &state)
            try expect(r == nil, "kapalıyken öneri çıktı")
            return "kapalı"
        }
    }

    // E. Invite.
    private struct FakeTransport: InviteTransport {
        let answer: String
        func send(_ body: [String: String]) async throws -> Data { Data(answer.utf8) }
    }

    private func groupE() async {
        group = "E Davet"
        await step("Sunucudan gerçek kod alınır (canlı)") {
            guard Purchases.isConfigured else { throw Skip(reason: "RevenueCat kurulu değil") }
            let status = await InviteClient(transport: ReferralTransport()).status(rcID: Purchases.shared.appUserID)
            guard let status else { throw Fail(reason: "Sunucu cevap vermedi ya da kod geçersiz") }
            try expect(InviteCode.isValid(status.code), "geçersiz kod \(status.code)")
            return "kod \(status.code), katılan \(status.joined)"
        }
        await step("Cevap metinleri") {
            func claim(_ json: String) async -> InviteClaimResult {
                await InviteClient(transport: FakeTransport(answer: json)).claim(code: "ABCDEF", rcID: "x", device: "d", installedAt: "2027-01-01T00:00:00Z")
            }
            let granted = await claim(#"{"ok":true,"granted":true}"#)
            let pending = await claim(#"{"ok":true,"granted":false}"#)
            let used = await claim(#"{"ok":false,"reason":"used"}"#)
            let missing = await claim(#"{"ok":false,"reason":"not_found"}"#)
            try expect(granted == .ok(granted: true) && pending == .ok(granted: false), "ok sonuçları")
            try expect(used == .used && missing == .notFound, "red sonuçları")
            try expect(pending.message == "Kodun kaydedildi. Pro üyeliğin birkaç dakika içinde hesabına tanımlanacak.", pending.message)
            return "ok/ok(false)/used/not_found"
        }
        await step("Kabulden sonra yeniden okuma 10 sn, 60 sn, 5 dk; bildirim metni") {
            try expect(InviteRules.refetchDelays == [10, 60, 300], "gecikmeler \(InviteRules.refetchDelays)")
            try expect(InviteRules.grantedToast == "Pro üyeliğin tanımlandı!", InviteRules.grantedToast)
            let now = Date(timeIntervalSince1970: 1_800_000_000)
            try expect(InviteRules.statusDue(last: now.addingTimeInterval(-599), now: now) == false, "599 sn")
            try expect(InviteRules.statusDue(last: now.addingTimeInterval(-600), now: now), "600 sn")
            return "10/60/300 sn; durum 10 dk"
        }
    }

    // F. Campaign.
    private func groupF() async {
        group = "F Kampanya"
        await step("Canlı teklif metaverisi okunur") {
            guard Purchases.isConfigured else { throw Skip(reason: "RevenueCat kurulu değil") }
            guard let offering = try await Purchases.shared.offerings().current else { throw Fail(reason: "Güncel teklif yok") }
            let metadata = offering.metadata
            let campaign = NewYearCampaign.parse(metadata, now: AppClock.system.now)
            return campaign.map { "kampanya açık, bitiş \($0.endsDay.string), eski fiyat \($0.lifetimeWas)" } ?? "kampanya kapalı (metadata: \(metadata.keys.sorted().joined(separator: ", ")))"
        }
        await step("Şerit görünürlüğü ve × kuralı (kapatılan gün + 3 gün, 4. gün döner)") {
            guard let campaign = NewYearCampaign.parse(["campaign": "newyear", "ends": "2027-01-07T23:59:00+03:00", "lifetime_was": "699,99 TL"],
                                                      now: clock(day: -10).now) else { throw Fail(reason: "sahte kampanya okunamadı") }
            let day = { (n: Int) in campaign.endsDay.adding(days: n - 8) }   // day(1) = 31 Dec - 0 ... earlier days
            var state = NewYearCampaign.BannerState()
            try expect(campaign.bannerVisible(isLifetime: false, state: state, today: day(1)), "ilk gün görünmeli")
            state.dismissedOn = day(1)
            for n in 1...4 { try expect(!campaign.bannerVisible(isLifetime: false, state: state, today: day(n)), "\(n). gün gizli olmalı") }
            try expect(campaign.bannerVisible(isLifetime: false, state: state, today: day(5)), "5. gün (kapatmadan 4 gün sonra) dönmeli")
            try expect(!campaign.bannerVisible(isLifetime: true, state: .init(), today: day(1)), "ömür boyu sahibi görmemeli")
            return "× günü ve +3 gizli, +4 döner"
        }
        await step("Canlı mağaza fiyatı biçimi") {
            guard Purchases.isConfigured else { throw Skip(reason: "RevenueCat kurulu değil") }
            guard let lifetime = purchases.lifetime?.storeProduct else { throw Skip(reason: "Ömür boyu ürün yüklenmedi") }
            let text = purchases.lifetimeCampaignPrice ?? "-"
            let amount = NewYearCampaign.amount(text)
            return "\(lifetime.localizedPriceString) · kampanya biçimi \(text)\(amount == nil ? " (çözülemedi)" : "")"
        }
        await step("Bildirim planı ve iptali (gerçek bekleyen liste, test kimlikli)") {
            // On a test device the run asks once; the system dialog has to be answered on screen.
            var allowed = await Reminder.isAuthorized()
            if !allowed { allowed = await Reminder.requestAuthorization() }
            guard allowed else { throw Skip(reason: "Bildirim izni yok") }
            let center = UNUserNotificationCenter.current()
            let ids = ["autotest-start", "autotest-lastday"]
            let now = AppClock.system.now
            let sample = NewYearCampaign.parse(["campaign": "newyear", "ends": "2999-01-07T23:59:00+03:00", "lifetime_was": "699,99 TL"], now: now)
            guard let sample else { throw Fail(reason: "örnek kampanya oluşmadı") }
            let items = sample.notifications(price: "499,99 TL", isLifetime: false, allowed: true, enabled: true,
                                             startAlreadyPlanned: false, now: now, calendar: .current)
            try expect(!items.isEmpty, "plan boş")
            for (i, item) in items.enumerated() {
                let content = UNMutableNotificationContent()
                content.title = item.title; content.body = item.body
                let parts = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: item.date)
                try await center.add(UNNotificationRequest(identifier: ids[min(i, 1)], content: content,
                                                           trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)))
            }
            let pending = Set(await center.pendingNotificationRequests().map(\.identifier))
            center.removePendingNotificationRequests(withIdentifiers: ids)
            let after = Set(await center.pendingNotificationRequests().map(\.identifier))
            try expect(ids.prefix(items.count).allSatisfy(pending.contains), "bekleyen listede yok")
            try expect(after.isDisjoint(with: ids), "iptal edilmedi")
            return "\(items.count) bildirim planlandı, iptal edildi"
        }
    }

    // G. YDS plan.
    private func groupG() async {
        group = "G YDS planı"
        await step("Canlı ydsplan teklifi ve ürün fiyatı") {
            guard Purchases.isConfigured else { throw Skip(reason: "RevenueCat kurulu değil") }
            let offering = try await Purchases.shared.offerings().offering(identifier: YDSPlan.offeringID)
            guard let package = offering?.availablePackages.first else { throw Skip(reason: "ydsplan teklifi ya da ürünü yok (mağazada henüz onaylı değil)") }
            let price = YDSPlan.priceText(package.storeProduct.priceDecimalNumber.decimalValue)
            try expect(package.storeProduct.productIdentifier == YDSPlan.productID, "ürün \(package.storeProduct.productIdentifier)")
            return "\(package.storeProduct.productIdentifier) · \(YDSPlan.priceLine(price))"
        }
        await step("Plan hakkı tarih sınırı") {
            let ends = YDSPlan.defaultEnds
            try expect(YDSPlan.isActive(entitled: true, now: ends.addingTimeInterval(-60), ends: ends), "bitişten önce açık olmalı")
            try expect(!YDSPlan.isActive(entitled: true, now: ends.addingTimeInterval(60), ends: ends), "bitişten sonra kapalı olmalı")
            try expect(!YDSPlan.isActive(entitled: false, now: ends.addingTimeInterval(-60), ends: ends), "hak yokken kapalı olmalı")
            try expect(YDSPlan.headline(daysLeft: 97) == "YDS'ye 97 gün", "başlık")
            return "bitiş \(ends.formatted(date: .abbreviated, time: .shortened))"
        }
        await step("Mini deneme dağılımı (10 öğrenilmiş + 10 görülmemiş)") {
            let db = try await isolatedDatabase()
            let yds = try await db.reader.read { db -> [String] in
                try String.fetchAll(db, sql: "SELECT c.id FROM card c WHERE EXISTS (SELECT 1 FROM card_deck d WHERE d.card_id = c.id AND d.deck = 'yds') ORDER BY c.id LIMIT 40")
            }
            try expect(yds.count == 40, "YDS kartı \(yds.count)")
            let c = clock(day: 0)
            try await db.writer.write { db in
                for id in yds.prefix(20) {
                    _ = try LearningStore.record(.markedKnown, cardID: id, source: .wordDetail, clock: c, db: db)
                }
            }
            let picked = try await db.reader.read { db -> [String] in
                var rng = SystemRandomNumberGenerator()
                return try ExamQuiz.pickCardIDs(deck: .yds, db: db, using: &rng)
            }
            try expect(picked.count == ExamQuiz.questionCount, "soru \(picked.count)")
            let learned = try await db.reader.read { db in
                try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card_state WHERE state = 'learned' AND card_id IN (\(picked.map { _ in "?" }.joined(separator: ",")))",
                                 arguments: StatementArguments(picked)) ?? 0
            }
            try expect(learned == ExamQuiz.learnedShare, "öğrenilmiş \(learned)")
            return "20 soru, \(learned) öğrenilmiş"
        }
    }

    // H. YDS list count.
    // I. Word score and the 7/3 round (docs/V1_4_3_PLAN.md section 10).
    private func groupI() async {
        group = "I Kelime puanı"
        func score(_ db: AppDatabase, _ id: String) async throws -> Int {
            try await db.reader.read { db in try LearningStore.state(of: id, db: db).score }
        }
        func expectScore(_ db: AppDatabase, _ id: String, _ want: Int, _ label: String) async throws {
            let got = try await score(db, id)
            try expect(got == want, "\(label): \(got) != \(want)")
        }
        await step("Puan kuralları: yeni 1, doğru +1 (günde en çok +2), yanlış 0 ya da -3, biliyorum 7, zorlanıyorum 0") {
            let db = try await isolatedDatabase()
            let ids = try await db.reader.read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 3") }
            let a = ids[0]
            try await expectScore(db, a, 1, "yeni kelime")
            try await answer(db, a, true, day: 0)
            try await answer(db, a, true, day: 0, minute: 1)
            try await answer(db, a, true, day: 0, minute: 2)
            try await expectScore(db, a, 3, "aynı gün +2 sınırı:")
            try await answer(db, a, true, day: 1)
            try await answer(db, a, true, day: 2)
            try await answer(db, a, true, day: 3)
            try await expectScore(db, a, 6, "3 gün:")
            try await answer(db, a, false, day: 4)
            try await expectScore(db, a, 3, "6 -> 3:")
            try await answer(db, a, false, day: 4, minute: 1)
            try await expectScore(db, a, 0, "3 -> 0:")
            let c = clock(day: 5)
            try await db.writer.write { db in
                _ = try LearningStore.record(.markedKnown, cardID: ids[1], source: .widget, clock: c, db: db)
                _ = try LearningStore.record(.markedStruggling, cardID: a, source: .widget, clock: c, db: db)
            }
            try await expectScore(db, ids[1], 7, "biliyorum")
            try await expectScore(db, a, 0, "zorlanıyorum")
            let state = try await db.reader.read { db in try LearningStore.state(of: a, db: db).state }
            try expect(state == .struggling, "durum değişti: \(state)")
            return "1, 3, 6, 3, 0, 7, 0"
        }
        await step("İlk puan: yeni 1, zorlanılan 0 + seri, öğrenildi 5 + seri (en çok 10)") {
            let rows: [(LearningState, Int, Int)] = [(.new, 0, 1), (.struggling, 0, 0), (.struggling, 1, 1), (.learned, 0, 5), (.learned, 3, 8), (.learned, 9, 10)]
            for (state, streak, want) in rows {
                let got = WordScore.initial(state: state, streak: streak)
                try expect(got == want, "\(state) seri \(streak): \(got) != \(want)")
            }
            return "6 örnek"
        }
        await step("Hızlı Tekrar: 3 tur, 7 düşük / 3 yüksek, aynı kelime art arda turlarda yok") {
            let db = try await isolatedDatabase()
            let ids = try await db.reader.read { db -> [String] in
                let decks = try Preferences.load(db).entitledDecks
                return try CardQueries.candidates(in: decks, db: db).map(\.cardID).sorted()
            }
            try expect(ids.count >= 60, "havuz \(ids.count)")
            let picked = Array(ids.prefix(60))
            try await db.writer.write { db in
                for (i, id) in picked.enumerated() {
                    try CardState(cardID: id, state: i < 30 ? .struggling : .learned, score: i < 30 ? 0 : 6).save(db)
                }
            }
            let high = Set(picked.suffix(30))
            var rounds: [[String]] = []
            for n in 1...3 {
                let round = try await db.reader.read { db -> [String] in
                    var rng = SystemRandomNumberGenerator()
                    return try QuickReview.makeQuestions(db: db, using: &rng).map(\.id)
                }
                try await db.writer.write { db in try QuickReview.rememberRound(db: db, ids: round) }
                let h = round.filter { high.contains($0) }.count
                try expect(round.count == 10 && h == 3, "\(n). tur: \(round.count) kelime, \(h) yüksek")
                for earlier in rounds { try expect(Set(round).isDisjoint(with: earlier), "\(n). turda önceki turdan kelime var") }
                rounds.append(round)
            }
            return "3 tur: 10 kelime, 3 yüksek, kesişim yok"
        }
        await step("Zorlandıkların turu en düşük puandan başlar") {
            let db = try await isolatedDatabase()
            let ids = try await db.reader.read { db in try String.fetchAll(db, sql: "SELECT id FROM card ORDER BY id LIMIT 4") }
            for id in ids { try await answer(db, id, false, day: 0, source: .game) }
            // One of them gets a correct answer: its score rises above the others.
            try await answer(db, ids[2], true, day: 1)
            let round = try await db.reader.read { db in try Mistakes.roundCardIDs(db: db, isPro: true) }
            try expect(round.last == ids[2], "en yüksek puanlı sonda değil")
            return "\(round.count) kelime"
        }
    }

    private func groupH() async {
        group = "H Genel"
        await step("YDS listesi 1.000+ kelime") {
            let db = try await isolatedDatabase()
            let n = try await db.reader.read { db -> Int in
                try Int.fetchOne(db, sql: "SELECT COUNT(*) FROM card c WHERE EXISTS (SELECT 1 FROM card_deck d WHERE d.card_id = c.id AND d.deck = 'yds')") ?? 0
            }
            try expect(n >= 1000, "YDS kelime sayısı \(n)")
            return "\(n) kelime"
        }
    }

    // MARK: Log

    private func writeLog(started: Date) {
        let stamp = ISO8601DateFormatter().string(from: started).replacingOccurrences(of: ":", with: "-")
        var lines = ["Kilit Kelime otomatik test · \(started.formatted()) · \(summary)", ""]
        for r in results {
            lines.append("[\(r.outcome.rawValue)] \(r.group) · \(r.name) (\(String(format: "%.2f", r.seconds)) sn)" + (r.note.isEmpty ? "" : " — \(r.note)"))
        }
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let url = documents.appendingPathComponent("autotest-\(stamp).log")
        try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        // A fixed name for the newest run, so a script can copy it without knowing the time.
        try? lines.joined(separator: "\n").write(to: documents.appendingPathComponent("autotest-latest.log"), atomically: true, encoding: .utf8)
        logURL = url
    }
}

struct AutoTestView: View {
    @Environment(AppModel.self) private var app
    @State private var runner: AutoTestRunner?
    @State private var sharing = false

    var body: some View {
        let runner = runner ?? AutoTestRunner(purchases: app.purchases)
        List {
            Section {
                Button(runner.running ? "Çalışıyor: \(runner.current)" : "Otomatik test") {
                    Task { await runner.run() }
                }
                .disabled(runner.running)
                if runner.finished {
                    Text(runner.summary).font(.headline)
                    if runner.logURL != nil { Button("Kaydı paylaş") { sharing = true } }
                }
            }
            ForEach(runner.results) { r in
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(symbol(r.outcome)) \(r.group) · \(r.name)").font(.subheadline.weight(.semibold))
                    if !r.note.isEmpty { Text(r.note).font(.caption).foregroundStyle(.secondary) }
                }
            }
        }
        .navigationTitle("Otomatik test")
        .onAppear { if self.runner == nil { self.runner = runner } }
        .sheet(isPresented: $sharing) {
            if let url = runner.logURL { ActivitySheet(items: [url]) }
        }
    }

    private func symbol(_ o: AutoTestRunner.Outcome) -> String {
        switch o { case .passed: "✓"; case .failed: "✗"; case .skipped: "–" }
    }
}

/// `-inviteclaim CODE` (DevTools only): runs the real claim flow of "Davet kodum var" and logs every
/// step to `Documents/invite-claim.log`: the server answer, then the entitlement at 10 s, 60 s and 5 min.
@MainActor
enum InviteClaimProbe {
    static var requestedCode: String? {
        guard DevTools.isAvailable, let code = UserDefaults.standard.string(forKey: "inviteclaim"), !code.isEmpty else { return nil }
        return code
    }

    static func run(code: String, model: AppModel) async {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("invite-claim.log")
        var lines: [String] = []
        func log(_ text: String) {
            lines.append("\(Date.now.formatted(date: .omitted, time: .standard)) \(text)")
            try? lines.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
        }
        let purchases = model.purchases
        log("başladı kod=\(code) rcID=\(Purchases.isConfigured ? Purchases.shared.appUserID : "yok") cihaz=\(InviteManager.deviceHash().prefix(8))… isPurchased=\(purchases.isPurchased)")
        let result = await model.invite.claim(code, purchases: purchases, today: AppClock.system.today)
        log("sunucu sonucu=\(result.signalResult) granted=\(result == .ok(granted: true)) metin=\"\(result.message)\"")
        log("kabul sonrası isPurchased=\(purchases.isPurchased) \(purchases.diagnostics)")
        guard result.isOK else { log("bitti (kabul yok)"); return }
        var granted = purchases.isPurchased
        var waited: TimeInterval = 0
        for delay in InviteRules.refetchDelays {
            try? await Task.sleep(for: .seconds(delay - waited))
            waited = delay
            await purchases.refreshEntitlement()
            log("yeniden okuma \(Int(delay)) sn: isPurchased=\(purchases.isPurchased) \(purchases.diagnostics)")
            if !granted, purchases.isPurchased { granted = true; log("toast: \(InviteRules.grantedToast)") }
        }
        log("bitti isPurchased=\(purchases.isPurchased)")
    }
}
