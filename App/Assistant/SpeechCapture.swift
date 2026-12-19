import AVFoundation
import Speech

/// Capture micro + reconnaissance vocale (framework Speech d'Apple).
/// Classe non isolée : ses rappels arrivent sur des threads audio / système,
/// l'assistant les renvoie lui-même sur le thread principal.
final class SpeechCapture {
    enum CaptureError: Error {
        case unavailable
        case noInput
    }

    var onLevel: (@Sendable (Double) -> Void)?
    var onText: (@Sendable (String, Bool) -> Void)?
    var onError: (@Sendable () -> Void)?

    private let recognizer: SFSpeechRecognizer?
    private let engine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var tapInstalled = false

    init(locale: Locale) {
        recognizer = SFSpeechRecognizer(locale: locale)
    }

    var isAvailable: Bool {
        recognizer?.isAvailable ?? false
    }

    func start() throws {
        cancel()
        guard let recognizer else { throw CaptureError.unavailable }

        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        self.request = request

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw CaptureError.noInput }

        let levelHandler = onLevel
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
            levelHandler?(gxAudioLevel(buffer))
        }
        tapInstalled = true

        engine.prepare()
        try engine.start()

        let textHandler = onText
        let errorHandler = onError
        task = recognizer.recognitionTask(with: request) { result, error in
            if let result {
                textHandler?(result.bestTranscription.formattedString, result.isFinal)
            }
            if error != nil {
                errorHandler?()
            }
        }
    }

    func cancel() {
        if engine.isRunning {
            engine.stop()
        }
        if tapInstalled {
            engine.inputNode.removeTap(onBus: 0)
            tapInstalled = false
        }
        request?.endAudio()
        request = nil
        task?.cancel()
        task = nil
    }
}

/// Niveau sonore normalisé 0…1 à partir d'un tampon audio.
private func gxAudioLevel(_ buffer: AVAudioPCMBuffer) -> Double {
    guard let samples = buffer.floatChannelData?[0] else { return 0 }
    let count = Int(buffer.frameLength)
    guard count > 0 else { return 0 }
    var sum: Float = 0
    for i in 0..<count {
        sum += samples[i] * samples[i]
    }
    let rms = sqrt(sum / Float(count))
    let decibels = 20 * log10(max(rms, 0.000_01))
    return Double(min(1, max(0, (decibels + 50) / 45)))
}
