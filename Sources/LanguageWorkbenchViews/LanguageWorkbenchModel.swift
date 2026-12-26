import Foundation
import LanguageWorkbenchCore
import SwiftUI

@MainActor
public final class LanguageWorkbenchModel: ObservableObject {
    public let plugin: AnyLanguageWorkbenchPlugin
    public let initialSource: String

    @Published public var source: String
    @Published public var sourceName: String
    @Published public var entryPoint: String
    @Published public private(set) var transcript = ""
    @Published public private(set) var diagnostics: [WorkbenchDiagnostic] = []
    @Published public private(set) var events: [WorkbenchRuntimeEvent] = []
    @Published public private(set) var symbols: [WorkbenchSymbol] = []
    @Published public private(set) var variables: [String: WorkbenchValue] = [:]
    @Published public private(set) var isRunning = false
    @Published public private(set) var status = "Ready"
    @Published public var breakpoints: [WorkbenchBreakpoint] = []

    private var operation: Task<Void, Never>?

    public init(
        plugin: some LanguageWorkbenchPlugin,
        source: String,
        sourceName: String = "Untitled",
        entryPoint: String = ""
    ) {
        self.plugin = AnyLanguageWorkbenchPlugin(plugin)
        initialSource = source
        self.source = source
        self.sourceName = sourceName
        self.entryPoint = entryPoint
    }

    public var lineCount: Int {
        max(1, source.reduce(into: 1) { count, character in
            if character == "\n" { count += 1 }
        })
    }

    public func analyze() {
        operation?.cancel()
        let source = source
        let plugin = plugin
        status = "Analyzing"

        operation = Task {
            let result = await plugin.analyze(source: source)
            guard !Task.isCancelled else { return }
            symbols = result.symbols
            diagnostics = result.diagnostics
            status = result.diagnostics.contains(where: { $0.severity == .error })
                ? "Analysis failed"
                : "Ready"
        }
    }

    public func run() {
        operation?.cancel()
        let request = WorkbenchRunRequest(
            source: source,
            sourceName: sourceName,
            entryPoint: entryPoint.isEmpty ? nil : entryPoint,
            breakpoints: breakpoints
        )
        let plugin = plugin
        isRunning = true
        status = "Running"
        transcript = ""
        diagnostics = []
        events = []
        variables = [:]

        operation = Task {
            let result = await plugin.run(request)
            guard !Task.isCancelled else { return }
            transcript = result.transcript
            diagnostics = result.diagnostics
            events = result.events
            symbols = result.symbols
            variables = result.variables
            isRunning = false
            status = switch result.status {
            case .completed: "Completed"
            case .stopped: "Stopped"
            case .failed: "Failed"
            }
        }
    }

    public func stop() {
        operation?.cancel()
        operation = nil
        isRunning = false
        status = "Stopped"
    }

    public func clearOutput() {
        transcript = ""
        diagnostics = []
        events = []
        variables = [:]
        status = "Ready"
    }

    public func reset() {
        stop()
        source = initialSource
        entryPoint = ""
        breakpoints = []
        symbols = []
        clearOutput()
    }

    public func toggleBreakpoint(line: Int) {
        guard line > 0 else { return }
        let breakpoint = WorkbenchBreakpoint.sourceLine(line)
        if let index = breakpoints.firstIndex(where: { $0.id == breakpoint.id }) {
            breakpoints.remove(at: index)
        } else {
            breakpoints.append(breakpoint)
        }
    }
}
