import LanguageWorkbenchCore
import SwiftUI

public struct LanguageWorkbenchView: View {
    private enum BottomPane: String, CaseIterable, Identifiable {
        case console = "Console"
        case diagnostics = "Diagnostics"
        case events = "Events"

        var id: String { rawValue }
    }

    @StateObject private var model: LanguageWorkbenchModel
    @State private var bottomPane: BottomPane = .console

    public init(model: @autoclosure @escaping () -> LanguageWorkbenchModel) {
        _model = StateObject(wrappedValue: model())
    }

    public var body: some View {
        VStack(spacing: 0) {
            toolbar
            Divider()

            #if os(macOS)
            VSplitView {
                HSplitView {
                    editor
                        .frame(minWidth: 520)
                    inspector
                        .frame(minWidth: 250, idealWidth: 300, maxWidth: 380)
                }
                .frame(minHeight: 420)
                bottomPanel
                    .frame(minHeight: 170, idealHeight: 230, maxHeight: 320)
            }
            #else
            editor
            bottomPanel.frame(minHeight: 220)
            #endif
        }
        .navigationTitle(model.plugin.descriptor.displayName)
        .onAppear { model.analyze() }
    }

    private var toolbar: some View {
        HStack(spacing: 10) {
            Label(model.plugin.descriptor.displayName, systemImage: "hammer")
                .font(.headline)

            TextField("Entry point", text: $model.entryPoint)
                .textFieldStyle(.roundedBorder)
                .frame(width: 150)
                .help("Leave empty to run the first program module")

            Button("Analyze", systemImage: "magnifyingglass") {
                model.analyze()
            }
            .buttonStyle(.bordered)

            Button("Run", systemImage: "play.fill") {
                model.run()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut("r", modifiers: .command)
            .disabled(model.isRunning || !model.plugin.descriptor.capabilities.contains(.execution))

            Button("Stop", systemImage: "stop.fill") {
                model.stop()
            }
            .buttonStyle(.bordered)
            .disabled(!model.isRunning)

            Spacer()

            Text(model.status)
                .font(.footnote.monospaced())
                .foregroundStyle(model.status == "Failed" ? .red : .secondary)

            Button("Reset", systemImage: "arrow.counterclockwise") {
                model.reset()
            }
            .buttonStyle(.borderless)
        }
        .padding(10)
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(model.sourceName)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(model.lineCount) lines")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 12)
            .frame(height: 34)
            .background(.bar)

            TextEditor(text: $model.source)
                .font(.system(.body, design: .monospaced))
                .autocorrectionDisabled()
                .padding(8)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var inspector: some View {
        List {
            Section("Plugin") {
                LabeledContent("Language", value: model.plugin.descriptor.languageName)
                LabeledContent("Identifier", value: model.plugin.descriptor.id)
                ForEach(
                    model.plugin.descriptor.capabilities.sorted { $0.rawValue < $1.rawValue },
                    id: \.self
                ) { capability in
                    Label(capability.rawValue, systemImage: "checkmark.circle")
                }
            }

            Section("Program outline") {
                if model.symbols.isEmpty {
                    Text("Analyze to discover modules")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(model.symbols) { symbol in
                        VStack(alignment: .leading, spacing: 3) {
                            Label(symbol.name, systemImage: symbolIcon(symbol.kind))
                            if !symbol.parameters.isEmpty {
                                Text("(\(symbol.parameters.joined(separator: ", ")))")
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }

            Section("Variables") {
                if model.variables.isEmpty {
                    Text("No captured variables")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(model.variables.keys.sorted(), id: \.self) { name in
                        LabeledContent(name, value: model.variables[name]?.description ?? "")
                            .font(.system(.caption, design: .monospaced))
                    }
                }
            }

            Section("Breakpoint plan") {
                Text("Breakpoint and stepping commands are part of the neutral contract; this first DiffLang adapter advertises run and interrupt only.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .listStyle(.sidebar)
    }

    private var bottomPanel: some View {
        VStack(spacing: 0) {
            HStack {
                Picker("Output", selection: $bottomPane) {
                    ForEach(BottomPane.allCases) { pane in
                        Text(pane.rawValue).tag(pane)
                    }
                }
                .pickerStyle(.segmented)
                .frame(maxWidth: 420)

                Spacer()

                Button("Clear", systemImage: "trash") {
                    model.clearOutput()
                }
                .buttonStyle(.borderless)
            }
            .padding(.horizontal, 10)
            .frame(height: 38)
            .background(.bar)

            Divider()

            ScrollView {
                switch bottomPane {
                case .console:
                    Text(model.transcript.isEmpty ? "Run the program to see its output." : model.transcript)
                        .foregroundStyle(model.transcript.isEmpty ? .secondary : .primary)
                        .frame(maxWidth: .infinity, alignment: .topLeading)
                        .padding(12)
                        .textSelection(.enabled)

                case .diagnostics:
                    diagnosticList

                case .events:
                    eventList
                }
            }
            .font(.system(.body, design: .monospaced))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        }
    }

    @ViewBuilder
    private var diagnosticList: some View {
        if model.diagnostics.isEmpty {
            Text("No diagnostics.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        } else {
            LazyVStack(alignment: .leading, spacing: 8) {
                ForEach(model.diagnostics) { diagnostic in
                    Label(
                        "\(locationText(diagnostic.source))\(diagnostic.message)",
                        systemImage: diagnostic.severity == .error
                            ? "xmark.octagon.fill"
                            : "exclamationmark.triangle.fill"
                    )
                    .foregroundStyle(diagnostic.severity == .error ? .red : .orange)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
    }

    @ViewBuilder
    private var eventList: some View {
        if model.events.isEmpty {
            Text("No runtime events.")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
        } else {
            LazyVStack(alignment: .leading, spacing: 6) {
                ForEach(model.events) { event in
                    HStack(alignment: .firstTextBaseline, spacing: 10) {
                        Text(String(format: "%04d", event.id))
                            .foregroundStyle(.secondary)
                        Text(event.kind.rawValue)
                            .foregroundStyle(.blue)
                        Text(event.message)
                        Spacer()
                        if event.source.line > 0 {
                            Text("line \(event.source.line)")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
    }

    private func symbolIcon(_ kind: WorkbenchSymbolKind) -> String {
        switch kind {
        case .program: "play.rectangle"
        case .function: "function"
        case .subroutine: "arrow.turn.down.right"
        case .variable: "character.cursor.ibeam"
        case .unknown: "questionmark.square"
        }
    }

    private func locationText(_ position: WorkbenchSourcePosition) -> String {
        position.line > 0 ? "line \(position.line): " : ""
    }
}
