import KelimeCore
import KelimeUI
import SwiftUI

/// The "Almanca" row above the exam lists in Kelimeler › Listeler (docs/V1_5_PLAN.md §4).
struct GermanRow: View {
    @Environment(AppModel.self) private var model
    let count: Int

    var body: some View {
        Button {
            Analytics.signal("german.opened", ["source": "words"])
            model.router.openGerman()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(German.deckName).font(KelimeFont.english(24, relativeTo: .title2))
                        if model.clock.today <= German.newUntil {
                            Text("Yeni")
                                .font(KelimeFont.ui(11, weight: .semibold, relativeTo: .caption2))
                                .foregroundStyle(Palette.onAccent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Palette.accent, in: Capsule())
                        }
                    }
                    Text(German.rowSubtitle(count))
                        .font(KelimeFont.ui(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .surfaceCard(radius: 18, padding: 14, snowID: "german")
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// The German page: the whole list under its topics, the widget switch on top.
struct GermanView: View {
    @Environment(AppModel.self) private var model
    @State private var topics: [German.Topic] = []
    @State private var shown = false
    @State private var rest: Int?
    @State private var asking = false
    @AppStorage("german.limitCardSent") private var limitSent = false

    var body: some View {
        ReadableScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(German.deckName)
                        .font(KelimeFont.english(40, relativeTo: .largeTitle))
                        .accessibilityAddTraits(.isHeader)
                    if let rest { limitCard(rest) }
                    Toggle(isOn: Binding(get: { shown }, set: { toggle($0) })) {
                        Text(German.widgetSwitch).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    }
                    .tint(Palette.green)
                    .surfaceCard(radius: 18, padding: 14, snowID: "german-switch")
                }
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                ForEach(topics) { topic in
                    Text(topic.name)
                        .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2)
                        .padding(.horizontal, 20)
                        .padding(.top, 18)
                        .padding(.bottom, 6)
                        .accessibilityAddTraits(.isHeader)
                    ForEach(topic.items) { item in
                        Button { model.router.openWord(item.id) } label: {
                            WordRow(item: WordItem(card: item.card, state: item.state, favorite: false, tags: [.almanca], locked: item.locked))
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        Rectangle().fill(Palette.line).frame(height: 1).padding(.leading, 20)
                    }
                }
            }
            .padding(.bottom, 24)
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .tint(Palette.accent)
        .task(id: model.dataVersion) { await reload() }
        .alert(German.keepEnglishTitle, isPresented: $asking) {
            Button(German.keepBoth) { Task { await model.setGermanShown(true) } }
                .keyboardShortcut(.defaultAction)
            Button(German.onlyGermanButton) { Task { await model.setGermanShown(true, onlyGerman: true) } }
        }
    }

    private func limitCard(_ rest: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(German.limitTitle).font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                Spacer(minLength: 8)
                Button {
                    Task { await model.write(rebuildQueue: false) { db in try German.dismissLimitCard(db: db) } }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Palette.ink2)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Kapat")
                .padding(.top, -12)
                .padding(.trailing, -12)
            }
            Text(German.limitText(rest))
                .font(KelimeFont.ui(15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink2)
            Button(German.proButton) { model.router.showPaywall(.german) }
                .buttonStyle(PrimaryButtonStyle(height: 44))
        }
        .surfaceCard(radius: 18, padding: 14, snowID: "german-limit")
    }

    private func toggle(_ on: Bool) {
        Task {
            if on, await model.read({ db in try German.shouldAsk(db: db) }) == true {
                asking = true
            } else {
                await model.setGermanShown(on)
            }
        }
    }

    private func reload() async {
        let data = await model.read { db in
            (try German.topics(db: db), try LearningLanguage.current(db: db).hasGerman, try German.limitCard(db: db))
        }
        guard let data else { return }
        topics = data.0
        shown = data.1
        // The card is only shown once the page is opened by someone who has seen every free word.
        rest = data.2
        if data.2 != nil && !limitSent {
            limitSent = true
            Analytics.signal("german.limitCard")
        }
    }
}
