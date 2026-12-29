import AVFoundation
import KelimeCore

/// Offline pronunciation (in the language of the word) with `AVSpeechSynthesizer`. No network, no audio files.
@MainActor
final class Speaker: NSObject, AVSpeechSynthesizerDelegate {
    static let shared = Speaker()

    private let synthesizer = AVSpeechSynthesizer()
    private var prepared = false

    override private init() {
        super.init()
        synthesizer.delegate = self
    }

    /// The best installed en-US voice (enhanced or premium when the user has one).
    private lazy var voice: AVSpeechSynthesisVoice? = AVSpeechSynthesisVoice.speechVoices()
        .filter { $0.language == "en-US" }
        .max { $0.quality.rawValue < $1.quality.rawValue }
        ?? AVSpeechSynthesisVoice(language: "en-US")

    /// Words of another language are only ever read by its voice; without one there is no button.
    private var voices: [String: AVSpeechSynthesisVoice?] = [:]

    private func voice(for card: Card) -> AVSpeechSynthesisVoice? {
        guard let language = card.language else { return voice }
        if let known = voices[language.code] { return known }
        let installed = AVSpeechSynthesisVoice.speechVoices()
        func best(_ matching: (String) -> Bool) -> AVSpeechSynthesisVoice? {
            installed.filter { matching($0.language) }.max { $0.quality.rawValue < $1.quality.rawValue }
        }
        // The asked voice, else another of the same language (es-ES → es-MX); else no "Dinle".
        let base = language.speech.prefix { $0 != "-" }
        let found = best { $0 == language.speech }
            ?? AVSpeechSynthesisVoice(language: language.speech)
            ?? best { $0.prefix { $0 != "-" } == base }
        voices[language.code] = .some(found)
        return found
    }

    func canSpeak(_ card: Card) -> Bool {
        #if DEBUG
        // `-devNoGermanVoice 1`: the screens of a device without the voice of another language.
        if !card.isEnglish && UserDefaults.standard.bool(forKey: "devNoGermanVoice") { return false }
        #endif
        return card.isEnglish || voice(for: card) != nil
    }

    /// The card's word, a noun with its article.
    func speak(_ card: Card) {
        guard canSpeak(card) else { return }
        speak(card.displayWord, voice: voice(for: card))
    }

    /// Speech rate multiplier (Ayarlar › Ses ve hız); 1 is the system default.
    var rateMultiplier: Float = 0.9

    /// Sets the audio session up and loads the voice ahead of the first word, so the first
    /// tap neither clicks nor waits. Rendering to a buffer warms the engine without sound.
    func prepare() {
        guard !prepared else { return }
        prepared = true
        try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        let warmUp = AVSpeechUtterance(string: "a")
        warmUp.voice = voice
        warmUp.volume = 0
        synthesizer.write(warmUp) { _ in }
    }

    func speak(_ text: String) { speak(text, voice: voice) }

    private func speak(_ text: String, voice: AVSpeechSynthesisVoice?) {
        prepare()
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        // Activating the session before speaking, not inside the synthesizer, avoids the pop
        // at the start of the first word.
        try? AVAudioSession.sharedInstance().setActive(true)
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * rateMultiplier
        utterance.preUtteranceDelay = 0.05
        synthesizer.speak(utterance)
    }

    /// Gives other audio its volume back once a word is spoken.
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            guard !self.synthesizer.isSpeaking else { return }
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
}
