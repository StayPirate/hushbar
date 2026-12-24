import AppKit
import HushbarCore
import os

let log = Logger(subsystem: "io.github.staypirate.hushbar", category: "app")

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let audio = CoreAudioInputs()
    private let preferences = Preferences(storage: UserDefaults.standard)
    private lazy var controller = MicrophoneController(audio: audio, preferences: preferences)
    private lazy var statusItem = StatusItemController(
        controller: controller, preferences: preferences)
    private lazy var hotKey = GlobalHotKey { [controller] in controller.toggle() }
    private var terminationSignal: (any DispatchSourceSignal)?

    func applicationDidFinishLaunching(_: Notification) {
        controller.onStateChange = { [statusItem] state in
            log.notice("State: \(String(describing: state), privacy: .public)")
            statusItem.show(state)
        }
        audio.onChange = { [controller] in controller.hardwareChanged() }
        audio.startObserving()
        controller.start()

        let shortcut = Shortcut.toggleMute
        let status = hotKey.register(shortcut)
        statusItem.shortcutStatus =
            status == noErr
            ? "Shortcut: \(shortcut.label)"
            : "Shortcut \(shortcut.label) is not available (\(status))"
        log.notice("Shortcut registration: \(status)")

        quitCleanlyWhenKilled()
    }

    func applicationWillTerminate(_: Notification) {
        controller.prepareToQuit()
    }

    /// Makes `killall Hushbar` reactivate the microphone, as Quit does.
    private func quitCleanlyWhenKilled() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { MainActor.assumeIsolated { NSApp.terminate(nil) } }
        source.resume()
        terminationSignal = source
    }
}
