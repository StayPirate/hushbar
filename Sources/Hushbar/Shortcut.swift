import Carbon.HIToolbox

struct Shortcut {
    let keyCode: UInt32
    /// Carbon modifiers, such as `cmdKey | optionKey`.
    let modifiers: UInt32
    let label: String

    /// The only place that defines the shortcut.
    ///
    /// With the default keyboard settings, Fn + F5 sends a standard F5 without modifiers.
    static let toggleMute = Shortcut(keyCode: UInt32(kVK_F5), modifiers: 0, label: "Fn + F5")
}
