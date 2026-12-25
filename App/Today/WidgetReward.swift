import KelimeCore
import KelimeUI
import SwiftUI
import UIKit
import WidgetKit

/// The reminder card's record and the Kilit çiçeği, in the app's own defaults so that
/// "İlerlemeyi sıfırla" keeps them.
enum WidgetStore {
    private static let promptKey = "widget.prompt.state"
    private static let flowerKey = "widget.lockFlower"

    static var prompt: WidgetPrompt.State {
        get { read(promptKey) ?? WidgetPrompt.State() }
        set { write(newValue, promptKey) }
    }

    static var lockFlower: LockFlower.State {
        get { read(flowerKey) ?? LockFlower.State() }
        set { write(newValue, flowerKey) }
    }

    private static func read<T: Decodable>(_ key: String) -> T? {
        UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private static func write(_ value: some Encodable, _ key: String) {
        UserDefaults.standard.set(try? JSONEncoder().encode(value), forKey: key)
    }
}

extension AppModel {
    /// Asks WidgetKit again. No answer keeps the last one. The first widget found earns the flower.
    func refreshWidgetState() async {
        guard let families = await Self.installedWidgetFamilies() else { return }
        widgetPresent = !families.isEmpty
        if let family = families.first, !UserDefaults.standard.bool(forKey: "usage.widgetSeen") {
            UserDefaults.standard.set(true, forKey: "usage.widgetSeen")
            UsageCounter.count(.widgetInstalled, signal: .widgetInstalled(family: family))
        }
        if let earned = LockFlower.earning(lockFlower, widgetPresent: widgetPresent) {
            lockFlower = earned
            WidgetStore.lockFlower = earned
            Analytics.signal("widget.reward", [:])
        }
    }

    /// The WidgetKit family names of the widgets on the screens; nil when WidgetKit cannot say.
    private nonisolated static func installedWidgetFamilies() async -> [String]? {
        await withCheckedContinuation { continuation in
            WidgetCenter.shared.getCurrentConfigurations { result in
                continuation.resume(returning: (try? result.get())?.map { String(describing: $0.family) })
            }
        }
    }

    var showsWidgetPrompt: Bool {
        !welcomeThisLaunch
            && WidgetPrompt.isVisible(widgetPresent: widgetPresent, onboardingDone: !showOnboarding, state: widgetPrompt, today: clock.today)
    }

    /// Counts today as one of the card's days, when Bugün is what is on screen.
    func noteWidgetPromptShown() {
        guard router.tab == .today, router.todayPath.isEmpty, showsWidgetPrompt else { return }
        let next = WidgetPrompt.noteShown(widgetPrompt, on: clock.today)
        guard next != widgetPrompt else { return }
        saveWidgetPrompt(next)
        Analytics.signal("widget.prompt.shown", ["source": "today"])
    }

    func dismissWidgetPrompt() {
        var next = widgetPrompt
        next.dismissedOn = clock.today
        saveWidgetPrompt(next)
        Analytics.signal("widget.prompt.dismissed", ["source": "today"])
    }

    /// "Ekledim" in the widget guide, wherever it was opened from.
    func markWidgetAdded() {
        var next = widgetPrompt
        next.added = true
        saveWidgetPrompt(next)
    }

    private func saveWidgetPrompt(_ state: WidgetPrompt.State) {
        widgetPrompt = state
        WidgetStore.prompt = state
    }

    /// Opens the celebration over Bugün, once, when no other sheet or page is up.
    func presentLockFlowerIfDue() async {
        guard LockFlower.celebrationDue(lockFlower, screenFree: true) else { return }
        // Lets a sheet that opens on its own (a notification tap, the trial summary) come first.
        try? await Task.sleep(for: .milliseconds(800))
        guard !Task.isCancelled, LockFlower.celebrationDue(lockFlower, screenFree: isTodayFree) else { return }
        router.lockFlowerPresented = true
    }

    private var isTodayFree: Bool {
        let window = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows).first(where: \.isKeyWindow)
        return !DevScreen.isShots && !welcomeThisLaunch && tapsRouted && !showOnboarding && router.tab == .today && router.todayPath.isEmpty
            && !router.sheetShown && !router.roundOpen && window?.rootViewController?.presentedViewController == nil
    }

    /// The sheet is on screen: it does not come again.
    func noteLockFlowerCelebrated() {
        lockFlower.celebrated = true
        WidgetStore.lockFlower = lockFlower
    }
}

/// The reminder on Bugün while there is no widget.
struct WidgetPromptCard: View {
    let onAdd: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 10) {
                Image(systemName: "exclamationmark.circle.fill")
                    .font(KelimeFont.ui(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Palette.amber)
                    .accessibilityHidden(true)
                Text(WidgetPrompt.title)
                    .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Button(action: onClose) {
                    Image(systemName: "xmark").font(.system(size: 13, weight: .bold)).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Kapat")
                .padding(.top, -12).padding(.trailing, -12)
            }
            Text(WidgetPrompt.text)
                .font(KelimeFont.ui(14, relativeTo: .subheadline))
                .fixedSize(horizontal: false, vertical: true)
            Button(action: onAdd) {
                Text(WidgetPrompt.button)
                    .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.amberBackground)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Palette.amberInk, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .foregroundStyle(Palette.amberInk)
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Palette.amberBackground, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .winterSnow(id: "widget-prompt", radius: 20)
    }
}

/// "Bahçene Kilit çiçeği geldi".
struct LockFlowerSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(LockFlower.assetName)
                    .resizable()
                    .scaledToFit()
                    .frame(height: 170)
                    .accessibilityHidden(true)
                Text(LockFlower.sheetTitle)
                    .font(KelimeFont.english(28, relativeTo: .title))
                    .foregroundStyle(Palette.ink)
                Text(LockFlower.sheetText)
                    .font(KelimeFont.ui(16, relativeTo: .body))
                    .foregroundStyle(Palette.ink2)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.top, 28)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: 4) {
                Button(LockFlower.gardenButton) {
                    dismiss()
                    model.openGarden()
                }
                .buttonStyle(PrimaryButtonStyle(height: 50))
                Button(LockFlower.closeButton) { dismiss() }
                    .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(Palette.background)
        }
        .screenBackground()
        .presentationDetents(typeSize.isAccessibilitySize ? [.large] : [.medium, .large])
        .presentationDragIndicator(.visible)
        .onAppear { model.noteLockFlowerCelebrated() }
    }
}
