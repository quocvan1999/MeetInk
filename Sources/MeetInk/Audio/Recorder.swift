import AVFoundation
import CoreAudio

/// Records the microphone and the system audio into two separate tracks.
@MainActor
final class Recorder {
    enum Failure: LocalizedError {
        case microphoneDenied, noMicrophone

        var errorDescription: String? {
            switch self {
            case .microphoneDenied:
                "MeetInk chưa được dùng micro. Mở System Settings > Privacy & Security > Microphone."
            case .noMicrophone:
                "Không tìm thấy micro."
            }
        }
    }

    private var engine: AVAudioEngine?
    private var tap: SystemAudioTap?
    private var writers: [TrackWriter] = []
    private var observer: NSObjectProtocol?
    private var outputListener: AudioObjectPropertyListenerBlock?
    private var restartFailure: Error?
    private var outputAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDefaultOutputDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain)

    /// Called when a track stops working in the middle of a recording.
    var onFailure: ((Error) -> Void)?

    func start(
        in directory: URL, onSamples: @escaping @Sendable (Segment.Speaker, [Float]) -> Void
    ) async throws {
        guard await AVCaptureDevice.requestAccess(for: .audio) else { throw Failure.microphoneDenied }
        do {
            let origin = AVAudioTime.seconds(forHostTime: mach_absolute_time())
            let microphone = try TrackWriter(
                url: directory.appending(path: AudioFiles.microphone), origin: origin) { onSamples(.me, $0) }
            let system = try TrackWriter(
                url: directory.appending(path: AudioFiles.system), origin: origin) { onSamples(.others, $0) }
            writers = [microphone, system]

            let engine = AVAudioEngine()
            self.engine = engine
            try startMicrophone(engine, writer: microphone)
            // Plugging in or removing a headset stops the engine: start it again on the new device.
            observer = NotificationCenter.default.addObserver(
                forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, let engine = self.engine else { return }
                    engine.inputNode.removeTap(onBus: 0)
                    self.restart { try self.startMicrophone(engine, writer: microphone) }
                }
            }

            let tap = SystemAudioTap()
            self.tap = tap
            try tap.start(writingTo: system)

            // The tap is tied to the output device it started on.
            let listener: AudioObjectPropertyListenerBlock = { [weak self] _, _ in
                MainActor.assumeIsolated {
                    guard let self, let tap = self.tap else { return }
                    tap.stop()
                    self.restart { try tap.start(writingTo: system) }
                }
            }
            outputListener = listener
            let status = AudioObjectAddPropertyListenerBlock(
                AudioObjectID(kAudioObjectSystemObject), &outputAddress, .main, listener)
            if status != noErr { throw SystemAudioTap.Failure(step: "theo dõi thiết bị ra", status: status) }
        } catch {
            _ = stop()
            throw error
        }
    }

    /// Returns the first problem that cut a track short, if any.
    func stop() -> Error? {
        if let outputListener {
            AudioObjectRemovePropertyListenerBlock(
                AudioObjectID(kAudioObjectSystemObject), &outputAddress, .main, outputListener)
        }
        outputListener = nil
        if let observer { NotificationCenter.default.removeObserver(observer) }
        observer = nil
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        tap?.stop()
        tap = nil
        let errors = writers.compactMap { $0.close() }
        writers = []
        defer { restartFailure = nil }
        return errors.first ?? restartFailure
    }

    private func restart(_ work: () throws -> Void) {
        do {
            try work()
        } catch {
            restartFailure = error
            onFailure?(error)
        }
    }

    private func startMicrophone(_ engine: AVAudioEngine, writer: TrackWriter) throws {
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.channelCount > 0, format.sampleRate > 0 else { throw Failure.noMicrophone }
        // The closure must stay non-isolated: it runs on the audio thread.
        let block: @Sendable (AVAudioPCMBuffer, AVAudioTime) -> Void = { buffer, time in writer.write(buffer, hostTime: time.hostTime) }
        input.installTap(onBus: 0, bufferSize: 4096, format: format, block: block)
        engine.prepare()
        try engine.start()
    }
}
