import Foundation

@main struct PreviewChecks {
    @MainActor static func main() {
        let suite = "SDKShiftPreview.tests." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let system = ReleaseTag(major: 27, minor: 3, patch: 1)
        let workspace = ShiftWorkspace(defaults: defaults, systemSDK: system)
        let original = workspace.apps
        let older = original[0]
        let low = ReleaseTag.presets[0], high = ReleaseTag.presets[1]
        assert(workspace.defaultSDK == system && !workspace.hasChanges)
        assert(ReleaseTag.parse("27.0.0") == low && ReleaseTag.parse("27.2") == high)
        assert(ReleaseTag.parse("27..1") == nil && ReleaseTag.parse("-1.1") == nil)
        workspace.selectedPreset = low
        workspace.queue(workspace.defaultSDK, for: older)
        workspace.selectedPreset = high
        assert(workspace.pending[older.id] == low)
        assert(ShiftWorkspace(defaults: defaults).defaultSDK == high)
        workspace.remove(older)
        assert(workspace.pending.isEmpty)
        workspace.queue(system, for: older)
        workspace.queue(high, for: nil)
        assert(workspace.pending.count == original.count - 1)
        assert(workspace.queuedApps.allSatisfy { $0.version != high && workspace.pending[$0.id] == high })
        assert(workspace.apps == original)
        workspace.simulate()
        assert(workspace.pending.isEmpty && workspace.apps.allSatisfy { $0.version == high })
        assert(ShiftWorkspace(defaults: defaults).apps == original)
        workspace.reset()
        assert(!workspace.hasChanges && workspace.defaultSDK == high)
        workspace.selectedPreset = nil
        assert(ShiftWorkspace(defaults: defaults, systemSDK: system).defaultSDK == system)
        print("PASS — SDK presets, persistence, custom input, queue, batch, simulation and reset")
    }
}
