import Foundation
import Security

/// A Pro feature the learner can use during the free trial; the end-of-trial summary counts them.
public enum TrialFeature: String, Codable, Sendable, CaseIterable {
    case archive, personalPuzzle
}

/// The free trial: everything is open for 72 hours from the first launch, no card, no store.
///
/// The state lives in the Keychain (a reinstall does not start a new trial). The clock cannot
/// give the trial more time: `lastSeen` only moves forward and the trial is measured against
/// the later of `now` and `lastSeen`.
public struct ReverseTrial: Codable, Equatable, Sendable {
    public static let duration: TimeInterval = 72 * 3600

    public var startedAt: Date
    /// The latest time the app has ever seen; setting the clock back does not undo it.
    public var lastSeen: Date
    /// `trial.ended` has been sent.
    public var endedReported = false
    /// The end-of-trial summary has been shown (or skipped because the learner bought Pro).
    public var summaryShown = false
    /// 1.5: a new install gets no trial (docs/V1_5_PLAN.md §10); the record only times the
    /// third day's offer. Optional, so records written before still decode.
    public var noTrial: Bool?
    /// This learner came from an earlier version: their games stay unlimited after a reinstall
    /// (`GameQuota.decide`). Optional, so records written before still decode.
    public var gamesUnlimited: Bool?
    /// Uses of each Pro feature while the trial ran, by `TrialFeature` raw value.
    public var usage: [String: Int] = [:]
    /// "feature:key" of uses already counted once (the same archive puzzle opened twice is one).
    public var countedKeys: [String] = []

    public init(startedAt: Date) {
        self.startedAt = startedAt
        self.lastSeen = startedAt
    }

    public var endsAt: Date { startedAt.addingTimeInterval(Self.duration) }

    /// `now` as the trial sees it: never earlier than the latest time seen.
    public func effectiveNow(_ now: Date) -> Date { max(now, lastSeen) }

    /// Open for the first 72 hours; at exactly 72 hours it is over.
    public func isActive(now: Date) -> Bool { noTrial != true && !windowOver(now: now) }

    /// The first 72 hours are over, with a trial or without.
    public func windowOver(now: Date) -> Bool { effectiveNow(now) >= endsAt }

    public func remaining(now: Date) -> TimeInterval { noTrial == true ? 0 : max(0, endsAt.timeIntervalSince(effectiveNow(now))) }

    /// When the trial opens Pro until; nil without a trial.
    public var proUntil: Date? { noTrial == true ? nil : endsAt }

    /// Whole days left for "Deneme: N gün kaldı": 3 at the start, 1 for the last day, 0 when over.
    public func daysLeft(now: Date) -> Int { Int((remaining(now: now) / 86_400).rounded(.up)) }

    public func uses(_ feature: TrialFeature) -> Int { usage[feature.rawValue] ?? 0 }
}

/// Where the trial state is kept.
public protocol TrialStore: AnyObject, Sendable {
    func load() -> TrialStoreResult
    func save(_ trial: ReverseTrial)
}

public enum TrialStoreResult: Equatable, Sendable {
    case found(ReverseTrial)
    /// Nothing stored: this is a first launch.
    case absent
    /// The store could not be read (for example a locked Keychain); not the same as absent.
    case unavailable
}

/// What `ReverseTrialManager.refresh` found.
public struct TrialSnapshot: Equatable, Sendable {
    /// nil when the store could not be read; the trial then grants nothing until it can be.
    public var trial: ReverseTrial?
    public var now: Date
    /// This call started the trial (first launch): send `trial.started`.
    public var justStarted = false
    /// This call saw the trial end for the first time: send `trial.ended`.
    public var justEnded = false

    public init(trial: ReverseTrial?, now: Date) {
        self.trial = trial
        self.now = now
    }

    public var isActive: Bool { trial?.isActive(now: now) ?? false }
    public var hasEnded: Bool { trial.map { !$0.isActive(now: now) } ?? false }
    public var windowOver: Bool { trial?.windowOver(now: now) ?? false }
    public var daysLeft: Int { trial?.daysLeft(now: now) ?? 0 }
    /// The third day's offer is due: the first 72 hours are over and it was not shown yet.
    public var summaryDue: Bool { windowOver && !(trial?.summaryShown ?? true) }
}

/// Starts, reads and updates the trial state in a `TrialStore`.
///
/// The state is kept in memory after the first read. The store (the Keychain) is written when a
/// flag changes, when the trial starts, on a use of a Pro feature, and when `lastSeen` has moved
/// more than `lastSeenWriteInterval` past what is stored, so `refresh` is cheap to call often.
public final class ReverseTrialManager: @unchecked Sendable {
    public static let lastSeenWriteInterval: TimeInterval = 3600

    private let store: TrialStore
    private let lock = NSLock()
    private var cached: ReverseTrial?
    /// `lastSeen` as stored.
    private var savedLastSeen: Date?

    /// Up to 1.4 a first launch started a trial; the app no longer does (`false`).
    private let startsTrials: Bool

    public init(store: TrialStore, startsTrials: Bool = true) {
        self.store = store
        self.startsTrials = startsTrials
    }

    /// The trial from memory or the store; nil when nothing is stored (or it cannot be read).
    private func loaded() -> ReverseTrial? {
        if let cached { return cached }
        guard case .found(let found) = store.load() else { return nil }
        cached = found
        savedLastSeen = found.lastSeen
        return found
    }

    private func persist(_ trial: ReverseTrial) {
        store.save(trial)
        cached = trial
        savedLastSeen = trial.lastSeen
    }

