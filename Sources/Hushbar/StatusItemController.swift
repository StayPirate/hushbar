import AppKit
import HushbarCore

/// The menu bar icon: left click toggles, right click or Control-click opens the menu.
@MainActor
final class StatusItemController: NSObject {
    /// Shown in the menu, so that a failed registration is visible.
    var shortcutStatus = ""

    private let controller: MicrophoneController
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    init(controller: MicrophoneController) {
        self.controller = controller
        super.init()
        statusItem.button?.target = self
        statusItem.button?.action = #selector(clicked)
        statusItem.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        show(controller.state)
    }

    func show(_ state: MicrophoneState) {
        let image = NSImage(systemSymbolName: state.symbolName, accessibilityDescription: state.title)
        image?.isTemplate = true
        statusItem.button?.image = image
        statusItem.button?.toolTip = state.title
    }

    @objc private func clicked() {
        let event = NSApp.currentEvent
        if event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true {
            openMenu()
        } else {
            controller.toggle()
        }
    }

    private func openMenu() {
        controller.hardwareChanged()
        let menu = NSMenu()
        menu.addItem(withTitle: controller.state.title, action: nil, keyEquivalent: "")
        menu.addItem(withTitle: shortcutStatus, action: nil, keyEquivalent: "")
        menu.addItem(.separator())
        menu.addItem(
            withTitle: "Quit Hushbar", action: #selector(NSApplication.terminate), keyEquivalent: "q")

        // A permanently assigned menu would also open on left click.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }
}

extension MicrophoneState {
    fileprivate var symbolName: String {
        switch self {
        case .active: "mic.fill"
        case .muted: "mic.slash.fill"
        case .unavailable: "exclamationmark.triangle.fill"
        }
    }

    fileprivate var title: String {
        switch self {
        case .active: "Microphone is active"
        case .muted: "Microphone is muted"
        case .unavailable(.noInputDevice): "No microphone found"
        case .unavailable(.muteNotSupported): "This microphone cannot be muted"
        case .unavailable(.changeNotApplied): "The microphone ignored the change"
        case .unavailable(.hardwareError(let code)): "Microphone error (\(code))"
        }
    }
}
