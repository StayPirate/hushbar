/// Changes the microphone state and reports only what the hardware confirms.
@MainActor
public final class MicrophoneController {
    public private(set) var state: MicrophoneState = .unavailable(.noInputDevice) {
        didSet {
            if state != oldValue { onStateChange?(state) }
        }
    }

    public var onStateChange: ((MicrophoneState) -> Void)?

    private let microphone: any Microphone

    public init(microphone: any Microphone) {
        self.microphone = microphone
        refresh()
    }

    /// Reads the state again, for example after another app changed it.
    public func refresh() {
        do {
            state = try microphone.isMuted() ? .muted : .active
        } catch {
            state = .unavailable(error)
        }
    }

    /// Flips the state the hardware reports now, which may differ from the last known one.
    public func toggle() {
        do {
            setMuted(!(try microphone.isMuted()))
        } catch {
            state = .unavailable(error)
        }
    }

    public func setMuted(_ muted: Bool) {
        do {
            try microphone.setMuted(muted)
            guard try microphone.isMuted() == muted else { throw MicrophoneProblem.changeNotApplied }
            state = muted ? .muted : .active
        } catch let problem as MicrophoneProblem {
            state = .unavailable(problem)
        } catch {
            state = .unavailable(.changeNotApplied)
        }
    }
}
