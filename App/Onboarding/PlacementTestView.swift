import KelimeCore
import KelimeUI
import SwiftUI

/// The optional placement test from onboarding's level step: about two minutes, two words per
/// level, and a suggested level at the end.
struct PlacementTestView: View {
    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    let available: [CEFRLevel]
    let onResult: (CEFRLevel) -> Void

    @State private var questions: [CEFRLevel: [PlacementQuestion]] = [:]
    @State private var level: CEFRLevel?
    @State private var index = 0
    @State private var correctInLevel = 0
    @State private var scores: [(CEFRLevel, Int)] = []
    @State private var picked: String?
    @State private var result: CEFRLevel?

    private var asked: Int { scores.count * PlacementTest.perLevel + index }

    var body: some View {
        ZStack {
            OnboardingSky(hour: 20.5)
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Button("Vazgeç") {
                        // Giving up before the result: skipped at the question on screen (0 = none yet).
                        if result == nil { Analytics.send(.placementSkipped(at: level == nil ? 0 : asked + 1)) }
                        dismiss()
                    }
                        .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                        .foregroundStyle(.white.opacity(0.8))
                        .frame(minHeight: 44)
                    Spacer()
                    if result == nil, level != nil {
                        Text("\(asked + 1). soru").font(KelimeFont.ui(13, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
                    }
                }
                if let result {
                    resultView(result)
                } else if let level, let question = questions[level]?[safe: index] {
                    questionView(question)
                } else {
                    Spacer()
                    ProgressView().tint(.white).frame(maxWidth: .infinity)
                    Spacer()
                }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .preferredColorScheme(.dark)
        .task {
            Analytics.send(.placementStarted)
            questions = await app.read { db in
                var rng = SystemRandomNumberGenerator()
                return try PlacementTest.questions(db: db, using: &rng)
            } ?? [:]
            level = PlacementTest.nextLevel(after: [], available: available.filter { questions[$0] != nil })
        }
    }

    private func questionView(_ question: PlacementQuestion) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Bu kelimenin anlamı ne?")
                .font(KelimeFont.ui(15, relativeTo: .body))
                .foregroundStyle(.white.opacity(0.75))
            Text(question.card.word)
                .font(KelimeFont.english(52, relativeTo: .largeTitle))
                .tracking(-1)
                .foregroundStyle(.white)
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Spacer(minLength: 8)
            ForEach(question.options, id: \.self) { option in
                let state = optionState(option, question: question)
                Button { answer(option, for: question) } label: {
                    HStack(spacing: 10) {
                        Text(option)
                            .font(KelimeFont.ui(17, weight: .medium, relativeTo: .body))
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        switch state {
                        case .correct: Image(systemName: "checkmark.circle.fill").font(.system(size: 22))
                        case .wrong: Image(systemName: "xmark.circle.fill").font(.system(size: 22))
                        default: EmptyView()
                        }
                    }
                    .foregroundStyle(foreground(state))
                    .frame(maxWidth: .infinity, minHeight: 54, alignment: .leading)
                    .padding(.horizontal, 18)
                    .background(background(state), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .opacity(state == .dimmed ? 0.35 : 1)
                    .scaleEffect(picked == option ? 1.03 : 1)
                    .animation(.spring(response: 0.3, dampingFraction: 0.6), value: picked)
                }
                .buttonStyle(.plain)
                .disabled(picked != nil)
                .accessibilityLabel(accessibilityText(option, state: state, question: question))
            }
            Button("Bilmiyorum") { answer("", for: question) }
                .font(KelimeFont.ui(15, weight: .semibold, relativeTo: .body))
                .foregroundStyle(.white.opacity(0.75))
                .frame(maxWidth: .infinity, minHeight: 48)
                .disabled(picked != nil)
        }
        .id(question.id)
        .transition(.opacity)
        .onChange(of: picked) { _, new in
            guard let new else { return }
            if new == question.answer { Haptics.success() } else { Haptics.error() }
        }
    }

    private enum OptionState { case idle, correct, wrong, dimmed }

    /// After an answer the right option is green, a wrong pick is amber and the rest fade. "Bilmiyorum" lights only the right one.
    private func optionState(_ option: String, question: PlacementQuestion) -> OptionState {
        guard let picked else { return .idle }
        if option == question.answer { return .correct }
        if option == picked { return .wrong }
        return .dimmed
    }

    private func background(_ state: OptionState) -> AnyShapeStyle {
        switch state {
        case .correct: AnyShapeStyle(Palette.green)
        case .wrong: AnyShapeStyle(Palette.amber)
        case .idle, .dimmed: AnyShapeStyle(.ultraThinMaterial)
        }
    }

    private func foreground(_ state: OptionState) -> Color {
        switch state {
        case .correct: .white
        case .wrong: .black.opacity(0.85)
        case .idle, .dimmed: .white
        }
    }

    private func accessibilityText(_ option: String, state: OptionState, question: PlacementQuestion) -> String {
        switch state {
        case .correct: "\(option), Doğru"
        case .wrong: "\(option), Yanlış, doğrusu \(question.answer)"
        case .idle, .dimmed: option
        }
    }

    private func resultView(_ result: CEFRLevel) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Spacer()
            Text("Önerilen seviyen")
                .font(KelimeFont.ui(15, relativeTo: .body))
                .foregroundStyle(.white.opacity(0.75))
            Text(result.rawValue)
                .font(KelimeFont.english(96, relativeTo: .largeTitle))
                .foregroundStyle(.white)
            Text(LevelSamples.words(for: result).joined(separator: ", "))
                .font(KelimeFont.english(20, relativeTo: .body, italic: true))
                .foregroundStyle(.white.opacity(0.7))
            Text("Kolay ya da zor gelirse seviyeni istediğin zaman Ayarlar'dan değiştirebilirsin.")
                .font(KelimeFont.ui(15, relativeTo: .body))
                .foregroundStyle(.white.opacity(0.75))
            Spacer()
            HStack(spacing: 12) {
                Button("Kendim seçeyim") { dismiss() }.buttonStyle(GlassButtonStyle())
                Button("\(result.rawValue) ile başla") {
                    onResult(result)
                    dismiss()
                }
                .buttonStyle(PrimaryButtonStyle(height: 54))
            }
        }
    }

    private func answer(_ option: String, for question: PlacementQuestion) {
        picked = option.isEmpty ? "—" : option
        let correct = option == question.answer
        Task {
            try? await Task.sleep(for: .milliseconds(1100))
            if correct { correctInLevel += 1 }
            picked = nil
            guard let current = level else { return }
            if index + 1 < PlacementTest.perLevel {
                withAnimation { index += 1 }
                return
            }
            scores.append((current, correctInLevel))
            correctInLevel = 0
            index = 0
            let levels = available.filter { questions[$0] != nil }
            if let next = PlacementTest.nextLevel(after: scores, available: levels) {
                withAnimation { level = next }
            } else {
                withAnimation { result = PlacementTest.result(scores, available: levels) }
                UsageCounter.count(.placementTest)
            }
        }
    }
}

extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
