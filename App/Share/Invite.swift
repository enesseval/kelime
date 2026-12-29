import CryptoKit
import KelimeCore
import KelimeUI
import Observation
import RevenueCat
import SwiftUI
import UIKit

/// POSTs to the `referral` Edge Function with the app's publishable key.
struct ReferralTransport: InviteTransport {
    static let url = URL(string: "https://elqtyiuvalanlsxuawar.supabase.co/functions/v1/referral")!

    func send(_ body: [String: String]) async throws -> Data {
        var request = URLRequest(url: Self.url, timeoutInterval: 15)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let key = await AccountManager.key
        request.setValue(key, forHTTPHeaderField: "apikey")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, _) = try await URLSession.shared.data(for: request)
        return data
    }
}

/// The user's invite code and counters, cached on the device (UserDefaults, like the other
/// frequency state), and the "Davet kodun var mı?" claim.
@MainActor
@Observable
final class InviteManager {
    nonisolated private static let rcKey = "invite.rcID"
    nonisolated private static let statusKey = "invite.status"
    private static let seenKey = "invite.seenWeeks"
    private static let checkedKey = "invite.checked"
    private static let claimedKey = "invite.claimed"
    static let interval: TimeInterval = InviteRules.statusInterval

    var client = InviteClient(transport: ReferralTransport())
    private(set) var status: InviteStatus? = InviteManager.cachedStatus()
    /// Weeks granted since the last look; the Bugün banner shows it once.
    private(set) var bannerWeeks: Int?
    private(set) var claimed = UserDefaults.standard.bool(forKey: InviteManager.claimedKey)

    /// The RevenueCat user id, once the SDK is up.
    private var rcID: String? { Purchases.isConfigured ? Purchases.shared.appUserID : nil }

    nonisolated private static func cachedStatus() -> InviteStatus? {
        let d = UserDefaults.standard
        guard let data = d.data(forKey: statusKey), d.string(forKey: rcKey) != nil else { return nil }
        return try? JSONDecoder().decode(InviteStatus.self, from: data)
    }

    /// The cached code for share links (`r`); nil until the server gave one.
    nonisolated static var cachedCode: String? { cachedStatus()?.code }

    /// At launch and when the app comes forward: at most every 6 hours, at once when the
    /// RevenueCat id changed.
    func refreshIfDue(now: Date = .now) async {
        guard let rc = rcID else { return }
        let d = UserDefaults.standard
        let sameUser = d.string(forKey: Self.rcKey) == rc
        if sameUser, !InviteRules.statusDue(last: d.object(forKey: Self.checkedKey) as? Date, now: now) { return }
        await refresh()
    }

    func refresh() async {
        guard let rc = rcID else { return }
        let d = UserDefaults.standard
        let changed = d.string(forKey: Self.rcKey) != rc
        guard let fresh = await client.status(rcID: rc) else { return }
        if changed {
            // A new identity starts with a new code; its old weeks are not news.
            d.set(rc, forKey: Self.rcKey)
            d.set(fresh.weeks, forKey: Self.seenKey)
            bannerWeeks = nil
        }
        d.set(try? JSONEncoder().encode(fresh), forKey: Self.statusKey)
        d.set(Date.now, forKey: Self.checkedKey)
        status = fresh
        let seen = d.object(forKey: Self.seenKey) as? Int ?? fresh.weeks
        if let n = InviteRules.bannerWeeks(weeks: fresh.weeks, lastSeen: seen) { bannerWeeks = n }
        d.set(fresh.weeks, forKey: Self.seenKey)
    }

    func bannerShown() {
        guard let n = bannerWeeks else { return }
        Analytics.signal("invite.rewardSeen", ["count": "\(n)"])
    }

    func dismissBanner() { bannerWeeks = nil }

    /// Uses a friend's code. `purchases` is refreshed after an accepted code.
    func claim(_ raw: String, auto: Bool = false, inOnboarding: Bool = false, purchases: PurchaseManager, today: LocalDate) async -> InviteClaimResult {
        let code = InviteCode.normalize(raw)
        guard InviteCode.isValid(code) else {
            Analytics.signal("invite.claim", ["result": "not_found", "auto": "\(auto)"])
            return .notFound
        }
        guard let rc = rcID else { return .error }
        let installed = ShareMoments.installDay(today: today).startDate(in: .current)
        let result = await client.claim(
            code: code, rcID: rc, device: Self.deviceHash(),
            installedAt: ISO8601DateFormatter().string(from: installed))
        Analytics.signal("invite.claim", ["result": result.signalResult, "auto": "\(auto)"])
        if result.isOK || result == .used {
            claimed = true
            UserDefaults.standard.set(true, forKey: Self.claimedKey)
        }
        if result.isOK {
            if inOnboarding { OnboardingSource.inviteAccepted() }
            await purchases.refreshEntitlement()
        }
        return result
    }

    /// After `ok(granted: false)`: reads the entitlement again at 10 s, 60 s and 5 min; `onPro` runs
    /// once when Pro has arrived (the app shows the toast).
    func watchEntitlement(purchases: PurchaseManager, onPro: @escaping @MainActor () -> Void) {
        let wasPurchased = purchases.isPurchased
        Task { @MainActor in
            for delay in InviteRules.refetchDelays {
                try? await Task.sleep(for: .seconds(delay))
                await purchases.refreshEntitlement()
                if !wasPurchased, purchases.isPurchased { onPro(); return }
            }
        }
    }

