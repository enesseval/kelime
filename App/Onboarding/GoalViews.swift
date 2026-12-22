import KelimeCore
import KelimeUI
import SwiftUI

enum GoalKind: String, CaseIterable, Identifiable {
    case daily, yds, yokdil, ielts
    var id: String { rawValue }

    var title: String {
        switch self {
        case .daily: "Günlük İngilizce"
        case .yds: "YDS"
        case .yokdil: "YÖKDİL"
        case .ielts: "IELTS"
        }
    }

    var subtitle: String { self == .daily ? "Kendi hızında, her gün biraz" : "Sınavına özel liste ve geri sayım" }

    var deck: DeckID? {
        switch self {
        case .daily: nil
        case .yds: .yds
        case .yokdil: .yokdil
        case .ielts: .ielts
        }
    }

    init(_ choice: GoalChoice) {
        switch choice {
        case .daily: self = .daily
        case .exam(let deck, _): self = deck == .yds ? .yds : deck == .yokdil ? .yokdil : .ielts
        }
    }
}

/// The learner's pick before it is saved: a goal and, for an exam, its date (nil = "Tarih belli değil").
struct GoalDraft: Equatable {
    var kind: GoalKind = .daily
    var date: LocalDate?
    /// YÖKDİL and IELTS start without a date; the picker opens on "Tarih seç".
    var picking = false

    init(_ choice: GoalChoice = .daily) {
        kind = GoalKind(choice)
        if case .exam(_, let date) = choice { self.date = date }
    }

    var choice: GoalChoice { kind.deck.map { .exam($0, date: date) } ?? .daily }

    mutating func select(_ new: GoalKind) {
        guard new != kind else { return }
        kind = new
        date = new.deck.flatMap(ExamGoal.defaultDate)
        // YÖKDİL and IELTS ask for the date at once.
        picking = new.deck != nil && date == nil
    }
}

/// "Ne için öğreniyorsun?": the four goals and, for an exam, the date row.
struct GoalPicker: View {
    @Binding var draft: GoalDraft
    /// Onboarding sits on a sky: the rows are glass there.
    var glass = false
    /// Small side-by-side buttons (the Bugün card) instead of full rows.
    var compact = false
    /// "Günlük İngilizce" tapped (the Bugün card saves at once).
    var onDaily: (() -> Void)?
    /// "Tarih belli değil" tapped: continue or save without a date.
    var onNoDate: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: compact ? 12 : 10) {
            if compact {
                FlowLayout(spacing: 8) {
                    ForEach(GoalKind.allCases) { kind in
                        Button {
                            withAnimation(.snappy) { draft.select(kind) }
                            if kind == .daily { onDaily?() }
                        } label: {
                            Text(kind.title)
                                .font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
                                .foregroundStyle(Palette.ink)
                                .padding(.horizontal, 14)
                                .frame(minHeight: 40)
                                .background(Palette.surface2, in: Capsule())
                                .overlay(Capsule().strokeBorder(draft.kind == kind ? Palette.accent : .clear, lineWidth: 2))
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(draft.kind == kind ? .isSelected : [])
                    }
                }
            } else {
                ForEach(GoalKind.allCases) { kind in
                    Button { withAnimation(.snappy) { draft.select(kind) } } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(kind.title).font(KelimeFont.ui(18, weight: .semibold, relativeTo: .headline))
                                Text(kind.subtitle).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                            }
                            Spacer()
                            if draft.kind == kind { Image(systemName: "checkmark.circle.fill").foregroundStyle(Palette.accent) }
                        }
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 18)
                        .frame(minHeight: 60)
                        .background { if glass { Rectangle().fill(.ultraThinMaterial) } else { Palette.surface } }
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(draft.kind == kind ? Palette.accent : Palette.line, lineWidth: draft.kind == kind ? 2 : 1))
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(draft.kind == kind ? .isSelected : [])
                }
            }
            if draft.kind != .daily { dateRow }
        }
    }

    @ViewBuilder private var dateRow: some View {
        if draft.kind == .yds && !draft.picking {
            ydsInfo
        } else {
            dateQuestion
        }
    }

    /// YDS has one date: an info line instead of the question, and a text button for another date.
    private var ydsInfo: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(ExamGoal.ydsInfoLine(date: draft.date ?? ExamGoal.ydsDate, today: AppClock.system.today))
                .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
            Button(ExamGoal.ydsOtherDateButton) { draft.picking = true }
                .font(KelimeFont.ui(14, relativeTo: .subheadline))
                .foregroundStyle(Palette.accent)
                .frame(minHeight: 44, alignment: .leading)
        }
        .foregroundStyle(Palette.ink)
        .frame(maxWidth: .infinity, alignment: .leading)
        .onAppear { if draft.date == nil { draft.date = ExamGoal.ydsDate } }
    }

    @ViewBuilder private var dateQuestion: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Sınavın ne zaman?").font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                Spacer()
                if draft.date != nil && !draft.picking {
                    DatePicker("", selection: Binding(
                        get: { (draft.date ?? Self.tomorrow).startDate(in: .current) },
                        set: { draft.date = LocalDate($0, calendar: .current); draft.picking = true }
                    ), in: Date.now.addingTimeInterval(86_400)..., displayedComponents: .date)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "tr_TR"))
                } else if !draft.picking {
                    Button("Tarihi seç") { draft.picking = true }
                        .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                        .foregroundStyle(Palette.accent)
                        .frame(minHeight: 44)
                }
            }
            if draft.picking {
                // Opens by itself for YÖKDİL and IELTS: the learner is asked for a date.
                DatePicker("", selection: Binding(
                    get: { (draft.date ?? Self.tomorrow).startDate(in: .current) },
                    set: { draft.date = LocalDate($0, calendar: .current) }
                ), in: Date.now.addingTimeInterval(86_400)..., displayedComponents: .date)
                .datePickerStyle(.graphical)
                .labelsHidden()
                .environment(\.locale, Locale(identifier: "tr_TR"))
            }
            if draft.kind != .yds {
                Button { draft.date = nil; draft.picking = false; onNoDate?() } label: {
                    Text("Tarih belli değil")
                        .font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(draft.date == nil ? Palette.ink : Palette.ink2)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 40)
                        .background(Palette.surface2, in: Capsule())
                        .overlay(Capsule().strokeBorder(draft.date == nil ? Palette.accent : .clear, lineWidth: 2))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(draft.date == nil ? .isSelected : [])
            }
        }
        .foregroundStyle(Palette.ink)
    }

    private static var tomorrow: LocalDate { LocalDate(Date.now.addingTimeInterval(86_400), calendar: .current) }
}

