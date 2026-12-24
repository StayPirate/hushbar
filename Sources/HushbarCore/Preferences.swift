import Foundation

public enum InitialState: String, CaseIterable, Sendable {
    case active
    case muted
}

/// The part of `UserDefaults` the app needs, so that tests can keep values in memory.
public protocol PreferencesStorage: AnyObject {
    func object(forKey key: String) -> Any?
    func set(_ value: Any?, forKey key: String)
}

extension UserDefaults: PreferencesStorage {}

/// Settings and recovery data that survive a restart.
@MainActor
public final class Preferences {
    private let storage: any PreferencesStorage

    public init(storage: any PreferencesStorage) {
        self.storage = storage
    }

    /// The state to apply when the app starts.
    public var initialState: InitialState {
        get { (storage.object(forKey: "initialState") as? String).flatMap(InitialState.init) ?? .active }
        set { storage.set(newValue.rawValue, forKey: "initialState") }
    }

    /// The devices muted by the app, by UID, with the volumes to restore.
    ///
    /// The volumes are empty when the mute control was used. Saving this on disk makes it
    /// possible to restore a device after a crash or when it is connected again.
    var mutedDevices: [String: [Float]] {
        get { storage.object(forKey: "mutedDevices") as? [String: [Float]] ?? [:] }
        set { storage.set(newValue, forKey: "mutedDevices") }
    }
}
