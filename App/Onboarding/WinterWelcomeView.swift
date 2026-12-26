import KelimeCore
import KelimeUI
import SwiftUI

/// "Kar yağdı", once after updating to 1.4.4 (docs/SYNC.md, 1.4.4 ekleri, madde 7). Always dark, on
/// the campaign card's green: a sample card to brush the snow off, a gold box with the year-end
/// price and the button that switches the winter theme on.
struct WinterWelcomeView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let request: WhatsNewRequest
    /// Read when the screen opens, so switching the theme on does not redraw the buttons on the way out.
    @State private var themeWasOn: Bool?

    private let gold = Color(.sRGB, red: 0xF2 / 255.0, green: 0xC1 / 255.0, blue: 0x4E / 255.0)
    private let cream = Color(.sRGB, red: 0xFB / 255.0, green: 0xF7 / 255.0, blue: 0xEC / 255.0)
    private let mist = Color(.sRGB, red: 0xC9 / 255.0, green: 0xD8 / 255.0, blue: 0xC8 / 255.0)

    var body: some View {
        // The buttons sit below the scroll view: with large type the text never runs behind them.
        VStack(spacing: 0) {
            GeometryReader { geo in
                ScrollView {
                    VStack(spacing: 16) {
                        sampleCard
                            .padding(.top, max(36, geo.size.height * 0.1))
                            .padding(.bottom, 12)
                        Text(WhatsNew.winterTitle)
                            .font(KelimeFont.english(40, relativeTo: .largeTitle))
                            .foregroundStyle(cream)
                            .accessibilityAddTraits(.isHeader)
                        Text(WhatsNew.winterText)
                            .font(KelimeFont.ui(17, relativeTo: .body))
                            .foregroundStyle(mist)
                        campaignLine
                    }
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 560)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 16)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            buttons
        }
        .background {
            ZStack(alignment: .top) {
                // #123524 to #0C2117, shaded with black (see the campaign card).
                Color(.sRGB, red: 0x12 / 255.0, green: 0x35 / 255.0, blue: 0x24 / 255.0)
                LinearGradient(colors: [.black.opacity(0), .black.opacity(0.36)], startPoint: .top, endPoint: .bottom)
                if !reduceMotion { Snowfall(height: 420) }
            }
            .ignoresSafeArea()
        }
        .preferredColorScheme(.dark)
        .onAppear {
            themeWasOn = model.winterOn
            guard !request.preview else { return }
            // Whoever saw this screen does not get the "Kış teması geldi" card.
            model.hideWinterOffer()
            Analytics.signal("whatsnew.shown", ["version": WhatsNew.version])
        }
    }

    private var sampleCard: some View {
        VStack(spacing: 6) {
            Text(WhatsNew.sampleWord)
                .font(KelimeFont.english(48, relativeTo: .largeTitle))
                .foregroundStyle(cream)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(WhatsNew.sampleMeaning)
                .font(KelimeFont.english(20, relativeTo: .body, italic: true))
                .foregroundStyle(mist)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 34)
        .padding(.horizontal, 20)
        .background(.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous).strokeBorder(.white.opacity(0.14)))
        .snowCap(id: "welcome-card", style: SnowCapStyle(radius: 26, thinnest: 6, thickest: 10))
        .accessibilityElement(children: .combine)
    }

    /// Its place is kept from the start (a later price moves nothing); no place when there is no campaign.
    @ViewBuilder private var campaignLine: some View {
        let purchases = model.purchases
        if !purchases.campaignIsOff, !purchases.isLifetime {
            let price = purchases.price(.lifetime) != nil || purchases.devCampaignPreview ? purchases.lifetimeCampaignPrice : nil
            let campaign = purchases.campaign
            Button {
                model.campaignAfterWelcome = true
                close(action: "campaign")
            } label: {
                VStack(spacing: 12) {
                    Text(campaign.map { $0.welcomeLine(price: price ?? "000,00 TL", discounted: purchases.campaignDiscounted) }
                         ?? "Yılbaşı hediyesi: ömür boyu Pro 000,00 TL yerine 000,00 TL")
                        .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                        .foregroundStyle(Color(.sRGB, red: 0xF4 / 255.0, green: 0xF1 / 255.0, blue: 0xEA / 255.0))
                        .frame(maxWidth: .infinity)
                    Text(NewYearCampaign.welcomeLink)
                        .font(KelimeFont.ui(17, weight: .bold, relativeTo: .body))
                        .foregroundStyle(Color(.sRGB, red: 0x1B / 255.0, green: 0x19 / 255.0, blue: 0x16 / 255.0))
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 48)
                        .background(gold, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .padding(16)
                .background(gold.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(gold, lineWidth: 1.5))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .opacity(campaign != nil && price != nil ? 1 : 0)
            .disabled(campaign == nil || price == nil)
            .accessibilityHidden(campaign == nil || price == nil)
            .padding(.top, 4) // 20 pt under the text
        }
    }

    private var buttons: some View {
        VStack(spacing: 4) {
            if themeWasOn ?? model.winterOn {
                mainButton(WhatsNew.winterContinue) { close(action: "ok") }
            } else {
                mainButton(WhatsNew.winterTurnOn) {
                    if !request.preview { model.setWinterTheme(true) }
                    close(action: "winterOn")
                }
                Button(WhatsNew.winterLater) { close(action: "later") }
                    .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(cream)
                    .frame(maxWidth: .infinity, minHeight: 44)
                Text(WhatsNew.winterNote)
                    .font(KelimeFont.ui(12, relativeTo: .caption))
                    .foregroundStyle(mist)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 24)
        .padding(.top, 8)
        .padding(.bottom, 8)
        // The buttons stay on screen with the largest type; their own text stops growing earlier.
        .dynamicTypeSize(...DynamicTypeSize.accessibility2)
    }

    private func mainButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .body))
                .foregroundStyle(Color(.sRGB, red: 0x12 / 255.0, green: 0x35 / 255.0, blue: 0x24 / 255.0))
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(cream, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func close(action: String) {
        if !request.preview { Analytics.signal("whatsnew.closed", ["version": WhatsNew.version, "action": action]) }
        dismiss()
    }
}
