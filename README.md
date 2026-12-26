# LanguageWorkbench

LanguageWorkbench is a language-neutral plugin boundary and reusable SwiftUI
workbench for small interpreters, mathematical runtimes, and debuggable
intermediate representations.

It deliberately does not launch Terminal and does not require a language engine.
An importing application provides a `LanguageWorkbenchPlugin`; the workbench
provides editing, analysis/run controls, an outline, captured output,
diagnostics, runtime events, and variable inspection.

```text
language or IR package
        │ implements LanguageWorkbenchPlugin
        ▼
LanguageWorkbenchCore
        │ neutral requests, results, events, capabilities
        ▼
LanguageWorkbenchViews
        │ SwiftUI editor / console / inspector
        ▼
host application
```

## Products

- `LanguageWorkbenchCore` has no UI or language dependency.
- `LanguageWorkbenchViews` provides the in-app SwiftUI surface.

Runtime plugins advertise capabilities. The UI must not imply that a runtime
supports breakpoints, stepping, input, or variable inspection until that plugin
actually implements them.

The initial integration is `DiffLangWorkbenchPlugin` in the sibling
DiffLangSwift repository. Scheme, Lisp, and other engines can
provide independent adapters without entering this package.

## Build and test

```bash
swift build
swift test -Xswiftc -warnings-as-errors
```

## License

MIT. See [LICENSE](LICENSE).
