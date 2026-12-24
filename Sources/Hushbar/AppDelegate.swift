import AppKit
import HushbarCore
import os

let log = Logger(subsystem: "io.github.staypirate.hushbar", category: "app")

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let device = DefaultInputDevice()
    private lazy var controller = MicrophoneController(microphone: device)
    private lazy var statusItem = StatusItemController(controller: controller)
    private lazy var hotKey = GlobalHotKey { [controller] in
        log.notice("Shortcut pressed")
        controller.toggle()
    }

    func applicationDidFinishLaunching(_: Notification) {
        controller.onStateChange = { [statusItem] state in
            log.notice("State: \(String(describing: state), privacy: .public)")
            statusItem.show(state)
        }
        device.onChange = { [controller] in controller.refresh() }

        let shortcut = Shortcut.toggleMute
        let status = hotKey.register(shortcut)
        statusItem.shortcutStatus =
            status == noErr
            ? "Shortcut: \(shortcut.label)"
            : "Shortcut \(shortcut.label) is not available (\(status))"
        log.notice("Shortcut registration: \(status)")
        log.notice("Initial state: \(String(describing: self.controller.state), privacy: .public)")
    }

    /// Without the icon the user could not see that the microphone is muted.
    func applicationWillTerminate(_: Notification) {
        controller.refresh()
        if controller.state == .muted { controller.setMuted(false) }
    }
}
