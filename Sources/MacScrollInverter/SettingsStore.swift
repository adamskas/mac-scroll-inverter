import Foundation
import MacScrollInverterCore

final class SettingsStore {
    private enum Key {
        static let isEnabled = "dev.skasu.MacScrollInverter.isEnabled"
        static let invertVertical = "dev.skasu.MacScrollInverter.invertVertical"
        static let invertHorizontal = "dev.skasu.MacScrollInverter.invertHorizontal"
        static let includeSmoothScrollMice = "dev.skasu.MacScrollInverter.includeSmoothScrollMice"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let initial = ScrollSettings()
        defaults.register(defaults: [
            Key.isEnabled: initial.isEnabled,
            Key.invertVertical: initial.invertVertical,
            Key.invertHorizontal: initial.invertHorizontal,
            Key.includeSmoothScrollMice: initial.includeSmoothScrollMice
        ])
    }

    func load() -> ScrollSettings {
        ScrollSettings(
            isEnabled: defaults.bool(forKey: Key.isEnabled),
            invertVertical: defaults.bool(forKey: Key.invertVertical),
            invertHorizontal: defaults.bool(forKey: Key.invertHorizontal),
            includeSmoothScrollMice: defaults.bool(forKey: Key.includeSmoothScrollMice)
        )
    }

    func save(_ settings: ScrollSettings) {
        defaults.set(settings.isEnabled, forKey: Key.isEnabled)
        defaults.set(settings.invertVertical, forKey: Key.invertVertical)
        defaults.set(settings.invertHorizontal, forKey: Key.invertHorizontal)
        defaults.set(settings.includeSmoothScrollMice, forKey: Key.includeSmoothScrollMice)
    }
}
