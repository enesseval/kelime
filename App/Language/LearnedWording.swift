import KelimeCore

/// The learned language for texts built outside a view (share texts and cards): "İngilizce"
/// reads as the learned language while English is off. `AppModel` keeps it current.
enum LearnedWording {
    // Written on the main actor only; a stale read just shows the other wording once.
    nonisolated(unsafe) static var learning: LearningLanguage = .en
    static func apply(_ text: String) -> String { learning.wording(text) }
}
