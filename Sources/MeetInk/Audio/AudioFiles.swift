import AVFoundation

/// Every track is stored as 16 kHz mono 16-bit CAF: the recognizer's rate, and readable even after a crash.
enum AudioFiles {
    static let microphone = "microphone.caf"
    static let system = "system.caf"
    static let imported = "audio.caf"
    static let sampleRate = 16_000.0

    static func makeWriter(at url: URL) throws -> AVAudioFile {
        try AVAudioFile(
            forWriting: url,
            settings: [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: sampleRate,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 16,
                AVLinearPCMIsFloatKey: false
            ],
            commonFormat: .pcmFormatFloat32,
            interleaved: false)
    }

    static func duration(of url: URL) -> Double {
        guard let file = try? AVAudioFile(forReading: url) else { return 0 }
        return Double(file.length) / file.fileFormat.sampleRate
    }
}
