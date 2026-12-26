import LanguageWorkbenchCore
import Testing

@Suite
struct LanguageWorkbenchCoreTests {
    @Test func typeErasurePreservesPluginBehavior() async {
        let plugin = AnyLanguageWorkbenchPlugin(FakePlugin())

        let analysis = await plugin.analyze(source: "program demo")
        let result = await plugin.run(WorkbenchRunRequest(source: "program demo"))

        #expect(plugin.descriptor.id == "test.fake")
        #expect(analysis.symbols.map(\.name) == ["demo"])
        #expect(result.status == .completed)
        #expect(result.transcript == "ok\n")
    }

    @Test func valuesHaveStableHumanReadableDescriptions() {
        #expect(WorkbenchValue.number(12).description == "12")
        #expect(WorkbenchValue.number(1.25).description == "1.25")
        #expect(WorkbenchValue.boolean(true).description == "true")
        #expect(WorkbenchValue.void.description == "void")
    }

    @Test func registryComposesPluginsWithoutGlobalDiscovery() {
        var registry = LanguageWorkbenchPluginRegistry()
        registry.register(FakePlugin())

        #expect(registry.descriptors.map(\.id) == ["test.fake"])
        #expect(registry.plugin(id: "test.fake")?.descriptor.languageName == "Fake")
    }
}

private struct FakePlugin: LanguageWorkbenchPlugin {
    let descriptor = WorkbenchPluginDescriptor(
        id: "test.fake",
        displayName: "Fake",
        languageName: "Fake",
        capabilities: [.analysis, .execution]
    )

    func analyze(source: String) async -> WorkbenchAnalysis {
        WorkbenchAnalysis(symbols: [
            WorkbenchSymbol(name: "demo", kind: .program)
        ])
    }

    func run(_ request: WorkbenchRunRequest) async -> WorkbenchRunResult {
        WorkbenchRunResult(status: .completed, transcript: "ok\n")
    }
}
