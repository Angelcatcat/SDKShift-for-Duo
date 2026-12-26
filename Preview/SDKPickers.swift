import SwiftUI

struct DefaultSDKPicker: View {
    @Environment(ShiftWorkspace.self) private var workspace
    var body: some View {
        @Bindable var workspace = workspace
        Menu {
            Picker("Default SDK", selection: $workspace.selectedPreset) {
                Text("Follow System (\(workspace.systemSDK.description))").tag(nil as ReleaseTag?)
                ForEach(ReleaseTag.presets, id: \.self) { version in
                    Text(verbatim: version.description).tag(Optional(version))
                }
            }
        } label: {
            HStack(spacing: 8) {
                Label("Default SDK", systemImage: "arrow.triangle.swap")
                Text(verbatim: workspace.defaultSDK.description).monospacedDigit().fontWeight(.semibold)
                Image(systemName: "chevron.down").font(.caption2)
            }
            .font(.subheadline)
            .frame(minHeight: 44)
        }
    }
}

struct SDKVersionField: View {
    @Environment(ShiftWorkspace.self) private var workspace
    @Binding var input: String
    @FocusState private var editing: Bool

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { presetButtons }.fixedSize(horizontal: true, vertical: false)
            VStack(alignment: .leading) { presetButtons }
        }
        .buttonStyle(.bordered)
        if !ReleaseTag.presets.contains(workspace.systemSDK) {
            Button("Use \(workspace.systemSDK.description)") { select(workspace.systemSDK) }
        }
        TextField("SDK version", text: $input).keyboardType(.decimalPad)
            .autocorrectionDisabled().textInputAutocapitalization(.never)
            .focused($editing)
        Text("Enter major.minor or major.minor.patch. Major: 1–99; minor and patch: 0–99.")
            .font(.footnote).foregroundStyle(.secondary)
    }

    private var presetButtons: some View {
        ForEach(ReleaseTag.presets, id: \.self) { version in
            let selected = ReleaseTag.parse(input) == version
            Button { select(version) } label: {
                Label(version.description, systemImage: selected ? "checkmark.circle.fill" : "circle")
                    .monospacedDigit()
            }
            .accessibilityAddTraits(selected ? .isSelected : [])
        }
    }

    private func select(_ version: ReleaseTag) {
        editing = false
        input = version.description
    }
}
