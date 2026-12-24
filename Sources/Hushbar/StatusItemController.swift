import AppKit
import HushbarCore

/// The menu bar icon: left click toggles, right click or Control-click opens the menu.
@MainActor
final class StatusItemController: NSObject {
    /// Shown in the menu, so that a failed registration is visible.
    var shortcutStatus = ""

    private let controller: MicrophoneController
    private let preferences: Preferences
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    init(controller: MicrophoneController, preferences: Preferences) {
        self.controller = controller
        self.preferences = preferences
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

        // A permanently assigned menu would also open on left click.
        statusItem.menu = makeMenu()
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    // MARK: - Menu

    private func makeMenu() -> NSMenu {
        let menu = NSMenu()
        menu.addItem(withTitle: controller.state.title, action: nil, keyEquivalent: "")
        menu.addItem(withTitle: shortcutStatus, action: nil, keyEquivalent: "")
        menu.addItem(.separator())

        // In a submenu, so that it does not look like a control for the current state.
        let initialStateItem = NSMenuItem(title: "When Hushbar Starts", action: nil, keyEquivalent: "")
        initialStateItem.submenu = makeInitialStateMenu()
        menu.addItem(initialStateItem)

        if LoginItem.needsApproval {
            menu.addItem(makeItem("Allow Launch at Login…", #selector(allowLaunchAtLogin)))
        } else {
            let item = makeItem("Launch at Login", #selector(toggleLaunchAtLogin))
            item.state = LoginItem.isEnabled ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())

        menu.addItem(
            withTitle: "Quit Hushbar", action: #selector(NSApplication.terminate), keyEquivalent: "q")
        return menu
    }

    private func makeInitialStateMenu() -> NSMenu {
        let menu = NSMenu()
        for initialState in InitialState.allCases {
            let item = makeItem(initialState.title, #selector(chooseInitialState))
            item.representedObject = initialState
            item.state = initialState == preferences.initialState ? .on : .off
            menu.addItem(item)
        }
        return menu
    }

    private func makeItem(_ title: String, _ action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    @objc private func chooseInitialState(_ item: NSMenuItem) {
        guard let initialState = item.representedObject as? InitialState else { return }
        preferences.initialState = initialState
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            try LoginItem.setEnabled(!LoginItem.isEnabled)
        } catch {
            log.error("Cannot change launch at login: \(error)")
            // Registering an app the user turned off fails, and is fixed in System Settings.
            if LoginItem.needsApproval {
                LoginItem.openSystemSettings()
            } else {
                NSApp.activate()
                NSAlert(error: error).runModal()
            }
        }
    }

    @objc private func allowLaunchAtLogin() {
        LoginItem.openSystemSettings()
    }
}

extension InitialState {
    fileprivate var title: String {
        switch self {
        case .active: "Start Active"
        case .muted: "Start Muted"
        }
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
