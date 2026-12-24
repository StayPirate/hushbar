import Foundation
import Testing

@testable import HushbarCore

/// Stores values as property lists, as `UserDefaults` does, but writes nothing to disk.
final class MemoryStorage: PreferencesStorage {
    private var values: [String: Data] = [:]

    func object(forKey key: String) -> Any? {
        values[key].flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) }
    }

    func set(_ value: Any?, forKey key: String) {
        values[key] = value.flatMap {
            try? PropertyListSerialization.data(fromPropertyList: $0, format: .binary, options: 0)
        }
    }
}

@MainActor
struct PreferencesTests {
    @Test func startsWithDefaults() {
        let preferences = Preferences(storage: MemoryStorage())
        #expect(preferences.initialState == .active)
        #expect(preferences.mutedDevices.isEmpty)
    }

    @Test func survivesARestart() {
        let storage = MemoryStorage()
        let preferences = Preferences(storage: storage)
        preferences.initialState = .muted
        preferences.mutedDevices = ["usb": [0.7, 0.27450982], "builtin": []]

        let reloaded = Preferences(storage: storage)
        #expect(reloaded.initialState == .muted)
        #expect(reloaded.mutedDevices == ["usb": [0.7, 0.27450982], "builtin": []])
    }

    @Test func ignoresAnUnknownInitialState() {
        let storage = MemoryStorage()
        storage.set("something else", forKey: "initialState")
        #expect(Preferences(storage: storage).initialState == .active)
    }
}
