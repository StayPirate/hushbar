import Foundation
import Testing

@testable import HushbarCore

@MainActor
final class MicrophoneControllerTests {
    let audio = FakeAudioInputs()
    let preferences: Preferences
    let suiteName = "HushbarTests-\(UUID().uuidString)"

    init() throws {
        preferences = Preferences(defaults: try #require(UserDefaults(suiteName: suiteName)))
        audio.devices["builtin"] = .init()
        audio.defaultUID = "builtin"
    }

    deinit {
        UserDefaults.standard.removePersistentDomain(forName: suiteName)
    }

    func makeStartedController(_ initialState: InitialState = .active) -> MicrophoneController {
        preferences.initialState = initialState
        let controller = MicrophoneController(audio: audio, preferences: preferences)
        controller.start()
        return controller
    }

    /// Connects a device and makes it the default, as macOS does with headphones.
    func connect(_ uid: String, _ device: FakeAudioInputs.Device = .init()) {
        audio.devices[uid] = device
        audio.defaultUID = uid
    }

    // MARK: - Toggle and initial state

    @Test func togglesBackAndForth() {
        let controller = makeStartedController()
        controller.toggle()
        #expect(controller.state == .muted)
        #expect(audio.devices["builtin"]?.muted == true)
        controller.toggle()
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.muted == false)
    }

    @Test(arguments: InitialState.allCases, [false, true])
    func appliesTheInitialState(initialState: InitialState, mutedBefore: Bool) {
        audio.devices["builtin"]?.muted = mutedBefore
        let controller = makeStartedController(initialState)
        #expect(controller.state == (initialState == .muted ? .muted : .active))
        #expect(audio.devices["builtin"]?.muted == (initialState == .muted))
    }

    @Test func appliesTheInitialStateWhenAMicrophoneAppearsLater() {
        audio.defaultUID = nil
        let controller = makeStartedController(.muted)
        #expect(controller.state == .unavailable(.noInputDevice))
        audio.defaultUID = "builtin"
        controller.hardwareChanged()
        #expect(controller.state == .muted)
    }

    @Test func notifiesOnlyRealChanges() {
        let controller = makeStartedController()
        var states: [MicrophoneState] = []
        controller.onStateChange = { states.append($0) }
        controller.hardwareChanged()
        controller.toggle()
        controller.hardwareChanged()
        #expect(states == [.muted])
    }

    // MARK: - Input device changes

    @Test func mutesTheNewDeviceWhileMuted() {
        let controller = makeStartedController(.muted)
        connect("headset")
        controller.hardwareChanged()
        #expect(controller.state == .muted)
        #expect(audio.devices["headset"]?.muted == true)
    }

    @Test func leavesTheNewDeviceAloneWhileActive() {
        let controller = makeStartedController()
        connect("headset")
        controller.hardwareChanged()
        #expect(controller.state == .active)
        #expect(audio.devices["headset"]?.muted == false)
    }

    @Test func showsThatTheNewDeviceIsAlreadyMuted() {
        let controller = makeStartedController()
        connect("headset", .init(muted: true))
        controller.hardwareChanged()
        #expect(controller.state == .muted)
    }

    @Test func unmutingRestoresEveryDeviceItMuted() {
        let controller = makeStartedController(.muted)
        connect("headset")
        controller.hardwareChanged()
        controller.toggle()
        #expect(audio.devices["headset"]?.muted == false)
        #expect(audio.devices["builtin"]?.muted == false)
    }

    @Test func mutesAgainADeviceThatReconnectsUnmuted() {
        let controller = makeStartedController(.muted)
        audio.devices["builtin"] = .init(connection: 2)
        controller.hardwareChanged()
        #expect(controller.state == .muted)
        #expect(audio.devices["builtin"]?.muted == true)
    }

    @Test func restoresADeviceThatWasDisconnectedDuringUnmute() {
        connect("headset")
        let controller = makeStartedController(.muted)
        let headset = audio.devices.removeValue(forKey: "headset")
        audio.defaultUID = "builtin"
        controller.hardwareChanged()
        controller.toggle()
        #expect(controller.state == .active)

        audio.devices["headset"] = headset
        controller.hardwareChanged()
        #expect(audio.devices["headset"]?.muted == false)
    }

    @Test func staysMutedAfterVisitingADeviceThatCannotBeMuted() {
        let controller = makeStartedController(.muted)
        connect("phone", .init(muted: nil, volumes: []))
        controller.hardwareChanged()
        #expect(controller.state == .unavailable(.muteNotSupported))
        audio.devices["builtin"]?.muted = false
        audio.defaultUID = "builtin"
        controller.hardwareChanged()
        #expect(controller.state == .muted)
    }

    // MARK: - Changes made by other apps

