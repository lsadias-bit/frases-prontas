import Foundation
import AVFoundation

/// Serviço de síntese de voz (en-US) compartilhado entre o app principal e a extensão de teclado.
/// Não usa APIs proibidas em extensões (`UIApplication.shared` etc.).
public final class SpeechService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    public static let shared = SpeechService()

    @Published public private(set) var isSpeaking: Bool = false

    private let synthesizer = AVSpeechSynthesizer()
    private let voice = AVSpeechSynthesisVoice(language: "en-US")

    public override init() {
        super.init()
        synthesizer.delegate = self
    }

    /// Fala uma frase em inglês americano.
    /// - Parameters:
    ///   - text: Frase em inglês.
    ///   - slow: Se `true`, usa velocidade reduzida para treino auditivo.
    ///   - customRate: Velocidade customizada opcional.
    public func speak(_ text: String, slow: Bool = false, customRate: Float? = nil) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        stop()
        configureAudioSessionIfPossible()

        let settings = SharedStore.shared.settings
        let baseRate = customRate ?? (slow ? settings.slowSpeechRate : settings.speechRate)
        let clampedRate = min(max(baseRate, AVSpeechUtteranceMinimumSpeechRate), AVSpeechUtteranceMaximumSpeechRate)

        let utterance = AVSpeechUtterance(string: trimmed)
        utterance.voice = voice ?? AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = clampedRate
        utterance.pitchMultiplier = 1.0
        utterance.preUtteranceDelay = 0.02

        DispatchQueue.main.async {
            self.isSpeaking = true
        }
        synthesizer.speak(utterance)
    }

    public func stop() {
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        DispatchQueue.main.async {
            self.isSpeaking = false
        }
    }

    private func configureAudioSessionIfPossible() {
        // `.playback` + `.duckOthers` permite ouvir mesmo com o iPhone no silencioso,
        // mas na extensão de teclado pode falhar dependendo das restrições do app host.
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers, .interruptSpokenAudioAndMixWithOthers])
            try session.setActive(true, options: [])
        } catch {
            // Silencioso de propósito: o synthesizer tenta falar mesmo se setCategory falhar.
        }
    }

    // MARK: - AVSpeechSynthesizerDelegate

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
        }
    }

    public func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        DispatchQueue.main.async {
            self.isSpeaking = false
        }
    }
}
