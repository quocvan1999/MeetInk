import AVFoundation

/// Resamples the buffers of one capture source and appends them to a track file.
/// Capture callbacks only copy the buffer; converting and disk writes happen on the writer's own queue.
final class TrackWriter: @unchecked Sendable {
    private let queue = DispatchQueue(label: "MeetInk.TrackWriter", qos: .userInitiated)
    /// Host time, in seconds, that position 0 of every track stands for.
    private let origin: Double
    /// Gets everything written to the file, on the writer's queue.
    private let onSamples: (@Sendable ([Float]) -> Void)?
    // Only touched on `queue`.
    private var file: AVAudioFile?
    private var converter: AVAudioConverter?
    private var failure: Error?

    init(url: URL, origin: Double, onSamples: (@Sendable ([Float]) -> Void)? = nil) throws {
        self.origin = origin
        self.onSamples = onSamples
        file = try AudioFiles.makeWriter(at: url)
    }

    func write(_ buffer: AVAudioPCMBuffer, hostTime: UInt64) {
        guard buffer.frameLength > 0, let copy = Self.copy(buffer) else { return }
        nonisolated(unsafe) let input = copy
        let time = AVAudioTime.seconds(forHostTime: hostTime) - origin
        queue.async { self.append(input, at: time) }
    }

    /// Flushes and closes the file. Returns the first error met while writing.
    func close() -> Error? {
        queue.sync {
            file?.close()
            file = nil
            return failure
        }
    }

    private func append(_ input: AVAudioPCMBuffer, at time: Double) {
        guard let file else { return }
        do {
            // A late start or a device change leaves a gap: fill it so the tracks stay aligned.
            try pad(file, until: time)
            if converter?.inputFormat != input.format {
                converter = AVAudioConverter(from: input.format, to: file.processingFormat)
                converter?.downmix = true
            }
            let ratio = file.processingFormat.sampleRate / input.format.sampleRate
            let capacity = AVAudioFrameCount(Double(input.frameLength) * ratio) + 64
            guard let converter,
                  let output = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: capacity)
            else { return }
            nonisolated(unsafe) var pending: AVAudioPCMBuffer? = input
            var error: NSError?
            converter.convert(to: output, error: &error) { _, status in
                defer { pending = nil }
                status.pointee = pending == nil ? .noDataNow : .haveData
                return pending
            }
            if let error { throw error }
            trim(output, ahead: file.length - AVAudioFramePosition(time * file.processingFormat.sampleRate))
            try write(output, to: file)
        } catch {
            failure = failure ?? error
        }
    }

    private func pad(_ file: AVAudioFile, until time: Double) throws {
        let rate = file.processingFormat.sampleRate
        var missing = AVAudioFramePosition(time * rate) - file.length
        // Smaller differences are normal callback jitter.
        guard missing > AVAudioFramePosition(rate / 4),
              let silence = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(rate))
        else { return }
        silence.floatChannelData?[0].initialize(repeating: 0, count: Int(silence.frameCapacity))
        while missing > 0 {
            silence.frameLength = AVAudioFrameCount(min(missing, AVAudioFramePosition(silence.frameCapacity)))
            try write(silence, to: file)
            missing -= AVAudioFramePosition(silence.frameLength)
        }
    }

    /// A device clock running fast puts its track ahead of the others. Dropping at most 20 ms of a buffer
    /// brings it back without cutting out a word.
    private func trim(_ buffer: AVAudioPCMBuffer, ahead: AVAudioFramePosition) {
        let rate = buffer.format.sampleRate
        let excess = ahead - AVAudioFramePosition(rate / 4)
        guard excess > 0, let data = buffer.floatChannelData?[0] else { return }
        let dropped = Int(min(excess, AVAudioFramePosition(rate / 50), AVAudioFramePosition(buffer.frameLength)))
        let left = Int(buffer.frameLength) - dropped
        memmove(data, data + dropped, left * MemoryLayout<Float>.size)
        buffer.frameLength = AVAudioFrameCount(left)
    }

    private func write(_ buffer: AVAudioPCMBuffer, to file: AVAudioFile) throws {
        guard buffer.frameLength > 0 else { return }
        try file.write(from: buffer)
        if let onSamples, let data = buffer.floatChannelData?[0] {
            onSamples(Array(UnsafeBufferPointer(start: data, count: Int(buffer.frameLength))))
        }
    }

    private static func copy(_ buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        guard let copy = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: buffer.frameLength) else {
            return nil
        }
        copy.frameLength = buffer.frameLength
        let source = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: buffer.audioBufferList))
        let destination = UnsafeMutableAudioBufferListPointer(copy.mutableAudioBufferList)
        for (from, to) in zip(source, destination) {
            guard let data = from.mData, let target = to.mData else { return nil }
            memcpy(target, data, Int(min(from.mDataByteSize, to.mDataByteSize)))
        }
        return copy
    }
}