/// Bugün's one-time goal card for learners who finished onboarding before 1.4.3.
struct GoalCard: View {
    @Environment(AppModel.self) private var app
    let onDone: (GoalChoice?) -> Void
    @State private var draft = GoalDraft()

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Seni daha iyi tanıyalım").font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                    Text("Hedefini seç, Bugün ekranını sana göre hazırlayalım.")
                        .font(KelimeFont.ui(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Button {
                    GoalCardState.markSeen()
                    onDone(nil)
                } label: { Image(systemName: "xmark").foregroundStyle(Palette.ink2).frame(width: 44, height: 44) }
                    .accessibilityLabel("Kapat")
            }
            GoalPicker(draft: $draft, compact: true, onDaily: save(.daily), onNoDate: { save(draft.choice) })
            Button("Kaydet") { save(draft.choice) }
                .buttonStyle(PrimaryButtonStyle(height: 44))
        }
        .surfaceCard()
    }

    private func save(_ choice: GoalChoice) {
        Task {
            await app.setGoal(choice, source: "today")
            onDone(choice)
        }
    }

    private func save(_ choice: GoalChoice) -> () -> Void { { save(choice) } }
}

/// `heard_from` and the `onboarding.source` signal, which goes out once.
enum OnboardingSource {
    private static let sentKey = "onboarding.sourceSent"

    static func record(_ value: HeardFrom) {
        HeardFrom.save(value)
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: sentKey) else { return }
        defaults.set(true, forKey: sentKey)
        Analytics.signal("onboarding.source", ["heardFrom": value.rawValue])
    }

    /// An invite accepted before onboarding ends becomes the answer.
    static func inviteAccepted() { record(.invite) ; HeardFrom.save(.invite) }
}

/// The one-time card's own state (UserDefaults, like the other frequency state).
enum GoalCardState {
    private static let seenKey = "goal.cardSeen"
    private static let dayKey = "goal.cardDay"

    static var seen: Bool { UserDefaults.standard.bool(forKey: seenKey) }
    static func markSeen() { UserDefaults.standard.set(true, forKey: seenKey) }

    /// The card is on screen today: no share prompt comes the same day.
    static func noteShown(today: LocalDate) { UserDefaults.standard.set(today.string, forKey: dayKey) }
    static func shownToday(_ today: LocalDate) -> Bool { UserDefaults.standard.string(forKey: dayKey) == today.string }
}

/// Ayarlar › "Hedef": the same options in a sheet.
struct GoalSheet: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var draft = GoalDraft()

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("İlerlemeni sana göre ayarlayalım").font(KelimeFont.english(30, relativeTo: .largeTitle))
                    GoalPicker(draft: $draft, onNoDate: { Task { await app.setGoal(GoalDraft(.exam(draft.kind.deck ?? .yds, date: nil)).choice, source: "profile"); dismiss() } })
                    Button("Kaydet") {
                        Task { await app.setGoal(draft.choice, source: "profile"); dismiss() }
                    }
                    .buttonStyle(PrimaryButtonStyle(height: 52))
                }
                .padding(20)
            }
            .screenBackground()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Kapat") { dismiss() } } }
            .task {
                let clock = app.clock
                let choice = await app.read { db in try ExamGoal.choice(db: db, clock: clock) } ?? .daily
                draft = GoalDraft(choice)
            }
        }
    }
}
