import SwiftUI

@main struct SDKShiftPreview: App {
    @State private var workspace = ShiftWorkspace()
    @AppStorage("preview.language") private var language = Bundle.main.preferredLocalizations.first ?? "en"

    var body: some Scene {
        WindowGroup {
            PreviewLibrary(language: $language)
                .environment(workspace)
                .environment(\.locale, Locale(identifier: language))
                .tint(.teal)
        }
    }
}

private struct EditorRoute: Identifiable {
    let app: DemoApp?
    var id: String { app?.id ?? "all" }
}

private struct PreviewLibrary: View {
    @Environment(ShiftWorkspace.self) private var workspace
    @Binding var language: String
    @State private var editor: EditorRoute?
    @State private var belowDefault = false
    @State private var reviewing = false
    private let languages = [
        ("en", "English"), ("zh-Hans", "简体中文"), ("zh-Hant", "繁體中文"),
        ("ja", "日本語"), ("ko", "한국어"), ("es", "Español"),
        ("fr", "Français"), ("de", "Deutsch"), ("vi", "Tiếng Việt")
    ]
    private var visibleApps: [DemoApp] {
        workspace.apps.filter { !belowDefault || $0.version < workspace.defaultSDK }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Label("Preview only. Changes affect the sample apps below.", systemImage: "info.circle.fill")
                        .font(.subheadline).foregroundStyle(.secondary)
                    DefaultSDKPicker()
                    Button("Set SDK for all apps", systemImage: "square.stack.3d.up") {
                        editor = EditorRoute(app: nil)
                    }
                }

                Section("Sample apps") {
                    Toggle("Only apps below SDK \(workspace.defaultSDK.description)", isOn: $belowDefault)
                        .font(.subheadline)
                    ForEach(visibleApps) { app in
                        Button { editor = EditorRoute(app: app) } label: {
                            appRow(app)
                        }
                        .buttonStyle(.plain)
                        .accessibilityHint("Customize SDK")
                    }
                    if visibleApps.isEmpty { Text("No matching apps").foregroundStyle(.secondary) }
                }

                Section {
                    Picker("App language", selection: $language) {
                        ForEach(languages, id: \.0) { code, name in
                            Text(verbatim: name).tag(code)
                        }
                    }
                    Button("Reset sample apps", systemImage: "arrow.counterclockwise") {
                        workspace.reset()
                        belowDefault = false
                    }
                    .disabled(!workspace.hasChanges && !belowDefault)
                }
            }
            .navigationTitle("SDKShift Preview")
            .safeAreaInset(edge: .bottom) {
                if !workspace.pending.isEmpty {
                    Button { reviewing = true } label: {
                        Label("Pending · \(workspace.pending.count)", systemImage: "checklist")
                            .fontWeight(.semibold).frame(maxWidth: .infinity, minHeight: 36)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding().background(.bar)
                }
            }
            .sheet(item: $editor) { route in
                let queued = route.app.flatMap { workspace.pending[$0.id] }
                let initial = queued ?? workspace.selectedPreset ?? route.app?.version ?? workspace.defaultSDK
                TargetEditor(app: route.app, initial: initial)
            }
            .sheet(isPresented: $reviewing) { QueueReview() }
        }
    }

    private func appRow(_ app: DemoApp) -> some View {
        HStack(spacing: 14) {
            Image(systemName: app.icon)
                .font(.title3).foregroundStyle(.teal)
                .frame(width: 42, height: 42)
                .background(.teal.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))
            VStack(alignment: .leading, spacing: 3) {
                Text(verbatim: app.title).font(.headline)
                if let target = workspace.pending[app.id] {
                    Text(verbatim: "\(app.version) → \(target)").foregroundStyle(.teal)
                } else {
                    Text(verbatim: "SDK \(app.version)").foregroundStyle(.secondary)
                }
            }
            .font(.subheadline.monospacedDigit())
            Spacer()
            Image(systemName: "slider.horizontal.3").foregroundStyle(.secondary)
        }
        .padding(.vertical, 4).contentShape(Rectangle())
    }
}

private struct TargetEditor: View {
    @Environment(ShiftWorkspace.self) private var workspace
    @Environment(\.dismiss) private var dismiss
    let app: DemoApp?
    @State private var input: String
    init(app: DemoApp?, initial: ReleaseTag) {
        self.app = app
        _input = State(initialValue: initial.description)
    }

    private var target: ReleaseTag? { ReleaseTag.parse(input) }
    private var affected: [DemoApp] {
        guard let target else { return [] }
        return (app.map { [$0] } ?? workspace.apps).filter { $0.version != target }
    }

    var body: some View {
        NavigationStack {
            Form {
                if let app {
                    Section {
                        Text(verbatim: app.title).font(.headline)
                        LabeledContent("Current SDK", value: app.version.description)
                    }
                }
                Section("Target SDK") {
                    SDKVersionField(input: $input)
                    if let target {
                        LabeledContent("Target SDK", value: target.description)
                        if affected.isEmpty {
                            Text("This matches the current SDK. No change is needed.").foregroundStyle(.secondary)
                        } else {
                            LabeledContent("Apps to change", value: affected.count.formatted())
                            let lower = affected.filter { $0.version > target }.count
                            if lower > 0 {
                                LabeledContent("Apps to downgrade", value: lower.formatted()).foregroundStyle(.orange)
                            }
                        }
                    } else {
                        Text("Invalid SDK version").foregroundStyle(.red)
                    }
                }
                Section {
                    Button {
                        guard let target else { return }
                        workspace.queue(target, for: app)
                        dismiss()
                    } label: {
                        Text(LocalizedStringKey(app == nil ? "Queue all changes" : "Queue change"))
                            .fontWeight(.semibold)
                    }
                    .disabled(affected.isEmpty)
                } footer: {
                    if app == nil { Text("This replaces the queue and skips matching versions.") }
                }
            }
            .navigationTitle(Text(LocalizedStringKey(app == nil ? "Set SDK for all apps" : "Customize SDK")))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}

private struct QueueReview: View {
    @Environment(ShiftWorkspace.self) private var workspace
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(workspace.queuedApps) { app in
                        if let target = workspace.pending[app.id] {
                            HStack {
                                VStack(alignment: .leading, spacing: 5) {
                                    Text(verbatim: app.title).font(.headline)
                                    Text(verbatim: "\(app.version) → \(target)").monospacedDigit()
                                }
                                Spacer()
                                Button("Remove", systemImage: "minus.circle", role: .destructive) {
                                    workspace.remove(app)
                                    if workspace.pending.isEmpty { dismiss() }
                                }
                                .labelStyle(.iconOnly).buttonStyle(.borderless)
                            }
                        }
                    }
                } footer: {
                    Text("Preview only. Changes affect the sample apps below.")
                }
                Button("Simulate changes", systemImage: "play.fill") {
                    workspace.simulate()
                    dismiss()
                }
                .disabled(workspace.pending.isEmpty)
            }
            .navigationTitle("Pending · \(workspace.pending.count)")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
        }
    }
}
