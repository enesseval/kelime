import KelimeCore
import KelimeUI
import SwiftUI

// MARK: - Kelime Avı

/// Kelime Avı: find the English words in the grid from their Turkish meanings. Drag across the
/// letters (left to right or top to bottom, plus the two diagonals going right); a found word gets a green bar under it and the meaning shows its word.
struct WordSearchView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var game: WordSearch?
    @State private var found: Set<String> = []
    @State private var hints = WordSearchHints()
    @State private var selection: [WordSearch.Point] = []
    @State private var dragStart: WordSearch.Point?
    @State private var seconds = 0
    @State private var finished = false
    @State private var paywall: AppRouter.PaywallRequest?
    @State private var failed = false
    /// The current selection was wrong; shown amber until it clears.
    @State private var wrongFlash = false
    /// Counts wrong selections, for the error haptic.
    @State private var misses = 0
    @State private var sharing = false

    var body: some View {
        VStack(spacing: 0) {
            header
            if let game {
                if finished {
                    result(game)
                } else {
                    play(game)
                }
            } else if failed {
                ContentUnavailableView("Yeterli kelime yok", systemImage: "square.grid.3x3", description: Text("Widget'ında açık bir liste ya da kurs olmalı."))
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .readableWidth(640)
        .screenBackground()
        .reminderAskSheet()
        .gamesPaywall($paywall, model: model)
        .task { await load() }
        .task(id: finished) {
            while !finished && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if game != nil && !finished { seconds += 1 }
            }
        }
        .haptic(.success, trigger: found.count)
        .haptic(.error, trigger: misses)
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundStyle(Palette.ink2).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Kapat")
            Spacer()
            Text("Kelime Avı").font(KelimeFont.ui(15, weight: .semibold, relativeTo: .headline))
            Spacer()
            Text(String(format: "%d:%02d", seconds / 60, seconds % 60))
                .font(KelimeFont.ui(13, relativeTo: .footnote))
                .foregroundStyle(Palette.ink2)
                .monospacedDigit()
                .frame(width: 44)
        }
        .padding(.horizontal, 8)
    }

    private func play(_ game: WordSearch) -> some View {
        // The grid is laid out first: full width (side margins aside), never squeezed by the list.
        // What is left of the height is the list's, and it scrolls.
        GeometryReader { proxy in
            let side = max(0, proxy.size.width - 24)
            VStack(spacing: 14) {
                Text("\(found.count) / \(game.placements.count) kelime")
                    .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                    .foregroundStyle(Palette.ink2)
                grid(game)
                    .frame(width: side, height: side)
                ScrollView {
                    clues(game)
                        .padding(.horizontal, 20)
                }
                .scrollBounceBehavior(.basedOnSize)
                .frame(maxHeight: .infinity)
                Button {
                    hint(game)
                } label: {
                    Label(hints.buttonTitle(in: game, found: found), systemImage: "lightbulb")
                }
                .buttonStyle(TintedButtonStyle(height: 46))
                .disabled(!hints.canReveal(in: game, found: found))
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(.top, 8)
    }

    private func grid(_ game: WordSearch) -> some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let inset: CGFloat = 8
            let cell = (side - inset * 2) / CGFloat(game.size)
            let foundCells = Set(game.placements.filter { found.contains($0.id) }.flatMap(\.cells))
            let hintCells = Set(hints.cells(in: game, found: found))
            let center = { (p: WordSearch.Point) in CGPoint(x: inset + (CGFloat(p.col) + 0.5) * cell, y: inset + (CGFloat(p.row) + 0.5) * cell) }
            ZStack(alignment: .topLeading) {
                // Found words and the current drag are bars under the letters, like a pen on paper.
                ForEach(game.placements.filter { found.contains($0.id) }) { p in
                    bar(from: center(p.cells[0]), to: center(p.cells[p.cells.count - 1]), width: cell * 0.8)
                        .stroke(Palette.green.opacity(0.32), style: StrokeStyle(lineWidth: cell * 0.8, lineCap: .round))
                        .transition(.opacity)
                }
                ForEach(Array(hintCells), id: \.self) { p in
                    Circle().fill(Palette.amberBackground)
                        .frame(width: cell * 0.8, height: cell * 0.8)
                        .position(center(p))
                }
                if let first = selection.first, let last = selection.last {
                    bar(from: center(first), to: center(last), width: cell * 0.8)
                        .stroke((wrongFlash ? Palette.amber : Palette.accent).opacity(0.35),
                                style: StrokeStyle(lineWidth: cell * 0.8, lineCap: .round))
                }
                ForEach(0..<game.size, id: \.self) { row in
                    ForEach(0..<game.size, id: \.self) { col in
                        let p = WordSearch.Point(row: row, col: col)
                        Text(String(game.letter(at: p)))
                            .font(KelimeFont.ui(cell * 0.5, weight: foundCells.contains(p) ? .bold : .medium))
                            .foregroundStyle(foundCells.contains(p) ? Palette.greenInk : Palette.ink)
                            .frame(width: cell, height: cell)
                            .position(center(p))
                    }
                }
            }
            .frame(width: side, height: side)
            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(Palette.line))
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard let start = point(value.startLocation, cell: cell, inset: inset, size: game.size),
                              let end = point(value.location, cell: cell, inset: inset, size: game.size) else { return }
                        if dragStart == nil { Haptics.prepare() }
                        dragStart = start
                        let line = WordSearch.line(from: start, to: end) ?? [start]
                        // A light tick each time the finger reaches another letter.
                        if line.last != selection.last { Haptics.selection() }
                        selection = line
                    }
                    .onEnded { _ in
                        dragStart = nil
                        check(game)
                    }
            )
            .frame(maxWidth: .infinity)
            .animation(.easeOut(duration: 0.25), value: found)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Harf ızgarası")
        }
    }

    /// A straight segment between two letter centres; stroked wide with round caps it is a pill.
    private func bar(from a: CGPoint, to b: CGPoint, width: CGFloat) -> Path {
        Path { path in
            path.move(to: a)
            path.addLine(to: b)
        }
    }

    private func clues(_ game: WordSearch) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], alignment: .leading, spacing: 8) {
            ForEach(game.placements) { p in
                let done = found.contains(p.id)
                VStack(alignment: .leading, spacing: 1) {
                    Text(p.card.primaryMeaning)
                        .font(KelimeFont.ui(14, weight: .medium, relativeTo: .subheadline))
                        .foregroundStyle(done ? Palette.ink2 : Palette.ink)
                        .strikethrough(done)
                        .lineLimit(1)
                    Text(done ? p.card.displayWord : "\(p.letters.count) harf")
                        .font(done ? KelimeFont.english(15, relativeTo: .subheadline) : KelimeFont.ui(12, relativeTo: .caption))
                        .foregroundStyle(done ? Palette.greenInk : Palette.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func result(_ game: WordSearch) -> some View {
        GameResultView(
            title: "Kelime Avı tamam",
            headline: "\(game.placements.count) kelime",
            stats: [("süre", String(format: "%d:%02d", seconds / 60, seconds % 60)), ("ipucu", "\(hints.hintedIDs.count)")],
            words: game.placements.map(\.card),
            onAgain: {
                if model.gamesLocked { paywall = model.router.paywallRequest(.games) } else { Task { await restart() } }
            },
            onClose: { dismiss() },
            share: { style in
                GameShareCard(title: "KELİME AVI", headline: "\(game.placements.count) kelime",
                              detail: String(format: "%d:%02d", seconds / 60, seconds % 60) + " · \(hints.hintedIDs.count) ipucu",
                              words: game.placements.map(\.card), style: style)
            }
        )
    }

    // MARK: Actions

    private func point(_ location: CGPoint, cell: CGFloat, inset: CGFloat, size: Int) -> WordSearch.Point? {
        let col = Int((location.x - inset) / cell), row = Int((location.y - inset) / cell)
        guard (0..<size).contains(row), (0..<size).contains(col) else { return nil }
        return WordSearch.Point(row: row, col: col)
    }

    private func check(_ game: WordSearch) {
        guard selection.count >= 3 else {
            selection = []
            return
        }
        if let placement = game.placement(spelledBy: selection, skip: found) {
            selection = []
            found.insert(placement.id)
            let event: LearningEvent = hints.hintedIDs.contains(placement.id) ? .hintUsed : .answered(correct: true)
            Task { await model.record(event, cardID: placement.card.id, source: .game) }
            if found.count == game.placements.count { finish(game) }
        } else {
            let wrong = selection
            wrongFlash = true
            misses += 1
            Task {
                try? await Task.sleep(for: .milliseconds(350))
                // A new drag may have started meanwhile; only clear the wrong one.
                if selection == wrong { selection = [] }
                wrongFlash = false
            }
        }
    }

    /// Each press shows the next letter of the same word, until it is found.
    private func hint(_ game: WordSearch) {
        hints.reveal(in: game, found: found)
    }

    private func finish(_ game: WordSearch) {
        withAnimation { finished = true }
        model.finishGameRound()
        let clock = model.clock, seconds = seconds, total = game.placements.count, score = total - hints.hintedIDs.count
        Task {
            await model.recordStudy(.wordSearch, accuracy: Double(score) / Double(max(1, total)), roundWords: total)
            await model.write(rebuildQueue: false) { db in
                try GamePool.recordResult(game: .wordSearch, score: score, total: total, seconds: seconds, clock: clock, db: db)
            }
            Analytics.signal("game.wordsearch.finished", ["seconds": "\(seconds)", "hints": "\(total - score)"])
        }
    }

    private func load() async {
        let clock = model.clock
        // 10 × 10 (9 × 9 on small phones): room for long words and letters left over around them.
        let size = UIScreen.main.bounds.width < 380 ? 9 : 10
        let made: (game: WordSearch, memory: [[String]])? = await model.read { db in
            var rng = SystemRandomNumberGenerator()
            return try WordSearchRound.load(db: db, size: size, today: clock.today, using: &rng)
        } ?? nil
        game = made?.game
        failed = made == nil
        // Written as the round opens, so one left half-way still counts as played.
        if let memory = made?.memory {
            await model.write(rebuildQueue: false) { db in try WordSearchRound.remember(memory, in: db) }
        }
        if made != nil { Analytics.send(.gameStarted(.wordsearch)) }
    }

    private func restart() async {
        game = nil
        found = []
        hints = WordSearchHints()
        seconds = 0
        finished = false
        await load()
    }
}

// MARK: - Eşleştir

/// Eşleştir: match English words to their Turkish meanings for a minute.
struct MatchView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var game: MatchGame?
    @State private var roundLanguage = Language.english.name
    @State private var remaining = Int(MatchGame.duration)
    @State private var started = false
    @State private var finished = false
    @State private var paywall: AppRouter.PaywallRequest?
    /// Tiles showing a result right now: green for a match (before they fade), amber for a miss.
    @State private var right: Set<String> = []
    @State private var wrong: Set<String> = []
    @State private var shakes = 0
    /// The board after a match, applied once the green flash has shown.
    @State private var pending: MatchGame?
    /// Which match `pending` belongs to, so an older timer doesn't apply a newer match early.
    @State private var pendingID = 0
    @State private var best = 0
    @State private var failed = false

    var body: some View {
        VStack(spacing: 0) {
            header
            if let game {
                if finished {
                    result(game)
                } else if !started {
                    intro
                } else {
                    board(game)
                }
            } else if failed {
                ContentUnavailableView("Yeterli kelime yok", systemImage: "rectangle.grid.2x2", description: Text("Widget'ında açık bir liste ya da kurs olmalı."))
            } else {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .readableWidth(700)
        .screenBackground()
        .reminderAskSheet()
        .gamesPaywall($paywall, model: model)
        .task { await load() }
        .task(id: started) {
            guard started else { return }
            while remaining > 0 && !finished && !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                if !Task.isCancelled { remaining -= 1 }
            }
            // Closing the page cancels this task; only a clock that really ran out ends the round.
            if !finished && !Task.isCancelled && remaining <= 0 { finish() }
        }
        .haptic(.success, trigger: game?.score ?? 0, when: { $1 > $0 })
        .haptic(.error, trigger: shakes)
        .onChange(of: boardIDs) { _, ids in
            guard started, !ids.isEmpty else { return }
            Task { await model.rememberGame(.match, shown: ids) }
        }
    }

    /// Cards on the board now; every new one is written to the no-repeat memory as it appears.
    private var boardIDs: [String] {
        guard let game else { return [] }
        return (game.english + game.turkish).compactMap { $0?.card.id }
    }

    private var header: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundStyle(Palette.ink2).frame(width: 44, height: 44)
            }
            .accessibilityLabel("Kapat")
            Spacer()
            Text("Eşleştir").font(KelimeFont.ui(15, weight: .semibold, relativeTo: .headline))
            Spacer()
            Text("\(remaining)")
                .font(KelimeFont.ui(15, weight: .bold, relativeTo: .headline))
                .foregroundStyle(remaining <= 10 && started ? Palette.amberInk : Palette.ink2)
                .monospacedDigit()
                .frame(width: 44)
                .accessibilityLabel("\(remaining) saniye")
        }
        .padding(.horizontal, 8)
    }

    private var intro: some View {
        VStack(spacing: 16) {
            Color.clear.frame(height: 0).task {
                roundLanguage = await model.read { db in try LanguagePuzzle.playing(db: db)?.name ?? Language.english.name } ?? Language.english.name
            }
            Spacer()
            Text("60 saniye").font(KelimeFont.english(48, relativeTo: .largeTitle))
            Text("\(roundLanguage) kelimeyi Türkçe anlamıyla eşleştir. Doğru çift gider; üç çift gidince yenileri gelir.")
                .font(KelimeFont.ui(15, relativeTo: .subheadline))
                .foregroundStyle(Palette.ink2)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            if best > 0 {
                Text("En iyi skorun: \(best)").font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline)).foregroundStyle(Palette.greenInk)
            }
            Spacer()
            Button("Başla") { started = true }
                .buttonStyle(PrimaryButtonStyle(height: 52))
                .padding(.horizontal, 20)
                .padding(.bottom, 16)
        }
    }

    private func board(_ game: MatchGame) -> some View {
        VStack(spacing: 14) {
            Text("\(game.score) eşleşme")
                .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                .foregroundStyle(Palette.ink2)
            HStack(alignment: .top, spacing: 12) {
                column(game.english, game: game)
                column(game.turkish, game: game)
            }
            .padding(.horizontal, 16)
            Spacer(minLength: 0)
        }
        .padding(.top, 8)
    }

    private func column(_ tiles: [MatchGame.Tile?], game: MatchGame) -> some View {
        VStack(spacing: 10) {
            ForEach(Array(tiles.enumerated()), id: \.offset) { _, tile in
                ZStack {
                    // The slot keeps its height while a matched card fades out and the next fades in.
                    Color.clear
                    if let tile {
                        tileButton(tile, selected: game.selected?.id == tile.id)
                            .id(tile.id)
                            .transition(.asymmetric(
                                insertion: .opacity.animation(.easeIn(duration: 0.45).delay(0.25)),
                                removal: .opacity.animation(.easeOut(duration: 0.3))
                            ))
                    }
                }
                .frame(height: 68)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func tileButton(_ tile: MatchGame.Tile, selected: Bool) -> some View {
        let isRight = right.contains(tile.id), isWrong = wrong.contains(tile.id)
        let fill = isRight ? Palette.greenBackground : isWrong ? Palette.amberBackground : selected ? Palette.accentSoft : Palette.surface
        let border = isRight ? Palette.green : isWrong ? Palette.amber : selected ? Palette.accent : Palette.line
        return Button { tap(tile) } label: {
            HStack(spacing: 6) {
                if isRight || isWrong {
                    Image(systemName: isRight ? "checkmark" : "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(isRight ? Palette.greenInk : Palette.amberInk)
                        .transition(.scale.combined(with: .opacity))
                }
                Text(tile.text)
                    .font(tile.side == .english ? KelimeFont.english(19, relativeTo: .body) : KelimeFont.ui(15, relativeTo: .subheadline))
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.75)
                    .foregroundStyle(isRight ? Palette.greenInk : isWrong ? Palette.amberInk : Palette.ink)
            }
            .padding(.horizontal, 8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(fill, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(border, lineWidth: selected || isRight || isWrong ? 2 : 1))
            .scaleEffect(isRight ? 1.05 : 1)
            .modifier(Shake(amount: isWrong ? 7 : 0, shakes: CGFloat(shakes)))
        }
        .buttonStyle(.plain)
    }

    private func result(_ game: MatchGame) -> some View {
        GameResultView(
            title: game.score > best ? "Yeni rekor!" : "Süre doldu",
            headline: "\(game.score) eşleşme",
            stats: [("en iyi", "\(max(best, game.score))"), ("zorlandığın", "\(game.missed.count)")],
            words: game.missed,
            wordsTitle: "Widget'ında daha sık görünecek",
            onAgain: {
                if model.gamesLocked { paywall = model.router.paywallRequest(.games) } else { Task { await restart() } }
            },
            onClose: { dismiss() },
            share: { style in
                GameShareCard(title: "EŞLEŞTİR", headline: "\(game.score) eşleşme", detail: "60 saniyede",
                              words: game.firstTry, style: style)
            }
        )
    }

    // MARK: Actions

    private func tap(_ tile: MatchGame.Tile) {
        guard !right.contains(tile.id) else { return }
        commitPending()
        guard var current = game else { return }
        let missedBefore = current.missed.count
        let first = current.selected
        let outcome = current.tap(tile)
        switch outcome {
        case .match(let card):
            // Show the pair green for a moment, then let it fade and the board move on.
            let ids: Set<String> = [first?.id, tile.id].compactMap { $0 }.reduce(into: []) { $0.insert($1) }
            withAnimation(.spring(response: 0.25, dampingFraction: 0.6)) { right = ids }
            game?.clearSelection()
            pending = current
            pendingID += 1
            let id = pendingID
            if !current.missed.contains(where: { $0.id == card.id }) {
                Task { await model.record(.answered(correct: true), cardID: card.id, source: .game) }
            }
            Task {
                try? await Task.sleep(for: .milliseconds(420))
                if pendingID == id { commitPending() }
            }
        case .miss(let english, _):
            withAnimation(.easeInOut(duration: 0.2)) { game = current }
            // A word counts as missed once per round.
            if current.missed.count > missedBefore {
                Task { await model.record(.answered(correct: false), cardID: english.id, source: .game) }
            }
            let ids: Set<String> = [first?.id, tile.id].compactMap { $0 }.reduce(into: []) { $0.insert($1) }
            wrong = ids
            withAnimation(.linear(duration: 0.4)) { shakes += 1 }
            Task {
                try? await Task.sleep(for: .milliseconds(650))
                if wrong == ids { withAnimation(.easeOut(duration: 0.2)) { wrong = [] } }
            }
        case nil:
            Haptics.selection()
            withAnimation(.easeInOut(duration: 0.2)) { game = current }
        }
    }

    /// Applies a match's board once its green flash is done (or at once when the next tap comes).
    private func commitPending() {
        guard let next = pending else { return }
        pending = nil
        withAnimation(.easeInOut(duration: 0.3)) {
            game = next
            right = []
        }
        if next.isOutOfCards { finish() }
    }

    private func finish() {
        commitPending()
        guard let game, !finished else { return }
        withAnimation { finished = true }
        let clock = model.clock, score = game.score
        // Nothing matched or missed: not a played round, so no study day and no result.
        guard score + game.missed.count > 0 else { return }
        model.finishGameRound()
        Task {
            await model.recordStudy(.match, accuracy: Double(score) / Double(score + game.missed.count), roundWords: score + game.missed.count)
            await model.write(rebuildQueue: false) { db in
                try GamePool.recordResult(game: .match, score: score, total: score + game.missed.count, seconds: Int(MatchGame.duration), clock: clock, db: db)
            }
            Analytics.signal("game.match.finished", ["score": "\(score)"])
        }
    }

    private func load() async {
        let clock = model.clock
        let loaded: (MatchGame, Int)? = await model.read { db in
            var rng = SystemRandomNumberGenerator()
            // The last three rounds' cards stay out while enough others are left.
            let cards = try GameRecent.cards(for: .match, count: 40, needed: GameRecent.needed(.match), db: db, today: clock.today, using: &rng)
            guard cards.count >= MatchGame.boardSize else { return nil }
            return (MatchGame(cards: cards), try Settings.int(.matchBest, in: db) ?? 0)
        } ?? nil
        game = loaded?.0
        best = loaded?.1 ?? 0
        failed = loaded == nil
        if loaded != nil {
            Analytics.send(.gameStarted(.match))
            await model.rememberGame(.match, begin: true, shown: boardIDs)
        }
    }

    private func restart() async {
        if let game { best = max(best, game.score) }
        game = nil
        remaining = Int(MatchGame.duration)
        finished = false
        started = false
        await load()
        started = true
    }
}

// MARK: - Shared result screen and share card

struct GameResultView<ShareCard: View>: View {
    let title: String
    let headline: String
    let stats: [(String, String)]
    let words: [Card]
    var wordsTitle = "Bu turun kelimeleri"
    /// English sentence and its Turkish meaning, for Cümle Kur.
    var sentences: [(id: String, en: String, tr: String)] = []
    let onAgain: () -> Void
    let onClose: () -> Void
    @ViewBuilder let share: (ShareCardStyle) -> ShareCard
    @State private var sharing = false

    var body: some View {
        VStack(alignment: .leading, spacing: 22) {
            Text(title.uppercased(with: Locale(identifier: "tr_TR")))
                .font(KelimeFont.ui(13, weight: .semibold, relativeTo: .footnote))
                .tracking(1)
                .foregroundStyle(Palette.ink2)
            Text(headline).font(KelimeFont.english(52, relativeTo: .largeTitle)).tracking(-1)
            HStack(spacing: 24) {
                ForEach(stats, id: \.0) { stat in
                    VStack(alignment: .leading, spacing: 0) {
                        Text(stat.1).font(KelimeFont.ui(20, weight: .bold, relativeTo: .title3))
                        Text(stat.0).font(KelimeFont.ui(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink2)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            if !words.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    Text(wordsTitle).font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
                    FlowLayout(spacing: 6) {
                        ForEach(words, id: \.id) { card in
                            card.wordText(article: Palette.accent)
                                .font(KelimeFont.english(18, relativeTo: .body))
                                .padding(.vertical, 6)
                                .padding(.horizontal, 12)
                                .background(Palette.surface2, in: Capsule())
                        }
                    }
                }
            }
            if !sentences.isEmpty {
                ScrollView {
                  VStack(alignment: .leading, spacing: 10) {
                    Text("Cümleler").font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline))
                    ForEach(sentences, id: \.id) { sentence in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(sentence.en).font(KelimeFont.english(17, relativeTo: .body))
                            Text(sentence.tr).font(KelimeFont.ui(13, relativeTo: .footnote)).foregroundStyle(Palette.ink2)
                        }
                        .accessibilityElement(children: .combine)
                    }
                  }
                  .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollBounceBehavior(.basedOnSize)
            }
            ShareMomentCard { style in AnyView(share(style)) }
            Spacer(minLength: 0)
            Button("Sonucu paylaş") { sharing = true }
                .buttonStyle(PrimaryButtonStyle(height: 52))
            HStack {
                Button("Bir tur daha", action: onAgain)
                Spacer()
                Button("Kapat", action: onClose).fontWeight(.semibold)
            }
            .font(KelimeFont.ui(15, relativeTo: .subheadline))
            .foregroundStyle(Palette.ink2)
            .frame(minHeight: 44)
        }
        .padding(.horizontal, 20)
        .padding(.top, 24)
        .padding(.bottom, 24)
        .sheet(isPresented: $sharing) {
            ShareImageSheet(title: "Sonuç", name: headline, summary: "\(title): \(headline)", source: "round", card: share)
        }
    }
}

/// A game result as a 9:16 share image.
struct GameShareCard: View {
    let title: String
    let headline: String
    let detail: String
    let words: [Card]
    let style: ShareCardStyle

    var body: some View {
        ShareFrame(style: style) {
            Spacer().frame(height: 30)
            Text(title).font(KelimeFont.ui(14, weight: .bold)).tracking(1.4).foregroundStyle(Palette.ink2)
            Text(TurkishDate.header(.now)).font(KelimeFont.ui(15)).foregroundStyle(Palette.ink2).padding(.top, 2)
            Text(headline).font(KelimeFont.english(68)).tracking(-1.5).padding(.top, 20)
            Text(detail).font(KelimeFont.ui(20, weight: .semibold))
            if !words.isEmpty {
                Rectangle().fill(Palette.line).frame(height: 1).padding(.vertical, 26)
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(words.prefix(6), id: \.id) { card in
                        HStack(alignment: .firstTextBaseline) {
                            card.wordText(article: Palette.accent).font(KelimeFont.english(24))
                            Spacer()
                            Text(card.primaryMeaning).font(KelimeFont.ui(16)).foregroundStyle(Palette.ink2)
                        }
                        .lineLimit(1)
                    }
                }
            }
        }
    }
}

/// A side-to-side shake; `shakes` counts up once per wrong pair.
private struct Shake: GeometryEffect {
    var amount: CGFloat
    var shakes: CGFloat
    var animatableData: CGFloat {
        get { shakes }
        set { shakes = newValue }
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: amount * sin(shakes * .pi * 4), y: 0))
    }
}
