import Foundation
import Observation

struct DemoApp: Identifiable, Equatable {
    let id: String
    let title: String
    let icon: String
    var version: ReleaseTag
}

/// A self-contained simulator. Only the SDK preference persists across launches.
@MainActor @Observable
final class ShiftWorkspace {
    private static let presetKey = "preview.sdkPreset"
    private static let samples = [
        DemoApp(id: "notes", title: "Paper Kite", icon: "paperplane.fill", version: .init(major: 26, minor: 4, patch: 0)),
        DemoApp(id: "photos", title: "Blue Hour", icon: "photo.fill", version: .init(major: 27, minor: 0, patch: 0)),
        DemoApp(id: "books", title: "Page Turn", icon: "book.fill", version: .init(major: 27, minor: 1, patch: 0)),
        DemoApp(id: "maps", title: "Trail Atlas", icon: "map.fill", version: .init(major: 27, minor: 2, patch: 0)),
        DemoApp(id: "weather", title: "Nimbus", icon: "cloud.sun.fill", version: .init(major: 27, minor: 2, patch: 1))
    ]

    private let storage: UserDefaults
    let systemSDK: ReleaseTag
    var selectedPreset: ReleaseTag? {
        didSet { storage.set(selectedPreset?.description, forKey: Self.presetKey) }
    }
    var defaultSDK: ReleaseTag { selectedPreset ?? systemSDK }
    private(set) var apps: [DemoApp] = ShiftWorkspace.samples
    private(set) var pending: [String: ReleaseTag] = [:]
    var queuedApps: [DemoApp] { apps.filter { pending[$0.id] != nil } }
    var hasChanges: Bool { !pending.isEmpty || apps != Self.samples }

    init(defaults: UserDefaults = .standard, systemSDK: ReleaseTag = .destination) {
        self.systemSDK = systemSDK
        storage = defaults
        let saved = defaults.string(forKey: Self.presetKey)
        selectedPreset = ReleaseTag.presets.first { $0.description == saved }
    }

    func queue(_ target: ReleaseTag, for app: DemoApp?) {
        guard target.isValid else { return }
        if let app {
            guard let current = apps.first(where: { $0.id == app.id }) else { return }
            pending[app.id] = current.version == target ? nil : target
        } else {
            pending = Dictionary(uniqueKeysWithValues: apps.filter { $0.version != target }.map { ($0.id, target) })
        }
    }

    func remove(_ app: DemoApp) { pending.removeValue(forKey: app.id) }

    func simulate() {
        for index in apps.indices {
            if let version = pending[apps[index].id] { apps[index].version = version }
        }
        pending.removeAll()
    }

    func reset() {
        apps = Self.samples
        pending.removeAll()
    }
}
