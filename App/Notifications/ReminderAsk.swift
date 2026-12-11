import KelimeCore
import KelimeUI
import SwiftUI
import UserNotifications

/// Asks for the daily reminder at the end of the first finished round or game, not during
/// onboarding where a cold system prompt is mostly declined. Our own card comes first; the
/// system prompt only opens when the learner says yes to it. After "Şimdi değil" it comes back
/// on study day 3 and 7, at most 3 asks, and never after the system permission was answered.
/// The counting rule is `ReminderAskRule` in KelimeCore.
enum ReminderAsk {
    private static let countKey = "reminderAsk.count"
    private static let lastDaysKey = "reminderAsk.lastStudyDays"

    /// The number of the ask to show now (1...3), or nil. `studyDays` counts days with a
    /// finished round, today included.
    static func nextAsk(studyDays: Int) async -> Int? {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        let defaults = UserDefaults.standard
        return ReminderAskRule.nextAsk(
            asks: defaults.integer(forKey: countKey), studyDays: studyDays,
            lastAskStudyDays: defaults.object(forKey: lastDaysKey) as? Int,
            permissionAsked: status != .notDetermined)
    }

    /// Geliştirici: forgets the asks (count and the study day of the last one). The system
    /// permission is not touched.
    static func reset() {
        UserDefaults.standard.removeObject(forKey: countKey)
        UserDefaults.standard.removeObject(forKey: lastDaysKey)
    }

    /// Counts the card as shown; returns its ask number.
    @discardableResult
    static func noteAsked(studyDays: Int) -> Int {
        let defaults = UserDefaults.standard
        let number = defaults.integer(forKey: countKey) + 1
        defaults.set(number, forKey: countKey)
        defaults.set(studyDays, forKey: lastDaysKey)
        return number
    }
}

/// Shows the reminder card on top of a round's result screen (`AppModel.recordStudy` opens it).
private struct ReminderAskOverResult: ViewModifier {
    @Environment(AppModel.self) private var model

    func body(content: Content) -> some View {
        @Bindable var router = model.router
        content.sheet(isPresented: $router.reminderAskPresented) {
            ReminderAskSheet().environment(model)
        }
    }
}

extension View {
    /// A round's screen carries the reminder card, so it appears over the result, not after it closes.
    func reminderAskSheet() -> some View { modifier(ReminderAskOverResult()) }
}

/// The card at the end of a round: a time, "Hatırlat" (then the system prompt) or "Şimdi değil".
struct ReminderAskSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    /// Geliştirici: only to look at the card; nothing is counted or sent.
    var preview = false

    init(preview: Bool = false) { self.preview = preview }
    @State private var time = Calendar.current.date(from: DateComponents(hour: 20, minute: 30)) ?? .now
    @State private var asking = false
    @State private var ask = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 24, weight: .semibold))
                .foregroundStyle(Palette.accent)
                .frame(width: 52, height: 52)
                .background(Palette.accentSoft, in: Circle())
            VStack(alignment: .leading, spacing: 8) {
                Text(ReminderAskRule.title)
                    .font(KelimeFont.english(30, relativeTo: .title))
                Text(ReminderAskRule.body)
                    .font(KelimeFont.ui(15, relativeTo: .body))
                    .foregroundStyle(Palette.ink2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Text("Saat").font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                Spacer()
                DatePicker("Saat", selection: $time, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .environment(\.locale, Locale(identifier: "tr_TR"))
            }
            .padding(.horizontal, 16)
            .frame(minHeight: 56)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            Spacer(minLength: 0)
            Button {
                Task { await allow() }
            } label: {
                if asking { ProgressView().tint(Palette.onAccent) } else { Text(ReminderAskRule.allowButton) }
            }
            .buttonStyle(PrimaryButtonStyle(height: 52))
            .disabled(asking)
            Button(ReminderAskRule.laterButton) {
                if !preview { Analytics.send(.reminderAsk(ask: ask, result: "later")) }
                dismiss()
            }
            .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .subheadline))
            .foregroundStyle(Palette.ink2)
            .frame(maxWidth: .infinity, minHeight: 44)
        }
        .padding(24)
        .screenBackground()
        .presentationDetents([.height(470)])
        .onAppear { if !preview { ask = ReminderAsk.noteAsked(studyDays: model.router.reminderAskStudyDays) } }
    }

    private func allow() async {
        asking = true
        let granted = await Reminder.requestAuthorization()
        if granted {
            let c = Calendar.current.dateComponents([.hour, .minute], from: time)
            let minutes = (c.hour ?? 20) * 60 + (c.minute ?? 30)
            await model.setSetting(.reminderTime, String(minutes))
            await model.rescheduleReminder()
        }
        if !preview { Analytics.send(.reminderAsk(ask: ask, result: granted ? "granted" : "denied")) }
        dismiss()
    }
}
