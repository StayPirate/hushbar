import HushbarCore

/// Simulated input devices.
@MainActor
final class FakeAudioInputs: AudioInputs {
    struct Device {
        var connection: UInt32 = 1
        /// Nil when the device has no mute control.
        var muted: Bool? = false
        var volumes: [Float] = [0.8]
        var ignoresMute = false
        var ignoresVolume = false
        var readProblem: MicrophoneProblem?
        var writeProblem: MicrophoneProblem?
    }

    var devices: [String: Device] = [:]
    var defaultUID: String?

    func defaultDevice() throws(MicrophoneProblem) -> InputDevice {
        guard let defaultUID, let device = device(uid: defaultUID) else { throw .noInputDevice }
        return device
    }

    func device(uid: String) -> InputDevice? {
        devices[uid].map { InputDevice(uid: uid, connection: $0.connection) }
    }

    func isMuted(_ device: InputDevice) throws(MicrophoneProblem) -> Bool? {
        try readable(device).muted
    }

    func setMuted(_ muted: Bool, on device: InputDevice) throws(MicrophoneProblem) {
        if !(try writable(device).ignoresMute) { devices[device.uid]?.muted = muted }
    }

    func volumes(of device: InputDevice) throws(MicrophoneProblem) -> [Float] {
        try readable(device).volumes
    }

    func setVolumes(_ volumes: [Float], on device: InputDevice) throws(MicrophoneProblem) {
        if !(try writable(device).ignoresVolume) { devices[device.uid]?.volumes = volumes }
    }

    private func readable(_ device: InputDevice) throws(MicrophoneProblem) -> Device {
        guard let device = devices[device.uid] else { throw .noInputDevice }
        if let problem = device.readProblem { throw problem }
        return device
    }

    private func writable(_ device: InputDevice) throws(MicrophoneProblem) -> Device {
        guard let device = devices[device.uid] else { throw .noInputDevice }
        if let problem = device.writeProblem { throw problem }
        return device
    }
}
