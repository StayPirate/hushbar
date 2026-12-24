import CoreAudio
import Foundation
import HushbarCore

/// Reads and changes the input devices through Core Audio, without recording audio.
///
/// Create one instance and keep it for the lifetime of the app: Core Audio holds an
/// unretained pointer to it.
@MainActor
final class CoreAudioInputs: AudioInputs {
    /// Called when the devices change or when anything changes the default one's controls.
    var onChange: (() -> Void)?

    private let system = AudioObjectID(kAudioObjectSystemObject)
    private var observedDevice: AudioObjectID?

    func startObserving() {
        addListener(to: system, Self.address(kAudioHardwarePropertyDefaultInputDevice))
        addListener(to: system, Self.address(kAudioHardwarePropertyDevices))
        observeDefaultDevice()
    }

    // MARK: - Devices

    func defaultDevice() throws(MicrophoneProblem) -> InputDevice {
        let id = try read(system, Self.address(kAudioHardwarePropertyDefaultInputDevice), AudioObjectID(0))
        guard id != kAudioObjectUnknown else { throw .noInputDevice }

        var address = Self.address(kAudioDevicePropertyDeviceUID)
        var uid: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        try check(AudioObjectGetPropertyData(id, &address, 0, nil, &size, &uid))
        guard let uid else { throw .noInputDevice }
        return InputDevice(uid: uid.takeRetainedValue() as String, connection: id)
    }

    func device(uid: String) -> InputDevice? {
        var address = Self.address(kAudioHardwarePropertyTranslateUIDToDevice)
        var qualifier = uid as CFString
        var id = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        let status = withUnsafePointer(to: &qualifier) {
            AudioObjectGetPropertyData(
                system, &address, UInt32(MemoryLayout<CFString>.size), $0, &size, &id)
        }
        guard status == noErr, id != kAudioObjectUnknown else { return nil }
        return InputDevice(uid: uid, connection: id)
    }

    // MARK: - Mute

    func isMuted(_ device: InputDevice) throws(MicrophoneProblem) -> Bool? {
        let controls = controls(kAudioDevicePropertyMute, of: device)
        guard !controls.isEmpty else { return nil }
        for control in controls where try read(device.connection, control, UInt32(0)) == 0 {
            return false
        }
        return true
    }

    func setMuted(_ muted: Bool, on device: InputDevice) throws(MicrophoneProblem) {
        let controls = controls(kAudioDevicePropertyMute, of: device)
        guard !controls.isEmpty, controls.allSatisfy({ isSettable(device.connection, $0) }) else {
            throw .muteNotSupported
        }
        for control in controls { try write(device.connection, control, UInt32(muted ? 1 : 0)) }

        // Some devices apply the change slightly later: wait for them, at most 0.1 seconds.
        for _ in 0..<10 {
            if try isMuted(device) == muted { return }
            usleep(10_000)
        }
    }

    // MARK: - Volume

    func volumes(of device: InputDevice) throws(MicrophoneProblem) -> [Float] {
        var volumes: [Float] = []
        for control in volumeControls(of: device) {
            volumes.append(try read(device.connection, control, Float32(0)))
        }
        return volumes
    }

    func setVolumes(_ volumes: [Float], on device: InputDevice) throws(MicrophoneProblem) {
        for (control, volume) in zip(volumeControls(of: device), volumes) {
            try write(device.connection, control, volume)
        }
    }

    private func volumeControls(of device: InputDevice) -> [AudioObjectPropertyAddress] {
        let controls = controls(kAudioDevicePropertyVolumeScalar, of: device)
        // Silencing only some channels would leave the microphone active.
        return controls.allSatisfy { isSettable(device.connection, $0) } ? controls : []
    }

    // MARK: - Properties

    /// The main control if there is one, otherwise the control of each channel.
    private func controls(
        _ selector: AudioObjectPropertySelector, of device: InputDevice
    ) -> [AudioObjectPropertyAddress] {
        var main = Self.address(selector, scope: kAudioObjectPropertyScopeInput)
        if AudioObjectHasProperty(device.connection, &main) { return [main] }

        let channels = channelCount(of: device)
        guard channels > 0 else { return [] }
        let controls = (1...channels).map {
            Self.address(selector, scope: kAudioObjectPropertyScopeInput, element: $0)
        }
        return controls.allSatisfy { control in
            var control = control
            return AudioObjectHasProperty(device.connection, &control)
        } ? controls : []
    }

