import Foundation

/// Capabilities are advertised rather than assumed by the workbench UI.
/// A plugin should only claim a capability that it actually implements.
public enum WorkbenchCapability: String, CaseIterable, Codable, Hashable, Sendable {
    case analysis
    case execution
    case interruption
    case breakpoints
    case stepping
    case variableInspection
    case callStack
    case standardInput
}

public struct WorkbenchPluginDescriptor: Hashable, Sendable {
    public var id: String
    public var displayName: String
    public var languageName: String
    public var fileExtensions: [String]
    public var capabilities: Set<WorkbenchCapability>

    public init(
        id: String,
        displayName: String,
        languageName: String,
        fileExtensions: [String] = [],
        capabilities: Set<WorkbenchCapability>
    ) {
        self.id = id
        self.displayName = displayName
        self.languageName = languageName
        self.fileExtensions = fileExtensions
        self.capabilities = capabilities
    }
}

/// A source position uses one-based lines and columns for display and debugger
/// interoperability. Zero represents an unknown position.
public struct WorkbenchSourcePosition: Hashable, Sendable {
    public var line: Int
    public var column: Int

    public init(line: Int, column: Int = 1) {
        self.line = line
        self.column = column
    }

    public static let unknown = WorkbenchSourcePosition(line: 0, column: 0)
}

public enum WorkbenchDiagnosticSeverity: String, Hashable, Sendable {
    case note
    case warning
    case error
}

public struct WorkbenchDiagnostic: Identifiable, Hashable, Sendable {
    public var id: String
    public var severity: WorkbenchDiagnosticSeverity
    public var message: String
    public var source: WorkbenchSourcePosition

    public init(
        id: String? = nil,
        severity: WorkbenchDiagnosticSeverity,
        message: String,
        source: WorkbenchSourcePosition = .unknown
    ) {
        self.id = id ?? "\(severity.rawValue):\(source.line):\(source.column):\(message)"
        self.severity = severity
        self.message = message
        self.source = source
    }
}

public enum WorkbenchSymbolKind: String, Hashable, Sendable {
    case program
    case function
    case subroutine
    case variable
    case unknown
}

public struct WorkbenchSymbol: Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var kind: WorkbenchSymbolKind
    public var parameters: [String]
    public var source: WorkbenchSourcePosition

    public init(
        id: String? = nil,
        name: String,
        kind: WorkbenchSymbolKind,
        parameters: [String] = [],
        source: WorkbenchSourcePosition = .unknown
    ) {
        self.id = id ?? "\(kind.rawValue):\(name):\(source.line)"
        self.name = name
        self.kind = kind
        self.parameters = parameters
        self.source = source
    }
}

public enum WorkbenchValue: Equatable, Hashable, Sendable, CustomStringConvertible {
    case number(Double)
    case text(String)
    case boolean(Bool)
    case void

    public var description: String {
        switch self {
        case .number(let value):
            if value.isFinite, value.rounded() == value {
                return String(format: "%.0f", value)
            }
            return String(value)
        case .text(let value):
            return value
        case .boolean(let value):
            return value ? "true" : "false"
        case .void:
            return "void"
        }
    }
}

public enum WorkbenchRuntimeEventKind: String, Hashable, Sendable {
    case runStarted
    case moduleEntered
    case statementWillExecute
    case variableChanged
    case output
    case moduleExited
    case runFinished
    case runStopped
    case failure
}

/// One language-neutral observation emitted during a run. Richer runtimes can
/// add their own payload elsewhere while preserving this common debugger feed.
public struct WorkbenchRuntimeEvent: Identifiable, Hashable, Sendable {
    public var id: Int
    public var kind: WorkbenchRuntimeEventKind
    public var message: String
    public var source: WorkbenchSourcePosition
    public var module: String?

    public init(
        id: Int,
        kind: WorkbenchRuntimeEventKind,
        message: String,
        source: WorkbenchSourcePosition = .unknown,
        module: String? = nil
    ) {
        self.id = id
        self.kind = kind
        self.message = message
        self.source = source
        self.module = module
    }
}

public struct WorkbenchAnalysis: Sendable {
    public var symbols: [WorkbenchSymbol]
    public var diagnostics: [WorkbenchDiagnostic]

    public init(
        symbols: [WorkbenchSymbol] = [],
        diagnostics: [WorkbenchDiagnostic] = []
    ) {
        self.symbols = symbols
        self.diagnostics = diagnostics
    }
}

