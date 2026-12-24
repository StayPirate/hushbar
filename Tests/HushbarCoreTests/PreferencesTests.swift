import Foundation
import Testing

@testable import HushbarCore

@MainActor
struct PreferencesTests {
    @Test func survivesARestart() throws {
        let suiteName = "HushbarTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        #expect(Preferences(defaults: defaults).initialState == .active)
        #expect(Preferences(defaults: defaults).mutedDevices.isEmpty)

        let preferences = Preferences(defaults: defaults)
        preferences.initialState = .muted
        preferences.mutedDevices = ["usb": [0.7, 0.27450982], "builtin": []]

        let reloaded = Preferences(defaults: defaults)
        #expect(reloaded.initialState == .muted)
        #expect(reloaded.mutedDevices == ["usb": [0.7, 0.27450982], "builtin": []])
    }
}
