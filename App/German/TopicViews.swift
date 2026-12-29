import KelimeCore
import KelimeUI
import SwiftUI

/// Bugün's way into the German topics: how many words are learned over all of them.
struct TopicsRow: View {
    let topics: [German.Topic]

    var body: some View {
        NavigationLink(value: Route.topics) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(German.topicsTitle).font(KelimeFont.english(24, relativeTo: .title2))
                        Text(German.topicsLine(topics))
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
            .surfaceCard(radius: 18, padding: 16, snowID: "topics")
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The topics in file order, each with its progress.
struct TopicList: View {
    let topics: [German.Topic]

    var body: some View {
        LazyVStack(spacing: 10) {
            ForEach(topics) { topic in
                NavigationLink(value: Route.topic(topic.name)) {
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
                    .surfaceCard(radius: 16, padding: 14, snowID: "topic-\(topic.name)")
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
    @State private var topics: [German.Topic] = []

    var body: some View {
        ReadableScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(German.topicsTitle)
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
        .task(id: model.dataVersion) { topics = await model.read { db in try German.topics(db: db) } ?? [] }
    }
}

/// One topic's words with "Çalış", a Quick Review round over them. Locked words as everywhere.
struct TopicView: View {
    @Environment(AppModel.self) private var model
    let name: String
    @State private var items: [German.Item] = []

    var body: some View {
        ReadableScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: 14) {
                    Text(name)
                        .font(KelimeFont.english(36, relativeTo: .largeTitle))
                        .accessibilityAddTraits(.isHeader)
                    if items.contains(where: { !$0.locked }) {
                        Button(German.study) { model.router.startTopic(name) }
                            .buttonStyle(PrimaryButtonStyle(height: 48))
                    }
                }
                .foregroundStyle(Palette.ink)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
                ForEach(items) { item in
                    Button { model.router.openWord(item.id) } label: {
                        WordRow(item: WordItem(card: item.card, state: item.state, favorite: false, tags: [.almanca], locked: item.locked))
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
            let topic = name
            items = await model.read { db in try German.topics(db: db).first { $0.name == topic }?.items ?? [] } ?? []
        }
    }
}
