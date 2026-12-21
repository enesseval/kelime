import Foundation

/// The invite code: 6 characters, no 0/O, 1/I/L (docs/V1_4_3_PLAN.md §3.1).
public enum InviteCode {
    public static let alphabet = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
    public static let length = 6

    /// Upper case, spaces dropped.
    public static func normalize(_ raw: String) -> String {
        raw.uppercased().filter { !$0.isWhitespace }
    }

    public static func isValid(_ code: String) -> Bool {
        code.count == length && code.allSatisfy { alphabet.contains($0) }
    }
}

/// What the server answered to `claim` (§3.2 texts).
public enum InviteClaimResult: Equatable, Sendable {
    case ok(granted: Bool)
    case notFound, selfCode, used, expired, error

    public init(reason: String) {
        switch reason {
        case "not_found": self = .notFound
        case "self": self = .selfCode
        case "used": self = .used
        case "expired": self = .expired
        default: self = .error
        }
    }

    public var message: String {
        switch self {
        case .ok(true): "1 haftalık Pro üyeliğin tanımlandı. Arkadaşına da 1 hafta eklendi."
        case .ok(false): "Kodun kaydedildi. Pro üyeliğin birkaç dakika içinde hesabına tanımlanacak."
        case .notFound: "Bu kod bulunamadı."
        case .selfCode: "Kendi kodunu kullanamazsın."
        case .used: "Bu cihazda bir davet kodu zaten kullanıldı."
        case .expired: "Davet kodları kurulumdan sonraki 7 gün içinde kullanılır."
        case .error: "Bağlanılamadı, birazdan tekrar dene."
        }
    }

    /// `invite.claim` signal `result`.
    public var signalResult: String {
        switch self {
        case .ok: "ok"
        case .notFound: "not_found"
        case .selfCode: "self"
        case .used: "used"
        case .expired: "expired"
        case .error: "error"
        }
    }

    public var isOK: Bool { if case .ok = self { true } else { false } }
}

public struct InviteStatus: Equatable, Sendable, Codable {
    public var code: String
    public var joined: Int
    public var weeks: Int
    public var capped: Bool

    public init(code: String, joined: Int, weeks: Int, capped: Bool) {
        self.code = code
        self.joined = joined
        self.weeks = weeks
        self.capped = capped
    }

    /// "{N} arkadaşın katıldı · {N} hafta Pro kazandın"; nil when nobody joined.
    public var line: String? {
        if capped { return "10 arkadaş sınırına ulaştın, teşekkürler!" }
        guard joined > 0 else { return nil }
        return "\(joined) arkadaşın katıldı · \(weeks) hafta Pro kazandın"
    }
}

/// Sends one JSON body to the `referral` function and returns the answer's bytes.
public protocol InviteTransport: Sendable {
    func send(_ body: [String: String]) async throws -> Data
}

/// The `referral` function's two calls (§3.4).
public struct InviteClient: Sendable {
    let transport: InviteTransport

    public init(transport: InviteTransport) { self.transport = transport }

    private func json(_ body: [String: String]) async -> [String: Any]? {
        guard let data = try? await transport.send(body) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    /// The user's code and counters; nil without an answer.
    public func status(rcID: String) async -> InviteStatus? {
        guard let object = await json(["action": "code", "rc_id": rcID]),
              let code = object["code"] as? String, InviteCode.isValid(code) else { return nil }
        return InviteStatus(code: code, joined: object["joined"] as? Int ?? 0,
                            weeks: object["weeks"] as? Int ?? 0, capped: object["capped"] as? Bool ?? false)
    }

    /// `installedAt` is the install time, ISO 8601; `device` the SHA-256 hex of the vendor id.
    public func claim(code: String, rcID: String, device: String, installedAt: String) async -> InviteClaimResult {
        guard let object = await json([
            "action": "claim", "code": InviteCode.normalize(code), "rc_id": rcID,
            "device": device, "platform": "ios", "installed_at": installedAt,
        ]) else { return .error }
        if object["ok"] as? Bool == true { return .ok(granted: object["granted"] as? Bool ?? false) }
        if object["ok"] as? Bool == false, let reason = object["reason"] as? String { return InviteClaimResult(reason: reason) }
        return .error
    }
}

public enum InviteRules {
    public static let claimDays = 7
    /// After an accepted code whose grant was not there yet (`granted:false`): the entitlement is read
    /// again after 10 seconds, 60 seconds and 5 minutes; when Pro arrives the toast below shows.
    public static let refetchDelays: [TimeInterval] = [10, 60, 300]
    public static let grantedToast = "Pro üyeliğin tanımlandı!"
    /// The inviter's status is read on every foreground, at most this often (10 minutes).
    public static let statusInterval: TimeInterval = 600

    /// Whether the inviter's status is due: never read, or the last read is older than `statusInterval`.
    public static func statusDue(last: Date?, now: Date) -> Bool {
        guard let last else { return true }
        return now.timeIntervalSince(last) >= statusInterval
    }

    /// Profil › "Davet kodum var": the first 7 days after install, never once a code was used.
    public static func showsCodeRow(installDay: LocalDate, today: LocalDate, claimed: Bool) -> Bool {
        !claimed && today.days(since: installDay) < claimDays
    }

    /// The banner's N: weeks granted since the last look (not friends joined, so nothing is
    /// promised past the 10 cap); nil when nothing is new.
    public static func bannerWeeks(weeks: Int, lastSeen: Int) -> Int? {
        weeks > lastSeen ? weeks - lastSeen : nil
    }

    public static func bannerText(_ n: Int) -> String { "\(n) arkadaşın katıldı, \(n) hafta Pro eklendi." }

    public static let title = "Arkadaşını davet et"
    public static let subtitle = "Arkadaşın uygulamayı kurup kodunu girince ikinize de 1 hafta Pro."

    /// The invite share text; the link is `k=invite` with `r` (§3.2).
    public static func shareText(code: String) -> String {
        "Kilit ekranında her gün İngilizce kelime öğreniyorum. Kilit Kelime'yi kur, \(code) koduyla ikimiz de 1 hafta Pro kazanalım: \(ShareLinkBuilder.link(source: "invite", code: code))"
    }
}
