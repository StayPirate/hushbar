/// Why the microphone state cannot be read or changed.
public enum MicrophoneProblem: Error, Equatable, Sendable {
    case noInputDevice
    case muteNotSupported
    /// The device accepted the request but still reports the old value.
    case changeNotApplied
    case hardwareError(Int32)
}

/// The microphone state as last read from the hardware.
public enum MicrophoneState: Equatable, Sendable {
    case active
    case muted
    case unavailable(MicrophoneProblem)
}

/// Access to the current input device.
@MainActor
public protocol Microphone: AnyObject {
    func isMuted() throws(MicrophoneProblem) -> Bool
    func setMuted(_ muted: Bool) throws(MicrophoneProblem)
}
