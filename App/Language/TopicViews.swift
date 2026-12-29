import KelimeCore
import KelimeUI
import SwiftUI

/// Bugün's way into a language's topics: how many words are learned over all of them.
struct TopicsRow: View {
    let language: Language
    /// Whether the title names the language: more than one is learned.
    let named: Bool
    let topics: [LanguageDeck.Topic]

    var body: some View {
        NavigationLink(value: Route.topics(language.code)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(LanguageDeck.topicsTitle(language, named: named)).font(KelimeFont.english(24, relativeTo: .title2))
                        Text(LanguageDeck.topicsLine(topics))
                            .font(KelimeFont.ui(13, relativeTo: .footnote))
                            .foregroundStyle(Palette.ink2)
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(Palette.ink2)
                }
                let total = topics.reduce(0) { $0 + $1.items.count }
                ThinProgressBar(fraction: total == 0 ? 0 : Double(topics.reduce(0) { $0 + $1.learned }) / Double(total), color: Palette.green)
            }
            .foregroundStyle(Palette.ink)
            .surfaceCard(radius: 18, padding: 16, snowID: "topics-\(language.code)")
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The topics in file order, each with its progress.
struct TopicList: View {
    let topics: [LanguageDeck.Topic]

    var body: some View {
        LazyVStack(spacing: 10) {
            ForEach(topics) { topic in
                NavigationLink(value: Route.topic(TopicRef(language: topic.language.code, name: topic.name))) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(topic.name).font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                            Spacer(minLength: 8)
                            Text("\(topic.learned)/\(topic.items.count)")
                                .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                                .foregroundStyle(Palette.ink2)
                        }
                        ThinProgressBar(fraction: topic.items.isEmpty ? 0 : Double(topic.learned) / Double(topic.items.count), color: Palette.green)
                    }
                    .foregroundStyle(Palette.ink)
                    .surfaceCard(radius: 16, padding: 14, snowID: "topic-\(topic.id)")
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// "Konular", opened from Bugün.
struct TopicsView: View {
    @Environment(AppModel.self) private var model
    let language: Language
    @State private var topics: [LanguageDeck.Topic] = []

    var body: some View {
        ReadableScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(LanguageDeck.topicsTitle(language, named: model.learning.codes.count > 1))
                    .font(KelimeFont.english(40, relativeTo: .largeTitle))
                    .foregroundStyle(Palette.ink)
                    .accessibilityAddTraits(.isHeader)
                TopicList(topics: topics)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .tint(Palette.accent)
        .task(id: model.dataVersion) {
            let language = language
            topics = await model.read { db in try LanguageDeck.topics(language, db: db) } ?? []
        }
    }
}

/// One topic's words with "Çalış", a Quick Review round over them. Locked words as everywhere.
struct TopicView: View {
    @Environment(AppModel.self) private var model
    let language: Language
    let name: String
    @State private var items: [LanguageDeck.Item] = []

    var body: some View {
        ReadableScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(name)
                        .font(KelimeFont.english(36, relativeTo: .largeTitle))
                        .accessibilityAddTraits(.isHeader)
                    if items.contains(where: { !$0.locked }) {
                        Button(LanguageDeck.study) { model.router.startTopic(TopicRef(language: language.code, name: name)) }
                            .buttonStyle(PrimaryButtonStyle(height: 48))
                    }
                }
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                ForEach(items) { item in
                    Button { model.router.openWord(item.id) } label: {
                        WordRow(item: WordItem(card: item.card, state: item.state, favorite: false, tags: [], locked: item.locked))
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    Rectangle().fill(Palette.line).frame(height: 1).padding(.leading, 20)
                }
            }
            .padding(.bottom, 24)
        }
        .screenBackground()
        .navigationBarTitleDisplayMode(.inline)
        .tint(Palette.accent)
        .task(id: model.dataVersion) {
            let topic = name, language = language
            items = await model.read { db in try LanguageDeck.topics(language, db: db).first { $0.name == topic }?.items ?? [] } ?? []
        }
    }
}
