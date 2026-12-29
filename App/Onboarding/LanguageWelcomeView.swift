import KelimeCore
import KelimeUI
import SwiftUI

/// The new-language page, once after updating to 1.5 (docs/V1_5_PLAN.md §4 and §9): a lock screen
/// with a word of the new language, the button to it and "Sonra".
struct LanguageWelcomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let request: WhatsNewRequest

    private var announcement: WhatsNew.Announcement? { WhatsNew.announcement(model.languages) }

    var body: some View {
        // The buttons sit below the scroll view: with large type the text never runs behind them.
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 16) {
                    LockScreenMockup(entry: SampleContent.snapshot(model.languages.first?.language.samples.first ?? SampleContent.happy, state: .new), wallpaper: .dark)
                        .frame(height: 250)
                        .dynamicTypeSize(.large)
                        .padding(.top, 32)
                        .padding(.bottom, 8)
                    Text(announcement?.title ?? "")
                        .font(KelimeFont.english(40, relativeTo: .largeTitle))
                        .foregroundStyle(Palette.ink)
                        .accessibilityAddTraits(.isHeader)
                    Text(announcement?.body ?? "")
                        .font(KelimeFont.ui(17, relativeTo: .body))
                        .foregroundStyle(Palette.ink2)
                }
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 24)
                .padding(.bottom, 16)
            }
            .scrollBounceBehavior(.basedOnSize)
            VStack(spacing: 4) {
                Button(announcement?.open ?? "") {
                    model.languageAfterWelcome = announcement
                    close(action: "language")
                }
                .buttonStyle(PrimaryButtonStyle(height: 54))
                Button(announcement?.later ?? "Sonra") { close(action: "later") }
                    .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.ink2)
                    .frame(maxWidth: .infinity, minHeight: 44)
            }
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 24)
            .padding(.vertical, 8)
            .dynamicTypeSize(...DynamicTypeSize.accessibility2)
        }
        .screenBackground()
        .onAppear {
            guard !request.preview else { return }
            Analytics.signal("whatsnew.shown", ["version": WhatsNew.version])
        }
    }

    private func close(action: String) {
        if !request.preview { Analytics.signal("whatsnew.closed", ["version": WhatsNew.version, "action": action]) }
        dismiss()
    }
}
