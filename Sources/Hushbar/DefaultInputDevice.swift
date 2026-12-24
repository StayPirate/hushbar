import CoreAudio
import HushbarCore

/// The system default input device, controlled through its Core Audio mute property.
///
/// Create one instance and keep it for the lifetime of the app: Core Audio holds an
/// unretained pointer to it.
@MainActor
final class DefaultInputDevice: Microphone {
    /// Called when the default device changes or when anything changes its mute state.
    var onChange: (() -> Void)?

    private var observedDevice: AudioObjectID?

    init() {
        addListener(to: AudioObjectID(kAudioObjectSystemObject), Self.defaultInputAddress)
        observeCurrentDevice()
    }

    func isMuted() throws(MicrophoneProblem) -> Bool {
        let device = try currentDevice()
        var address = Self.muteAddress
        guard AudioObjectHasProperty(device, &address) else { throw .muteNotSupported }
        return try readUInt32(device, address) != 0
    }

    func setMuted(_ muted: Bool) throws(MicrophoneProblem) {
        let device = try currentDevice()
        var address = Self.muteAddress
        guard AudioObjectHasProperty(device, &address) else { throw .muteNotSupported }

        var settable: DarwinBoolean = false
        try check(AudioObjectIsPropertySettable(device, &address, &settable))
        guard settable.boolValue else { throw .muteNotSupported }

        var value: UInt32 = muted ? 1 : 0
        let size = UInt32(MemoryLayout<UInt32>.size)
        try check(AudioObjectSetPropertyData(device, &address, 0, nil, size, &value))
    }

    // MARK: - Reading

    private func currentDevice() throws(MicrophoneProblem) -> AudioObjectID {
        let device = try readUInt32(AudioObjectID(kAudioObjectSystemObject), Self.defaultInputAddress)
        guard device != kAudioObjectUnknown else { throw .noInputDevice }
        return device
    }

    private func readUInt32(
        _ object: AudioObjectID, _ address: AudioObjectPropertyAddress
    ) throws(MicrophoneProblem) -> UInt32 {
        var address = address
        var value: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        try check(AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value))
        return value
    }

    private func check(_ status: OSStatus) throws(MicrophoneProblem) {
        guard status == noErr else { throw .hardwareError(status) }
    }

    // MARK: - Observing

    fileprivate func propertyChanged() {
        observeCurrentDevice()
        onChange?()
    }

    private func observeCurrentDevice() {
        let device = try? currentDevice()
        guard device != observedDevice else { return }
        if let observedDevice {
            var address = Self.muteAddress
            // Fails harmlessly when the old device has been disconnected.
            AudioObjectRemovePropertyListener(observedDevice, &address, propertyListener, context)
        }
        observedDevice = device
        if let device { addListener(to: device, Self.muteAddress) }
    }

    private func addListener(to object: AudioObjectID, _ address: AudioObjectPropertyAddress) {
        var address = address
        let status = AudioObjectAddPropertyListener(object, &address, propertyListener, context)
        if status != noErr { log.error("Cannot observe audio object \(object): \(status)") }
    }

    private var context: UnsafeMutableRawPointer { Unmanaged.passUnretained(self).toOpaque() }

    private static let defaultInputAddress = AudioObjectPropertyAddress(
        mSelector: kAudioHardwarePropertyDefaultInputDevice,
        mScope: kAudioObjectPropertyScopeGlobal,
        mElement: kAudioObjectPropertyElementMain)

    private static let muteAddress = AudioObjectPropertyAddress(
        mSelector: kAudioDevicePropertyMute,
        mScope: kAudioObjectPropertyScopeInput,
        mElement: kAudioObjectPropertyElementMain)
}

/// Core Audio calls this on its own thread. A plain function, unlike a block, can be
/// removed reliably from Swift.
private func propertyListener(
    _: AudioObjectID, _: UInt32, _: UnsafePointer<AudioObjectPropertyAddress>,
    context: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let context else { return noErr }
    let device = Unmanaged<DefaultInputDevice>.fromOpaque(context).takeUnretainedValue()
    Task { @MainActor in device.propertyChanged() }
    return noErr
}
