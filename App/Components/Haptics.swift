import SwiftUI
import UIKit

/// Haptics through UIKit's feedback generators: they follow the system's own "System Haptics"
/// setting, so the app has none of its own (docs/V1_4_PLAN.md §9.5). A prepared generator answers
/// at once, which a finger dragging across letters needs.
@MainActor
enum Haptics {
    private static let selectionGenerator = UISelectionFeedbackGenerator()
    private static let lightGenerator = UIImpactFeedbackGenerator(style: .light)
    private static let notificationGenerator = UINotificationFeedbackGenerator()

    /// Ready the engine ahead of a burst (a drag starting, a screen opening).
    static func prepare() {
        selectionGenerator.prepare()
        lightGenerator.prepare()
        notificationGenerator.prepare()
    }

    /// Light tick: the finger moved to a new letter, a card or a word was picked.
    static func selection() {
        selectionGenerator.selectionChanged()
        selectionGenerator.prepare()
    }

    /// A light tap: a key pressed.
    static func light() {
        lightGenerator.impactOccurred()
        lightGenerator.prepare()
    }

    static func success() {
        notificationGenerator.notificationOccurred(.success)
        notificationGenerator.prepare()
    }

    static func error() {
        notificationGenerator.notificationOccurred(.error)
        notificationGenerator.prepare()
    }

    enum Kind { case selection, light, success, error }

    static func play(_ kind: Kind) {
        switch kind {
        case .selection: selection()
        case .light: light()
        case .success: success()
        case .error: error()
        }
    }
}

extension View {
    /// Plays `kind` whenever `trigger` changes and `when(old, new)` holds.
    func haptic<T: Equatable>(_ kind: Haptics.Kind, trigger: T, when condition: @escaping (T, T) -> Bool = { _, _ in true }) -> some View {
        onChange(of: trigger) { old, new in
            if condition(old, new) { Haptics.play(kind) }
        }
    }
}