/// A breakpoint is data owned by a debugger or host, not behavior embedded in
/// the editor. Plugins decide which kinds they understand.
public enum WorkbenchBreakpointKind: String, Hashable, Sendable {
    case sourceLine
    case symbol
    case data
    case operation
}

public struct WorkbenchBreakpoint: Identifiable, Hashable, Sendable {
    public var id: String
    public var kind: WorkbenchBreakpointKind
    public var value: String
    public var isEnabled: Bool

    public init(
        id: String? = nil,
        kind: WorkbenchBreakpointKind,
        value: String,
        isEnabled: Bool = true
    ) {
        self.id = id ?? "\(kind.rawValue):\(value)"
        self.kind = kind
        self.value = value
        self.isEnabled = isEnabled
    }

    public static func sourceLine(_ line: Int) -> WorkbenchBreakpoint {
        WorkbenchBreakpoint(kind: .sourceLine, value: String(line))
    }
}

public struct WorkbenchRunRequest: Sendable {
    public var source: String
    public var sourceName: String
    public var entryPoint: String?
    public var breakpoints: [WorkbenchBreakpoint]

    public init(
        source: String,
        sourceName: String = "Untitled",
        entryPoint: String? = nil,
        breakpoints: [WorkbenchBreakpoint] = []
    ) {
        self.source = source
        self.sourceName = sourceName
        self.entryPoint = entryPoint
        self.breakpoints = breakpoints
    }
}

public enum WorkbenchRunStatus: String, Hashable, Sendable {
    case completed
    case stopped
    case failed
}

public struct WorkbenchRunResult: Sendable {
    public var status: WorkbenchRunStatus
    public var transcript: String
    public var diagnostics: [WorkbenchDiagnostic]
    public var events: [WorkbenchRuntimeEvent]
    public var symbols: [WorkbenchSymbol]
    public var variables: [String: WorkbenchValue]

    public init(
        status: WorkbenchRunStatus,
        transcript: String = "",
        diagnostics: [WorkbenchDiagnostic] = [],
        events: [WorkbenchRuntimeEvent] = [],
        symbols: [WorkbenchSymbol] = [],
        variables: [String: WorkbenchValue] = [:]
    ) {
        self.status = status
        self.transcript = transcript
        self.diagnostics = diagnostics
        self.events = events
        self.symbols = symbols
        self.variables = variables
    }
}

/// The deliberately small extension point between a language/runtime and the
/// reusable workbench. A plugin owns parsing, evaluation, cancellation checks,
/// value conversion, and any license-heavy dependencies.
public protocol LanguageWorkbenchPlugin: Sendable {
    var descriptor: WorkbenchPluginDescriptor { get }
    func analyze(source: String) async -> WorkbenchAnalysis
    func run(_ request: WorkbenchRunRequest) async -> WorkbenchRunResult
}

/// Stable type erasure keeps the SwiftUI package independent of every concrete
/// language plugin and avoids making the model generic.
public struct AnyLanguageWorkbenchPlugin: LanguageWorkbenchPlugin, Sendable {
    public let descriptor: WorkbenchPluginDescriptor

    private let analyzeBody: @Sendable (String) async -> WorkbenchAnalysis
    private let runBody: @Sendable (WorkbenchRunRequest) async -> WorkbenchRunResult

    public init<Plugin: LanguageWorkbenchPlugin>(_ plugin: Plugin) {
        descriptor = plugin.descriptor
        analyzeBody = { source in await plugin.analyze(source: source) }
        runBody = { request in await plugin.run(request) }
    }

    public func analyze(source: String) async -> WorkbenchAnalysis {
        await analyzeBody(source)
    }

    public func run(_ request: WorkbenchRunRequest) async -> WorkbenchRunResult {
        await runBody(request)
    }
}

/// Host applications explicitly compose the plugins they ship. This avoids
/// filesystem bundle discovery, global registries, and accidental runtime
/// loading while still allowing one workbench to host several languages.
public struct LanguageWorkbenchPluginRegistry: Sendable {
    private var plugins: [String: AnyLanguageWorkbenchPlugin] = [:]

    public init() {}

    public var descriptors: [WorkbenchPluginDescriptor] {
        plugins.values.map(\.descriptor).sorted { $0.displayName < $1.displayName }
    }

    public mutating func register(_ plugin: some LanguageWorkbenchPlugin) {
        let erased = AnyLanguageWorkbenchPlugin(plugin)
        plugins[erased.descriptor.id] = erased
    }

    public func plugin(id: String) -> AnyLanguageWorkbenchPlugin? {
        plugins[id]
    }
}
