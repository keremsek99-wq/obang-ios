import AVFoundation
import SwiftUI

/// Says Korean aloud with the phone's own Korean voice. The voice is synthesized, not recorded;
/// the store text and Settings say so. Where the phone has no Korean voice the play buttons are hidden.
@MainActor
final class Speaker: ObservableObject {
    private let synthesizer = AVSpeechSynthesizer()
    private let voice = AVSpeechSynthesisVoice(language: "ko-KR")

    var available: Bool { voice != nil }

    func say(_ text: String) {
        guard let voice else { return }
        if synthesizer.isSpeaking { synthesizer.stopSpeaking(at: .immediate) }
        try? AVAudioSession.sharedInstance().setCategory(.playback, options: [.mixWithOthers])
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = voice
        utterance.rate = 0.4
        synthesizer.speak(utterance)
    }
}