    @Test func followsAnotherApp() {
        let controller = makeStartedController()
        audio.devices["builtin"]?.muted = true
        controller.hardwareChanged()
        #expect(controller.state == .muted)
        audio.devices["builtin"]?.muted = false
        controller.hardwareChanged()
        #expect(controller.state == .active)
    }

    @Test func toggleUsesTheRealStateNotTheLastKnownOne() {
        let controller = makeStartedController()
        audio.devices["builtin"]?.muted = true
        controller.toggle()
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.muted == false)
    }

    @Test func followsAnotherAppThatRaisesTheVolume() {
        audio.devices["builtin"] = .init(muted: nil, volumes: [0.8])
        let controller = makeStartedController(.muted)
        audio.devices["builtin"]?.volumes = [0.3]
        controller.hardwareChanged()
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.volumes == [0.3])
    }

    // MARK: - Microphones without a working mute control

    @Test func fallsBackToTheVolumeAndRestoresIt() {
        audio.devices["builtin"] = .init(muted: nil, volumes: [0.7, 0.4])
        let controller = makeStartedController()
        controller.toggle()
        #expect(controller.state == .muted)
        #expect(audio.devices["builtin"]?.volumes == [0, 0])
        controller.toggle()
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.volumes == [0.7, 0.4])
    }

    @Test func fallsBackWhenTheMuteControlIsIgnored() {
        audio.devices["builtin"]?.ignoresMute = true
        let controller = makeStartedController()
        controller.toggle()
        #expect(controller.state == .muted)
        #expect(audio.devices["builtin"]?.volumes == [0])
        controller.hardwareChanged()
        #expect(controller.state == .muted)
        controller.toggle()
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.volumes == [0.8])
    }

    @Test(arguments: InitialState.allCases)
    func restoresTheVolumeAfterACrash(initialState: InitialState) {
        audio.devices["builtin"] = .init(muted: nil, volumes: [0.7])
        _ = makeStartedController(.muted)
        // The first controller never quits. A new one starts from the saved data.
        let controller = makeStartedController(initialState)
        if initialState == .muted { controller.toggle() }
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.volumes == [0.7])
    }

    @Test func usesADefaultVolumeWhenTheOldOneIsUnknown() {
        audio.devices["builtin"] = .init(muted: nil, volumes: [0])
        let controller = makeStartedController()
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.volumes == [MicrophoneController.defaultVolume])
    }

    @Test func zeroVolumeIsNotMutedWhenTheMuteControlWorks() {
        audio.devices["builtin"]?.volumes = [0]
        let controller = makeStartedController()
        #expect(controller.state == .active)
        #expect(audio.devices["builtin"]?.volumes == [0])
    }

    @Test func warnsWhenNothingWorks() {
        audio.devices["builtin"] = .init(muted: nil, volumes: [])
        let controller = makeStartedController()
        #expect(controller.state == .active)
        controller.toggle()
        #expect(controller.state == .unavailable(.muteNotSupported))
        controller.hardwareChanged()
        #expect(controller.state == .unavailable(.muteNotSupported))
        controller.toggle()
        #expect(controller.state == .active)
    }

    @Test func neverShowsMutedWhenTheDeviceIgnoresEverything() {
        audio.devices["builtin"] = .init(ignoresMute: true, ignoresVolume: true)
        let controller = makeStartedController(.muted)
        #expect(controller.state == .unavailable(.changeNotApplied))
        #expect(preferences.mutedDevices.isEmpty)
    }

    // MARK: - Core Audio errors

    @Test func reportsReadErrorsAndRecovers() {
        let controller = makeStartedController()
        audio.devices["builtin"]?.readProblem = .hardwareError(-1)
        controller.hardwareChanged()
        #expect(controller.state == .unavailable(.hardwareError(-1)))
        audio.devices["builtin"]?.readProblem = nil
        controller.hardwareChanged()
        #expect(controller.state == .active)
    }

    @Test func reportsWriteErrors() {
        let controller = makeStartedController()
        audio.devices["builtin"]?.writeProblem = .hardwareError(-50)
        controller.toggle()
        #expect(controller.state == .unavailable(.hardwareError(-50)))
        #expect(audio.devices["builtin"]?.volumes == [0.8])
    }

    @Test func toggleWithoutAMicrophoneDoesNotAffectTheNextOne() {
        audio.defaultUID = nil
        let controller = makeStartedController()
        controller.toggle()
        #expect(controller.state == .unavailable(.noInputDevice))
        audio.defaultUID = "builtin"
        controller.hardwareChanged()
        #expect(controller.state == .active)
    }

    // MARK: - Quit

    @Test func quittingRestoresEveryDevice() {
        let controller = makeStartedController(.muted)
        connect("headset", .init(muted: nil, volumes: [0.6]))
        controller.hardwareChanged()
        controller.prepareToQuit()
        #expect(audio.devices["builtin"]?.muted == false)
        #expect(audio.devices["headset"]?.volumes == [0.6])
        #expect(preferences.mutedDevices.isEmpty)
    }
}
