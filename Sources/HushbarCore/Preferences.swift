import Foundation

public enum InitialState: String, CaseIterable, Sendable {
    case active
    case muted
}

/// Settings and recovery data that survive a restart.
@MainActor
public final class Preferences {
    private let defaults: UserDefaults

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// The state to apply when the app starts.
    public var initialState: InitialState {
        get { defaults.string(forKey: "initialState").flatMap(InitialState.init) ?? .active }
        set { defaults.set(newValue.rawValue, forKey: "initialState") }
    }

    /// The devices muted by the app, by UID, with the volumes to restore.
    ///
    /// The volumes are empty when the mute control was used. Saving this on disk makes it
    /// possible to restore a device after a crash or when it is connected again.
    var mutedDevices: [String: [Float]] {
        get { defaults.dictionary(forKey: "mutedDevices") as? [String: [Float]] ?? [:] }
        set { defaults.set(newValue, forKey: "mutedDevices") }
    }
}
