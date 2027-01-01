import AVFoundation

enum AudioImporter {
    enum Failure: LocalizedError {
        case noAudio

        var errorDescription: String? { "File không có âm thanh đọc được." }
    }

    /// Decodes the audio of any file AVFoundation can read (audio or video) into `destination`.
    static func convert(_ source: URL, to destination: URL) async throws {
        let asset = AVURLAsset(url: source)
        let tracks = try await asset.loadTracks(withMediaType: .audio)
        guard !tracks.isEmpty else { throw Failure.noAudio }

        let reader = try AVAssetReader(asset: asset)
        let output = AVAssetReaderAudioMixOutput(
            audioTracks: tracks,
            audioSettings: [
                AVFormatIDKey: kAudioFormatLinearPCM,
                AVSampleRateKey: AudioFiles.sampleRate,
                AVNumberOfChannelsKey: 1,
                AVLinearPCMBitDepthKey: 32,
                AVLinearPCMIsFloatKey: true,
                AVLinearPCMIsNonInterleaved: false,
                AVLinearPCMIsBigEndianKey: false
            ])
        reader.add(output)
        guard reader.startReading() else { throw reader.error ?? Failure.noAudio }

        let writer = try AudioFiles.makeWriter(at: destination)
        while let sample = output.copyNextSampleBuffer() {
            try Task.checkCancellation()
            let frames = AVAudioFrameCount(CMSampleBufferGetNumSamples(sample))
            guard frames > 0,
                  let buffer = AVAudioPCMBuffer(pcmFormat: writer.processingFormat, frameCapacity: frames)
            else { continue }
            buffer.frameLength = frames
            let status = CMSampleBufferCopyPCMDataIntoAudioBufferList(
                sample, at: 0, frameCount: Int32(frames), into: buffer.mutableAudioBufferList)
            guard status == noErr else { throw Failure.noAudio }
            try writer.write(from: buffer)
        }
        if reader.status == .failed { throw reader.error ?? Failure.noAudio }
    }
}