    private func channelCount(of device: InputDevice) -> UInt32 {
        var address = Self.address(
            kAudioDevicePropertyStreamConfiguration, scope: kAudioObjectPropertyScopeInput)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(device.connection, &address, 0, nil, &size) == noErr,
            size >= UInt32(MemoryLayout<AudioBufferList>.size)
        else { return 0 }

        let data = UnsafeMutableRawPointer.allocate(
            byteCount: Int(size), alignment: MemoryLayout<AudioBufferList>.alignment)
        defer { data.deallocate() }
        guard AudioObjectGetPropertyData(device.connection, &address, 0, nil, &size, data) == noErr
        else { return 0 }
        let buffers = UnsafeMutableAudioBufferListPointer(
            data.assumingMemoryBound(to: AudioBufferList.self))
        return buffers.reduce(0) { $0 + $1.mNumberChannels }
    }

    private func isSettable(_ object: AudioObjectID, _ address: AudioObjectPropertyAddress) -> Bool {
        var address = address
        var settable: DarwinBoolean = false
        return AudioObjectIsPropertySettable(object, &address, &settable) == noErr && settable.boolValue
    }

    private func read<Value: BitwiseCopyable>(
        _ object: AudioObjectID, _ address: AudioObjectPropertyAddress, _ initial: Value
    ) throws(MicrophoneProblem) -> Value {
        var address = address
        var value = initial
        var size = UInt32(MemoryLayout<Value>.size)
        try check(AudioObjectGetPropertyData(object, &address, 0, nil, &size, &value))
        return value
    }

    private func write<Value: BitwiseCopyable>(
        _ object: AudioObjectID, _ address: AudioObjectPropertyAddress, _ value: Value
    ) throws(MicrophoneProblem) {
        var address = address
        var value = value
        let size = UInt32(MemoryLayout<Value>.size)
        try check(AudioObjectSetPropertyData(object, &address, 0, nil, size, &value))
    }

    private func check(_ status: OSStatus) throws(MicrophoneProblem) {
        guard status == noErr else { throw .hardwareError(status) }
    }

    private static func address(
        _ selector: AudioObjectPropertySelector,
        scope: AudioObjectPropertyScope = kAudioObjectPropertyScopeGlobal,
        element: AudioObjectPropertyElement = kAudioObjectPropertyElementMain
    ) -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: selector, mScope: scope, mElement: element)
    }

    // MARK: - Observing

    fileprivate func propertyChanged() {
        observeDefaultDevice()
        onChange?()
    }

    private func observeDefaultDevice() {
        let device = try? defaultDevice().connection
        guard device != observedDevice else { return }
        let controls = [kAudioDevicePropertyMute, kAudioDevicePropertyVolumeScalar].map {
            Self.address(
                $0, scope: kAudioObjectPropertyScopeInput, element: kAudioObjectPropertyElementWildcard)
        }
        if let observedDevice {
            for var control in controls {
                // Fails harmlessly when the old device has been disconnected.
                AudioObjectRemovePropertyListener(observedDevice, &control, propertyListener, context)
            }
        }
        observedDevice = device
        if let device {
            for control in controls { addListener(to: device, control) }
        }
    }

    private func addListener(to object: AudioObjectID, _ address: AudioObjectPropertyAddress) {
        var address = address
        let status = AudioObjectAddPropertyListener(object, &address, propertyListener, context)
        if status != noErr { log.error("Cannot observe audio object \(object): \(status)") }
    }

    private var context: UnsafeMutableRawPointer { Unmanaged.passUnretained(self).toOpaque() }
}

/// Core Audio calls this on its own thread. A plain function, unlike a block, can be
/// removed reliably from Swift.
private func propertyListener(
    _: AudioObjectID, _: UInt32, _: UnsafePointer<AudioObjectPropertyAddress>,
    context: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let context else { return noErr }
    let inputs = Unmanaged<CoreAudioInputs>.fromOpaque(context).takeUnretainedValue()
    Task { @MainActor in inputs.propertyChanged() }
    return noErr
}
