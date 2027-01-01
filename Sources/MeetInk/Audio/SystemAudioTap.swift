import AVFoundation
import CoreAudio

/// Captures everything the Mac plays, through a Core Audio process tap on a private aggregate device.
final class SystemAudioTap {
    struct Failure: LocalizedError {
        let step: String
        let status: OSStatus

        var errorDescription: String? { "Không thu được âm thanh hệ thống (\(step), mã \(status))." }
    }

    private var tapID = AudioObjectID(kAudioObjectUnknown)
    private var deviceID = AudioObjectID(kAudioObjectUnknown)
    private var procID: AudioDeviceIOProcID?
    private let queue = DispatchQueue(label: "MeetInk.SystemAudioTap", qos: .userInitiated)

    func start(writingTo writer: TrackWriter) throws {
        do {
            let description = CATapDescription(monoGlobalTapButExcludeProcesses: [])
            description.uuid = UUID()
            description.isPrivate = true
            description.muteBehavior = .unmuted
            try check(AudioHardwareCreateProcessTap(description, &tapID), "tạo tap")

            var streamDescription: AudioStreamBasicDescription = try read(
                tapID, kAudioTapPropertyFormat, AudioStreamBasicDescription())
            guard let format = AVAudioFormat(streamDescription: &streamDescription) else {
                throw Failure(step: "định dạng", status: -1)
            }

            let outputID: AudioObjectID = try read(
                AudioObjectID(kAudioObjectSystemObject), kAudioHardwarePropertyDefaultOutputDevice,
                AudioObjectID(kAudioObjectUnknown))
            let outputUID = try read(outputID, kAudioDevicePropertyDeviceUID, "" as CFString) as String

            let aggregate: [String: Any] = [
                kAudioAggregateDeviceNameKey: "MeetInk",
                kAudioAggregateDeviceUIDKey: UUID().uuidString,
                kAudioAggregateDeviceMainSubDeviceKey: outputUID,
                kAudioAggregateDeviceIsPrivateKey: true,
                kAudioAggregateDeviceTapAutoStartKey: true,
                kAudioAggregateDeviceSubDeviceListKey: [[kAudioSubDeviceUIDKey: outputUID]],
                kAudioAggregateDeviceTapListKey: [[
                    kAudioSubTapUIDKey: description.uuid.uuidString,
                    kAudioSubTapDriftCompensationKey: true
                ]]
            ]
            try check(AudioHardwareCreateAggregateDevice(aggregate as CFDictionary, &deviceID), "tạo thiết bị")

            try check(
                AudioDeviceCreateIOProcIDWithBlock(&procID, deviceID, queue) { _, input, inputTime, _, _ in
                    // The tap's stream comes after any input streams of the output device.
                    let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: input))
                    guard let last = buffers.last else { return }
                    var list = AudioBufferList(mNumberBuffers: 1, mBuffers: last)
                    // The buffer only lives inside this scope; the writer copies it.
                    withUnsafeMutablePointer(to: &list) { pointer in
                        guard let buffer = AVAudioPCMBuffer(pcmFormat: format, bufferListNoCopy: pointer) else { return }
                        writer.write(buffer, hostTime: inputTime.pointee.mHostTime)
                    }
                }, "đăng ký")
            try check(AudioDeviceStart(deviceID, procID), "bắt đầu")
        } catch {
            stop()
            throw error
        }
    }

    func stop() {
        if let procID {
            AudioDeviceStop(deviceID, procID)
            AudioDeviceDestroyIOProcID(deviceID, procID)
            self.procID = nil
        }
        if deviceID != kAudioObjectUnknown {
            AudioHardwareDestroyAggregateDevice(deviceID)
            deviceID = AudioObjectID(kAudioObjectUnknown)
        }
        if tapID != kAudioObjectUnknown {
            AudioHardwareDestroyProcessTap(tapID)
            tapID = AudioObjectID(kAudioObjectUnknown)
        }
        queue.sync {}
    }

    private func check(_ status: OSStatus, _ step: String) throws {
        guard status == noErr else { throw Failure(step: step, status: status) }
    }

    private func read<Value>(
        _ object: AudioObjectID, _ selector: AudioObjectPropertySelector, _ initial: Value
    ) throws -> Value {
        var address = AudioObjectPropertyAddress(
            mSelector: selector, mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        var size = UInt32(MemoryLayout<Value>.size)
        var value = initial
        let status = withUnsafeMutablePointer(to: &value) {
            AudioObjectGetPropertyData(object, &address, 0, nil, &size, $0)
        }
        try check(status, "đọc thiết bị")
        return value
    }
}