    /// Reads the state at `now`, starting the trial on the first call ever, and moves
    /// `lastSeen` forward. Call at launch and whenever the app comes to the foreground.
    @discardableResult
    public func refresh(now: Date, newInstall: Bool = true, gamesUnlimited: Bool = false) -> TrialSnapshot {
        lock.lock(); defer { lock.unlock() }
        var trial: ReverseTrial
        var snapshot = TrialSnapshot(trial: nil, now: now)
        var mustSave = false
        if let cached {
            trial = cached
        } else {
            switch store.load() {
            case .unavailable:
                return snapshot
            case .absent:
                trial = ReverseTrial(startedAt: now)
                if startsTrials {
                    snapshot.justStarted = true
                } else {
                    trial.noTrial = true
                    trial.endedReported = true
                    // Someone who was already using the app is not offered the third day.
                    trial.summaryShown = !newInstall
                }
                mustSave = true
            case .found(let found):
                trial = found
                savedLastSeen = found.lastSeen
            }
        }
        trial.lastSeen = max(trial.lastSeen, now)
        if gamesUnlimited, trial.gamesUnlimited != true {
            trial.gamesUnlimited = true
            mustSave = true
        }
        if !trial.isActive(now: now), !trial.endedReported {
            trial.endedReported = true
            snapshot.justEnded = true
            mustSave = true
        }
        if let saved = savedLastSeen, trial.lastSeen.timeIntervalSince(saved) > Self.lastSeenWriteInterval { mustSave = true }
        if mustSave { persist(trial) } else { cached = trial }
        snapshot.trial = trial
        return snapshot
    }

    /// Counts one use of a Pro feature while the trial is running; ignored after it.
    /// With a `key`, the same key counts once (for example an archive puzzle's day).
    public func note(_ feature: TrialFeature, key: String? = nil, by count: Int = 1, now: Date) {
        lock.lock(); defer { lock.unlock() }
        guard var trial = loaded(), trial.isActive(now: now) else { return }
        if let key {
            let id = "\(feature.rawValue):\(key)"
            guard !trial.countedKeys.contains(id) else { return }
            trial.countedKeys.append(id)
        }
        trial.usage[feature.rawValue, default: 0] += count
        trial.lastSeen = max(trial.lastSeen, now)
        persist(trial)
    }

    /// The summary will not be shown again.
    public func markSummaryShown() {
        lock.lock(); defer { lock.unlock() }
        guard var trial = loaded() else { return }
        trial.summaryShown = true
        persist(trial)
    }
}

extension ReverseTrialManager {
    /// Debug and TestFlight only: a fresh trial starting at `now`, summary not shown, no usage.
    public func devRestart(now: Date) {
        lock.lock(); defer { lock.unlock() }
        persist(ReverseTrial(startedAt: now))
    }

    /// Debug and TestFlight only: the trial ends now (start moved back 72 hours). Flags stay as
    /// they are, so the end-of-trial summary follows its normal rules; nothing is reported.
    public func devEndNow(now: Date) {
        lock.lock(); defer { lock.unlock() }
        var trial = loaded() ?? ReverseTrial(startedAt: now)
        trial.startedAt = now.addingTimeInterval(-ReverseTrial.duration)
        trial.lastSeen = max(trial.lastSeen, now)
        trial.endedReported = true
        persist(trial)
    }

    /// Debug and TestFlight only: the day skip went back to the real day. `lastSeen` (which only
    /// moves forward) is set back to `now`; a trial that is running again is as it was before:
    /// not ended, summary not shown.
    public func devRewind(now: Date) {
        lock.lock(); defer { lock.unlock() }
        guard var trial = loaded() else { return }
        trial.lastSeen = now
        if !trial.windowOver(now: now) {
            trial.endedReported = false
            trial.summaryShown = false
        }
        persist(trial)
    }

    /// Debug and TestFlight only: the trial ended one minute ago (start moved back 72 hours plus
    /// one minute), summary due. Usage counts are kept; with no trial yet, an empty one is made.
    public func devExpire(now: Date) {
        lock.lock(); defer { lock.unlock() }
        var trial = loaded() ?? ReverseTrial(startedAt: now)
        trial.startedAt = now.addingTimeInterval(-ReverseTrial.duration - 60)
        trial.lastSeen = max(trial.lastSeen, now)
        trial.endedReported = true
        trial.summaryShown = false
        persist(trial)
    }
}

/// Holds the state in memory. For tests and previews.
public final class MemoryTrialStore: TrialStore, @unchecked Sendable {
    public var trial: ReverseTrial?
    public var unavailable = false
    /// How many times `save` ran, for tests.
    public private(set) var saves = 0

    public init(_ trial: ReverseTrial? = nil) { self.trial = trial }

    public func load() -> TrialStoreResult {
        if unavailable { return .unavailable }
        return trial.map(TrialStoreResult.found) ?? .absent
    }

    public func save(_ trial: ReverseTrial) {
        saves += 1
        self.trial = trial
    }
}

/// The Keychain: survives deleting and reinstalling the app. Readable after the first unlock,
/// so a background launch on a locked phone neither fails nor restarts the trial.
public final class KeychainTrialStore: TrialStore, @unchecked Sendable {
    private let service: String
    private let account = "reverse-trial"

    public init(service: String = "com.kelimewidget.reverse-trial") { self.service = service }

    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: account]
    }

    public func load() -> TrialStoreResult {
        var request = query
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(request as CFDictionary, &item)
        if status == errSecItemNotFound { return .absent }
        guard status == errSecSuccess, let data = item as? Data else { return .unavailable }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        guard let trial = try? decoder.decode(ReverseTrial.self, from: data) else { return .unavailable }
        return .found(trial)
    }

    public func save(_ trial: ReverseTrial) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        guard let data = try? encoder.encode(trial) else { return }
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var add = query
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            SecItemAdd(add as CFDictionary, nil)
        }
    }
}
