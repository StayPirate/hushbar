/// Why the microphone state cannot be read or changed.
public enum MicrophoneProblem: Error, Equatable, Sendable {
    case noInputDevice
    /// The device has neither a mute control nor a volume control.
    case muteNotSupported
    /// The device accepted the request but still reports the old value.
    case changeNotApplied
    case hardwareError(Int32)
}

public struct InputDevice: Equatable, Sendable {
    /// Identifies the same hardware across reconnections and restarts.
    public let uid: String
    /// Changes at every reconnection, when the hardware may have lost its mute state.
    public let connection: UInt32

    public init(uid: String, connection: UInt32) {
        self.uid = uid
        self.connection = connection
    }
}

/// The hardware operations the logic needs.
@MainActor
public protocol AudioInputs: AnyObject {
    /// Throws `noInputDevice` when there is none.
    func defaultDevice() throws(MicrophoneProblem) -> InputDevice
    /// Returns nil when the device is not connected.
    func device(uid: String) -> InputDevice?

    /// Returns nil when the device has no mute control.
    func isMuted(_ device: InputDevice) throws(MicrophoneProblem) -> Bool?
    func setMuted(_ muted: Bool, on device: InputDevice) throws(MicrophoneProblem)

    /// One value per adjustable volume control, from 0 to 1. Empty when there are none.
    func volumes(of device: InputDevice) throws(MicrophoneProblem) -> [Float]
    func setVolumes(_ volumes: [Float], on device: InputDevice) throws(MicrophoneProblem)
}
