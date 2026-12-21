import KelimeCore
import KelimeUI
import SwiftUI

/// The weekly mini exam of the YDS plan (docs/V1_4_3_PLAN.md §8.4): 20 questions from the exam
/// list, an English word and four Turkish meanings, no timer, no share card.
struct ExamQuizView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var questions: [ExamQuizQuestion] = []
    @State private var loaded = false
    @State private var index = 0
    @State private var picked: Int?
    @State private var correct = 0
    @State private var wrong: [ExamQuizQuestion] = []
    @State private var previous: Int?
    @State private var saved = false

    private var finished: Bool { loaded && index >= questions.count }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark").font(.system(size: 17, weight: .semibold)).foregroundStyle(Palette.ink2).frame(width: 44, height: 44)
                }
                .accessibilityLabel("Kapat")
                Spacer()
                if loaded, !finished, !questions.isEmpty {
                    Text("\(index + 1) / \(questions.count)").font(KelimeFont.ui(14, weight: .semibold, relativeTo: .subheadline)).foregroundStyle(Palette.ink2)
                }
                Spacer()
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.horizontal, 8)
            if !loaded {
                ProgressView().frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if questions.isEmpty {
                ContentUnavailableView("Yeterli kelime yok", systemImage: "list.bullet.clipboard")
            } else if finished {
                result
            } else {
                question(questions[index])
            }
        }
        .readableWidth(640)
        .screenBackground()
        .task { await load() }
    }

    private func question(_ q: ExamQuizQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("BU KELİMENİN TÜRKÇESİ").font(KelimeFont.ui(12, weight: .semibold, relativeTo: .caption)).tracking(0.7).foregroundStyle(Palette.ink2)
            Text(q.card.word).font(KelimeFont.english(38, relativeTo: .largeTitle)).foregroundStyle(Palette.ink)
            VStack(spacing: 10) {
                ForEach(Array(q.options.enumerated()), id: \.offset) { i, option in
                    Button { choose(i, in: q) } label: {
                        Text(option)
                            .font(KelimeFont.ui(17, weight: .semibold, relativeTo: .body))
                            .foregroundStyle(color(i, q))
                            .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                            .padding(.horizontal, 16)
                            .background(Palette.surface, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).strokeBorder(border(i, q), lineWidth: picked == nil ? 1 : 2))
                    }
                    .buttonStyle(.plain)
                    .disabled(picked != nil)
                }
            }
            Spacer(minLength: 0)
            if picked != nil {
                Button(index + 1 >= questions.count ? "Sonucu gör" : "Devam") { next() }
                    .buttonStyle(PrimaryButtonStyle(height: 54))
            }
        }
        .padding(20)
    }

    private func color(_ i: Int, _ q: ExamQuizQuestion) -> Color {
        guard let picked else { return Palette.ink }
        if i == q.correctIndex { return Palette.greenInk }
        return i == picked ? Palette.amberInk : Palette.ink
    }

    private func border(_ i: Int, _ q: ExamQuizQuestion) -> Color {
        guard let picked else { return Palette.line }
        if i == q.correctIndex { return Palette.green }
        return i == picked ? Palette.amberInk : Palette.line
    }

    private var rate: Int { questions.isEmpty ? 0 : correct * 100 / questions.count }

    private var result: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(ExamQuiz.resultTitle(rate: rate)).font(KelimeFont.english(40, relativeTo: .largeTitle))
                Text(ExamQuiz.resultDelta(rate: rate, previous: previous))
                    .font(KelimeFont.ui(16, weight: .semibold, relativeTo: .body))
                    .foregroundStyle(Palette.ink2)
                if !wrong.isEmpty {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(wrong) { q in
                            HStack {
                                Text(q.card.word).font(KelimeFont.english(20, relativeTo: .title3))
                                Spacer()
                                Text(q.card.meaning).font(KelimeFont.ui(14, relativeTo: .subheadline)).foregroundStyle(Palette.ink2).lineLimit(1)
                            }
                            .frame(minHeight: 50)
                            Divider().overlay(Palette.line)
                        }
                    }
                }
                Button("Bitti") { dismiss() }.buttonStyle(PrimaryButtonStyle(height: 54))
            }
            .foregroundStyle(Palette.ink)
            .padding(20)
        }
    }

    private func load() async {
        var goal = model.goalExam
        if goal == nil { goal = (await model.read { db in try ExamGoal.current(db: db, clock: .system)?.exam }) ?? nil }
        guard let deck = goal else {
            loaded = true
            return
        }
        let made = await model.read { db -> [ExamQuizQuestion] in
            var rng = SystemRandomNumberGenerator()
            return try ExamQuiz.makeQuestions(deck: deck, db: db, using: &rng)
        } ?? []
        let today = model.clock.today
        previous = await model.read { db in try ExamQuiz.lastWeek(today: today, db: db) } ?? nil
        questions = made
        // `-devquizindex N` (DevTools only): opens mid-round for screenshots.
        if DevTools.isAvailable, UserDefaults.standard.object(forKey: "devquizindex") != nil {
            index = min(max(UserDefaults.standard.integer(forKey: "devquizindex"), 0), max(made.count - 1, 0))
        }
        // `-devquizpick 1` (DevTools only): the question is already answered (the right one), for screenshots.
        if DevTools.isAvailable, UserDefaults.standard.bool(forKey: "devquizpick"), questions.indices.contains(index) {
            picked = questions[index].correctIndex
            correct = index
        }
        loaded = true
    }

    private func choose(_ i: Int, in q: ExamQuizQuestion) {
        picked = i
        let ok = i == q.correctIndex
        if ok { correct += 1 } else { wrong.append(q) }
        Task { await model.record(.answered(correct: ok), cardID: q.card.id, source: .examQuiz) }
    }

    private func next() {
        picked = nil
        index += 1
        if finished { Task { await save() } }
    }

    private func save() async {
        guard !saved else { return }
        saved = true
        let clock = model.clock, score = correct, total = questions.count
        // The delta compares with the earlier week, and this week's first result is the one kept.
        await model.recordStudy(.examQuiz, accuracy: Double(score) / Double(max(1, total)), atResult: false, roundWords: total)
        await model.write(rebuildQueue: false) { db in try ExamQuiz.record(score: score, total: total, clock: clock, db: db) }
        let week = ExamQuiz.weekStart(of: clock.today).string
        Analytics.signal("examquiz.finished", ["score": "\(rate)", "week": week])
    }
}
