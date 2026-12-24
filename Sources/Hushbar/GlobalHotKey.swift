import Carbon.HIToolbox

/// A system-wide shortcut that needs no Accessibility or Input Monitoring permission.
///
/// Keep the instance for the lifetime of the app: Carbon holds an unretained pointer to it.
@MainActor
final class GlobalHotKey {
    private let action: () -> Void
    private var isDown = false

    init(action: @escaping () -> Void) {
        self.action = action
    }

    /// Returns `noErr` on success.
    func register(_ shortcut: Shortcut) -> OSStatus {
        let eventTypes = [kEventHotKeyPressed, kEventHotKeyReleased].map {
            EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32($0))
        }
        let context = Unmanaged.passUnretained(self).toOpaque()
        let status = InstallEventHandler(
            GetApplicationEventTarget(), hotKeyHandler, eventTypes.count, eventTypes, context, nil)
        guard status == noErr else { return status }

        var reference: EventHotKeyRef?
        let id = EventHotKeyID(signature: 0x4855_5348, id: 1)  // "HUSH"
        // Without the exclusive option, a conflict with another app is never reported.
        return RegisterEventHotKey(
            shortcut.keyCode, shortcut.modifiers, id, GetApplicationEventTarget(),
            OptionBits(kEventHotKeyExclusive), &reference)
    }

    /// Runs the action once per key press, even if the keys are held down.
    fileprivate func handle(eventKind: UInt32) {
        let pressed = eventKind == UInt32(kEventHotKeyPressed)
        if pressed && !isDown { action() }
        isDown = pressed
    }
}

private func hotKeyHandler(
    _: EventHandlerCallRef?, event: EventRef?, context: UnsafeMutableRawPointer?
) -> OSStatus {
    guard let event, let context else { return OSStatus(eventNotHandledErr) }
    let kind = GetEventKind(event)
    let hotKey = Unmanaged<GlobalHotKey>.fromOpaque(context).takeUnretainedValue()
    // Carbon delivers application events on the main thread.
    MainActor.assumeIsolated { hotKey.handle(eventKind: kind) }
    return noErr
}
