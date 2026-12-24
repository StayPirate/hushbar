import HushbarCore
import Testing

@MainActor
final class FakeMicrophone: Microphone {
    var muted = false
    var ignoresChanges = false
    var readProblem: MicrophoneProblem?
    var writeProblem: MicrophoneProblem?

    func isMuted() throws(MicrophoneProblem) -> Bool {
        if let readProblem { throw readProblem }
        return muted
    }

    func setMuted(_ muted: Bool) throws(MicrophoneProblem) {
        if let writeProblem { throw writeProblem }
        if !ignoresChanges { self.muted = muted }
    }
}

@MainActor
struct MicrophoneControllerTests {
    let microphone = FakeMicrophone()

    @Test(arguments: [false, true])
    func startsWithTheHardwareState(muted: Bool) {
        microphone.muted = muted
        let controller = MicrophoneController(microphone: microphone)
        #expect(controller.state == (muted ? .muted : .active))
    }

    @Test func togglesBackAndForth() {
        let controller = MicrophoneController(microphone: microphone)
        controller.toggle()
        #expect(controller.state == .muted)
        #expect(microphone.muted)
        controller.toggle()
        #expect(controller.state == .active)
        #expect(!microphone.muted)
    }

    @Test func refreshFollowsAnotherApp() {
        let controller = MicrophoneController(microphone: microphone)
        microphone.muted = true
        controller.refresh()
        #expect(controller.state == .muted)
    }

    @Test func toggleUsesTheRealStateNotTheLastKnownOne() {
        let controller = MicrophoneController(microphone: microphone)
        microphone.muted = true
        controller.toggle()
        #expect(controller.state == .active)
        #expect(!microphone.muted)
    }

    @Test func neverShowsMutedWhenTheDeviceIgnoresTheChange() {
        microphone.ignoresChanges = true
        let controller = MicrophoneController(microphone: microphone)
        controller.toggle()
        #expect(controller.state == .unavailable(.changeNotApplied))
    }

    @Test func reportsWriteErrors() {
        microphone.writeProblem = .hardwareError(-50)
        let controller = MicrophoneController(microphone: microphone)
        controller.toggle()
        #expect(controller.state == .unavailable(.hardwareError(-50)))
    }

    @Test func recoversWhenAMicrophoneAppears() {
        microphone.readProblem = .noInputDevice
        let controller = MicrophoneController(microphone: microphone)
        controller.toggle()
        #expect(controller.state == .unavailable(.noInputDevice))
        microphone.readProblem = nil
        controller.refresh()
        #expect(controller.state == .active)
    }

    @Test func notifiesOnlyRealChanges() {
        let controller = MicrophoneController(microphone: microphone)
        var states: [MicrophoneState] = []
        controller.onStateChange = { states.append($0) }
        controller.refresh()
        controller.toggle()
        controller.refresh()
        #expect(states == [.muted])
    }
}
