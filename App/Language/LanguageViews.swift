import KelimeCore
import KelimeUI
import SwiftUI

/// A language's row above the exam lists in Kelimeler › Listeler (docs/V1_5_PLAN.md §4).
struct LanguageRow: View {
    @Environment(AppModel.self) private var model
    let language: Language
    let count: Int

    var body: some View {
        Button {
            Analytics.signal("lang.opened", ["source": "words", "language": language.code])
            model.router.openLanguage(language.code)
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        Text(language.name).font(KelimeFont.english(24, relativeTo: .title2))
                        if model.clock.today <= LanguageDeck.newUntil {
                            Text("Yeni")
                                .font(KelimeFont.ui(11, weight: .semibold, relativeTo: .caption2))
                                .foregroundStyle(Palette.onAccent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Palette.accent, in: Capsule())
                        }
                    }
                    Text(LanguageDeck.rowSubtitle(language, count: count))
                        .font(KelimeFont.ui(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .surfaceCard(radius: 18, padding: 14, snowID: "language-\(language.code)")
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// "Başka dil ekle" at the bottom of Listeler: the languages that are off, into Profil's switches.
struct AddLanguageRow: View {
    @Environment(AppModel.self) private var model
    let names: String

    var body: some View {
        Button { model.router.openLanguageSettings() } label: {
            HStack(spacing: 12) {
                Image(systemName: "plus.circle")
                    .font(.system(size: 22))
                    .foregroundStyle(Palette.accent)
                VStack(alignment: .leading, spacing: 4) {
                    Text(LanguageDeck.addLanguage).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    Text(names)
                        .font(KelimeFont.ui(13, relativeTo: .footnote))
                        .foregroundStyle(Palette.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Palette.ink2)
            }
            .foregroundStyle(Palette.ink)
            .surfaceCard(radius: 18, padding: 14, snowID: "language-add")
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }
}

/// A language's page: the whole list under its topics, the widget switch on top.
struct LanguageView: View {
    @Environment(AppModel.self) private var model
    let language: Language
    @State private var topics: [LanguageDeck.Topic] = []
    @State private var shown = false
    @State private var rest: Int?
    @State private var asking = false
    @State private var free = LanguageDeck.defaultFreeCount

    var body: some View {
        ReadableScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(language.name)
                        .font(KelimeFont.english(40, relativeTo: .largeTitle))
                        .accessibilityAddTraits(.isHeader)
                    if let rest { limitCard(rest) }
                    Toggle(isOn: Binding(get: { shown }, set: { toggle($0) })) {
                        Text(LanguageDeck.widgetSwitch).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    }
                    .tint(Palette.green)
                    .surfaceCard(radius: 18, padding: 14, snowID: "language-switch-\(language.code)")
                }
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                ForEach(topics) { topic in
                    WordGroupHeader(title: topic.name, count: LanguageDeck.wordCount(topic.items.count))
                    ForEach(topic.items) { item in
                        Button { model.router.openWord(item.id) } label: {
                            WordRow(item: WordItem(card: item.card, state: item.state, favorite: false, tags: [], locked: item.locked))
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
        .alert(LanguageDeck.keepEnglishTitle, isPresented: $asking) {
            Button(LanguageDeck.keepEnglish) { Task { await model.setShown(language, true) } }
                .keyboardShortcut(.defaultAction)
            Button(LanguageDeck.onlyButton(language)) { Task { await model.setShown(language, true, onlyThis: true) } }
        }
    }

    private func limitCard(_ rest: Int) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                Text(LanguageDeck.limitTitle(free: free)).font(KelimeFont.ui(17, weight: .semibold, relativeTo: .headline))
                Spacer(minLength: 8)
                Button {
                    let language = language
                    Task { await model.write(rebuildQueue: false) { db in try LanguageDeck.dismissLimitCard(language, db: db) } }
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
            Text(LanguageDeck.limitText(rest))
                .font(KelimeFont.ui(15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink2)
            Button(LanguageDeck.proButton) { model.router.showPaywall(.language) }
                .buttonStyle(PrimaryButtonStyle(height: 44))
        }
        .surfaceCard(radius: 18, padding: 14, snowID: "language-limit-\(language.code)")
    }

    private func toggle(_ on: Bool) {
        Task {
            if on, await model.read({ db in try LanguageDeck.shouldAsk(db: db) }) == true {
                asking = true
            } else {
                await model.setShown(language, on)
            }
        }
    }

    private func reload() async {
        let language = language
        let data = await model.read { db in
            (try LanguageDeck.topics(language, db: db), try LearningLanguage.current(db: db).has(language.code),
             try LanguageDeck.limitCard(language, db: db), try LanguageDeck.freeCount(language, db: db))
        }
        guard let data else { return }
        topics = data.0
        shown = data.1
        // The card is only shown once the page is opened by someone who has seen every free word.
        rest = data.2
        free = data.3
        let sentKey = "\(language.settingsKey).limitCardSent"
        if data.2 != nil && !UserDefaults.standard.bool(forKey: sentKey) {
            UserDefaults.standard.set(true, forKey: sentKey)
            Analytics.signal("lang.limitCard", ["language": language.code])
        }
    }
}