    /// SHA-256 hex of `identifierForVendor`.
    static func deviceHash() -> String {
        let id = UIDevice.current.identifierForVendor?.uuidString ?? "unknown"
        return SHA256.hash(data: Data(id.utf8)).map { String(format: "%02x", $0) }.joined()
    }
}

/// Profil › "Arkadaşını davet et": the code, the share button and the status.
struct InviteView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var items: [Any]?
    @State private var copied = false
    @State private var failed = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text(InviteRules.title).font(KelimeFont.english(34, relativeTo: .largeTitle))
                Text(InviteRules.subtitle)
                    .font(KelimeFont.ui(15, relativeTo: .body))
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
                if let code = app.invite.status?.code {
                    Button {
                        UIPasteboard.general.string = code
                        copied = true
                        Analytics.signal("invite.codeCopied")
                    } label: {
                        VStack(spacing: 6) {
                            Text(code)
                                .font(KelimeFont.ui(40, weight: .bold, relativeTo: .largeTitle))
                                .tracking(6)
                                .monospaced()
                            Text(copied ? "Kopyalandı" : "Kopyalamak için dokun")
                                .font(KelimeFont.ui(13, relativeTo: .footnote))
                                .foregroundStyle(Palette.ink2)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 22)
                        .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    Button("Davet linkini paylaş") { items = [LearnedWording.apply(InviteRules.shareText(code: code))] }
                        .buttonStyle(PrimaryButtonStyle(height: 52))
                    if let line = app.invite.status?.line {
                        Text(line)
                            .font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
                            .foregroundStyle(Palette.greenInk)
                    }
                } else if failed {
                    Text(InviteClaimResult.error.message).foregroundStyle(Palette.ink2)
                    Button("Tekrar dene") { Task { await load() } }.buttonStyle(OutlineButtonStyle())
                } else {
                    ProgressView().frame(maxWidth: .infinity).padding(.top, 30)
                }
                Spacer(minLength: 0)
            }
            .padding(20)
            .screenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Bitti") { dismiss() }.fontWeight(.semibold) } }
            .sheet(isPresented: Binding(get: { items != nil }, set: { if !$0 { items = nil } })) {
                ActivitySheet(items: items ?? []) { completed, activity in
                    if completed { Analytics.signal("invite.shared", ["target": ShareMoments.target(activity)]) }
                }
                .presentationDetents([.medium, .large])
            }
            .task {
                Analytics.signal("invite.opened")
                await load()
            }
        }
    }

    private func load() async {
        failed = false
        await app.invite.refresh()
        failed = app.invite.status == nil
    }
}

/// "Davet kodun var mı?": a 6 letter field, "Kullan" and the answer.
struct InviteCodeEntryView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var message: String?
    @State private var busy = false
    @State private var done = false

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 16) {
                Text("Davet kodun var mı?").font(KelimeFont.english(30, relativeTo: .largeTitle))
                TextField("KOD", text: $text)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(KelimeFont.ui(28, weight: .bold, relativeTo: .title))
                    .monospaced()
                    .padding(14)
                    .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .onChange(of: text) { _, new in
                        let clean = String(InviteCode.normalize(new).prefix(InviteCode.length))
                        if clean != new { text = clean }
                    }
                if let message {
                    Text(message)
                        .font(KelimeFont.ui(15, relativeTo: .body))
                        .foregroundStyle(done ? Palette.greenInk : Palette.ink2)
                }
                Button("Kullan") { Task { await use() } }
                    .buttonStyle(PrimaryButtonStyle(height: 52))
                    .disabled(busy || done || !InviteCode.isValid(InviteCode.normalize(text)))
                Spacer(minLength: 0)
            }
            .padding(20)
            .screenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Kapat") { dismiss() }.fontWeight(.semibold) } }
        }
    }

    private func use() async {
        busy = true
        let result = await app.invite.claim(text, inOnboarding: app.showOnboarding, purchases: app.purchases, today: app.clock.today)
        message = result.message
        done = result.isOK
        if result == .ok(granted: false) {
            let app = app
            app.invite.watchEntitlement(purchases: app.purchases) { app.pendingToast = InviteRules.grantedToast }
        }
        busy = false
    }
}

/// The Bugün strip for the inviter: new weeks of Pro from friends.
struct InviteBanner: View {
    @Environment(AppModel.self) private var app

    var body: some View {
        if let n = app.invite.bannerWeeks {
            HStack(spacing: 10) {
                Image(systemName: "gift").foregroundStyle(Palette.accent)
                Text(InviteRules.bannerText(n))
                    .font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
                Spacer(minLength: 0)
                Button { app.invite.dismissBanner() } label: { Image(systemName: "xmark").foregroundStyle(Palette.ink2) }
                    .accessibilityLabel("Kapat")
            }
            .padding(14)
            .background(Palette.accentSoft, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .onAppear { app.invite.bannerShown() }
        }
    }
}
