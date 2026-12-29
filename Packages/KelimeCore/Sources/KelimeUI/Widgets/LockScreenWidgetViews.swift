import KelimeCore
import SwiftUI
import WidgetKit

// Lock-screen widgets render vibrant (monochrome): white at opacity steps only, and the word's
// state is shown by dot shape (○ yeni · ◐ zorlanılan · ● öğrenildi), never by color.

/// accessoryInline: "reluctant · isteksiz".
public struct InlineWidgetView: View {
    let entry: WidgetSnapshot

    public init(entry: WidgetSnapshot) {
        self.entry = entry
    }

    public var body: some View {
        if let card = entry.card {
            Text("\(card.shownWord) · \(card.primaryMeaning)")
                .widgetURL(WidgetLink.shown(entry, card: card, source: "lock"))
        } else {
            Text("Kilit Kelime'yi aç")
        }
    }
}

/// accessoryRectangular in Kart, Cümle and Kendini sına modes.
public struct RectangularWidgetView: View {
    let entry: WidgetSnapshot

    public init(entry: WidgetSnapshot) {
        self.entry = entry
    }

    public var body: some View {
        Group {
            if let card = entry.card {
                switch entry.mode {
                case .card:
                    cardMode(card)
                case .dictionary:
                    dictionaryMode(card)
                case .wordAndSentence:
                    wordAndSentenceMode(card)
                case .sentence:
                    sentenceMode(card)
                case .selfTest:
                    if entry.phase == .question { questionMode(card) } else { answerMode(card) }
                }
            } else {
                Text("Kelimelerini görmek için uygulamayı bir kez aç")
                    .font(KelimeFont.ui(12))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .widgetURL(entry.card.map { WidgetLink.shown(entry, card: $0, source: "lock") })
        .containerBackground(for: .widget) {
            // Sözlük sits straight on the wallpaper, like a line of text under the clock.
            if entry.mode == .dictionary { Color.clear } else { AccessoryWidgetBackground() }
        }
        .accessibilityElement(children: .combine)
    }

    /// "INEFFABLE (sıfat)" over the meaning, no plate behind it.
    private func dictionaryMode(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            // German keeps its capitals (and ä, ö, ü, ß).
            (Text(card.isEnglish ? ReviewQuestion.asciiUpper(card.word) : card.shownWord).font(KelimeFont.ui(17, weight: .bold))
                + Text(card.isPhrase ? "" : " (\(card.pos.label))").font(KelimeFont.ui(15, weight: .semibold)))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .widgetAccentable()
            Text(card.meaning)
                .font(KelimeFont.ui(14, weight: .medium))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .opacity(0.92)
        }
        .shadow(color: .black.opacity(0.25), radius: 2, y: 1)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func wordAndSentenceMode(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            card.wordText()
                .font(KelimeFont.english(22))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .widgetAccentable()
            Text(card.shownExample)
                .font(KelimeFont.english(13, italic: true))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
                .opacity(0.75)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func cardMode(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            card.wordText()
                .font(KelimeFont.english(26))
                .lineLimit(1)
                .minimumScaleFactor(card.isEnglish ? 0.6 : 0.45)
                .widgetAccentable()
            Text("\(card.pos.label) · \(card.meaning)")
                .font(KelimeFont.ui(11.5))
                .opacity(0.7)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .overlay(alignment: .topTrailing) {
            StateDot(entry.state, size: 7, color: .white).widgetAccentable()
        }
    }

    /// The English sentence over its Turkish. Long pairs step down in size until both fit
    /// whole; the Turkish is never cut off mid-word if a smaller size can hold it.
    private func sentenceMode(_ card: Card) -> some View {
        ViewThatFits(in: .vertical) {
            sentence(card, english: 15, turkish: 11)
            sentence(card, english: 13, turkish: 10.5)
            sentence(card, english: 12, turkish: 10)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func sentence(_ card: Card, english: CGFloat, turkish: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(card.shownExample)
                .font(KelimeFont.english(english, italic: true))
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
                .widgetAccentable()
            Text(card.exampleTR)
                .font(KelimeFont.ui(turkish))
                .opacity(0.65)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func questionMode(_ card: Card) -> some View {
        let pattern = card.selfTestPattern
        return VStack(alignment: .leading, spacing: 5) {
            Text("\(card.primaryMeaning) →")
                .font(KelimeFont.ui(12))
                .opacity(0.7)
                .lineLimit(1)
            (Text(pattern.first) + Text(pattern.blanks).foregroundStyle(.white.opacity(0.4)))
                .font(KelimeFont.mono(17))
                .tracking(2)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .widgetAccentable()
                .accessibilityLabel(Text("\(pattern.first) ile başlayan \(card.word.count) harfli kelime"))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func answerMode(_ card: Card) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            card.wordText()
                .font(KelimeFont.english(26))
                .lineLimit(1)
                .minimumScaleFactor(card.isEnglish ? 0.6 : 0.45)
                .widgetAccentable()
            Text(card.meaning)
                .font(KelimeFont.ui(11))
                .opacity(0.6)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
}

/// accessoryCircular: today's reviews against the daily target.
public struct ReviewRingWidgetView: View {
    let entry: WidgetSnapshot

    public init(entry: WidgetSnapshot) {
        self.entry = entry
    }

    public var body: some View {
        let progress = min(Double(entry.reviewedToday) / Double(max(entry.dailyTarget, 1)), 1)
        ZStack {
            Circle().stroke(.white.opacity(0.25), lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(.white.opacity(0.95), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
            VStack(spacing: 0) {
                Text("\(entry.reviewedToday)")
                    .font(KelimeFont.ui(18, weight: .bold))
                Text("/\(entry.dailyTarget)")
                    .font(KelimeFont.ui(9))
                    .opacity(0.6)
            }
        }
        .padding(4)
        .containerBackground(for: .widget) { AccessoryWidgetBackground() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Bugün \(entry.reviewedToday) / \(entry.dailyTarget) tekrar"))
    }
}
