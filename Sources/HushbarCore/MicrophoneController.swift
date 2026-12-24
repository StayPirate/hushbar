/// The microphone state as confirmed by the hardware.
public enum MicrophoneState: Equatable, Sendable {
    case active
    case muted
    /// The state is unknown, or the microphone could not be changed and may be active.
    case unavailable(MicrophoneProblem)
}

/// Applies the requested state to the default input device and follows outside changes.
@MainActor
public final class MicrophoneController {
    public private(set) var state: MicrophoneState = .unavailable(.noInputDevice) {
        didSet {
            if state != oldValue { onStateChange?(state) }
        }
    }

    public var onStateChange: ((MicrophoneState) -> Void)?

    /// Used when a microphone without mute support is at zero and its old volume is unknown.
    static let defaultVolume: Float = 0.5

    private let audio: any AudioInputs
    private let preferences: Preferences
    private var currentDevice: InputDevice?
    /// The last requested or observed state. It carries over to the next input device.
    private var wantsMuted = false

    public init(audio: any AudioInputs, preferences: Preferences) {
        self.audio = audio
        self.preferences = preferences
    }

    // MARK: - Events

    /// Applies the initial state chosen by the user.
    public func start() {
        setMuted(preferences.initialState == .muted)
    }

    public func toggle() {
        guard let device = findCurrentDevice() else { return }
        if case .unavailable = state {
            setMuted(!wantsMuted)
        } else if let muted = try? isMuted(device) {
            // The real state may differ from the last known one.
            setMuted(!muted)
        } else {
            setMuted(!wantsMuted)
        }
    }

    /// Call when the input devices or the controls of the current one change.
    public func hardwareChanged() {
        let previousDevice = currentDevice
        guard let device = findCurrentDevice() else { return }
        if device != previousDevice && wantsMuted {
            setMuted(true)
        } else {
            followOutsideChanges(of: device)
        }
    }

    /// Leaves the microphone active, because its state is not visible without the app.
    public func prepareToQuit() {
        setMuted(false)
    }

    // MARK: - State

    private func setMuted(_ muted: Bool) {
        wantsMuted = muted
        if !muted { restoreMutedDevices() }
        guard let device = findCurrentDevice() else { return }
        do {
            if muted { try mute(device) } else { try unmute(device) }
            state = muted ? .muted : .active
        } catch {
            state = .unavailable(error)
        }
    }

    private func followOutsideChanges(of device: InputDevice) {
        // A device muted earlier may have been connected again.
        if !wantsMuted { restoreMutedDevices() }
        do {
            if try isMuted(device) {
                wantsMuted = true
                state = .muted
            } else if wantsMuted, case .unavailable = state {
                // Muting failed: keep the warning until the user acts or the device changes.
            } else {
                wantsMuted = false
                state = .active
                restoreMutedDevices()
            }
        } catch {
            state = .unavailable(error)
        }
    }

    private func findCurrentDevice() -> InputDevice? {
        do {
            currentDevice = try audio.defaultDevice()
        } catch {
            currentDevice = nil
            state = .unavailable(error)
        }
        return currentDevice
    }

    // MARK: - Devices

    private func isMuted(_ device: InputDevice) throws(MicrophoneProblem) -> Bool {
        let muted = try audio.isMuted(device)
        if muted == true { return true }
        // Zero volume counts as muted only where it replaces the mute control.
        let usesVolume = muted == nil || preferences.mutedDevices[device.uid]?.isEmpty == false
        return usesVolume ? isSilent(try audio.volumes(of: device)) : false
    }

    private func mute(_ device: InputDevice) throws(MicrophoneProblem) {
        guard !(try isMuted(device)) else { return }
        var problem = MicrophoneProblem.muteNotSupported

        if try audio.isMuted(device) != nil {
            // Saved before the change, so that a crash in between can be repaired.
            preferences.mutedDevices[device.uid] = []
            do {
                try audio.setMuted(true, on: device)
                if try audio.isMuted(device) == true { return }
                problem = .changeNotApplied
            } catch {
                problem = error
            }
            preferences.mutedDevices[device.uid] = nil
        }

        let volumes = try audio.volumes(of: device)
        guard !volumes.isEmpty else { throw problem }
        preferences.mutedDevices[device.uid] = volumes
        do {
            try audio.setVolumes(volumes.map { _ in 0 }, on: device)
            if try isMuted(device) { return }
            problem = .changeNotApplied
        } catch {
            problem = error
        }
        try? audio.setVolumes(volumes, on: device)
        preferences.mutedDevices[device.uid] = nil
        throw problem
    }

    private func unmute(_ device: InputDevice) throws(MicrophoneProblem) {
        let muted = try audio.isMuted(device)
        if muted == true { try audio.setMuted(false, on: device) }

        let savedVolumes = preferences.mutedDevices[device.uid] ?? []
        if muted == nil || !savedVolumes.isEmpty {
            let volumes = try audio.volumes(of: device)
            // If the volume is not zero, someone else already changed it: leave it alone.
            if isSilent(volumes) {
                let restored =
                    savedVolumes.count == volumes.count
                    ? savedVolumes : volumes.map { _ in Self.defaultVolume }
                try audio.setVolumes(restored, on: device)
            }
        }

        guard !(try isMuted(device)) else { throw .changeNotApplied }
        preferences.mutedDevices[device.uid] = nil
    }

    /// Restores every connected device the app muted, not only the current one.
    private func restoreMutedDevices() {
        for uid in preferences.mutedDevices.keys {
            guard let device = audio.device(uid: uid) else { continue }
            // On failure the device stays in the list and is tried again later.
            try? unmute(device)
        }
    }

    private func isSilent(_ volumes: [Float]) -> Bool {
        !volumes.isEmpty && volumes.allSatisfy { $0 == 0 }
    }
}
