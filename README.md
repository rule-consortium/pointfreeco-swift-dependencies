# pointfreeco-swift-dependencies

The API of Point-Free's [swift-dependencies](https://github.com/pointfreeco/swift-dependencies) 1.17.2, over rule.codes' [dependency](https://github.com/rule-codes/dependency). This package and the rule.codes packages it links are under AGPL 3.0 only (`LICENSE.md`); a commercial licence is sold at https://rule.codes.

Code that is written against Point-Free's library builds against this one by changing the package it names. The modules are still `Dependencies`, `DependenciesMacros` and `DependenciesTestSupport`, and Point-Free's own tests of `Dependencies` pass against it.

| Point-Free's name | What gives it here |
|---|---|
| The values in scope: `DependencyValues._current`, and what `withDependencies`, `withEscapedDependencies` and `@Dependency` bind for an operation | `Dependency.Scope` of rule.codes' dependency. There is one scope. rule.codes code inside a `withDependencies` reads the same mode and the same root. Point-Free-style code inside `Dependency.Scope.with(mode:)`, or under the `.dependencies` trait of `Dependency Test Support`, reads that mode as its context and keeps its defaults in that root |
| `DependencyValues`: the overrides, `merging`, the context a scope sets | A `Dependency.Values`, which the struct wraps. The context that was set is its mode, read back with `Dependency.Scope.chosen` |
| A default value, made once and kept; a value set by `prepareDependencies`; whether a dependency was read; `resetCache()` | A `Dependency.Context.Root`, its `keeps(_:mode:)` and its `clear()`. There is one root for each Swift Testing test and one for XCTest, emptied when a test case starts |
| The context without a scope: test values in a test, preview values in a preview | `Dependency.Context.detect()` of rule.codes' [environment](https://github.com/rule-codes/environment) |
| `continuousClock`, `suspendingClock`, `mainQueue`, `mainRunLoop` | Point-Free's keys over the forks [pointfreeco-swift-clocks](https://github.com/rule-forks/pointfreeco-swift-clocks) and [pointfreeco-combine-schedulers](https://github.com/rule-forks/pointfreeco-combine-schedulers) |
| `DependencyKey`, `TestDependencyKey`, `DependencyContext`, `@Dependency`, `withDependencies(from:)`, the issues the library reports | Point-Free's code. A Point-Free key is not a `Dependency.Key`: its default `testValue` reports an issue, a key without a live value is served in a live context with an issue where dependency stops the program, and the key type need not be `Sendable` |
| The rule that a dependency is prepared once and not after it was read | Point-Free's code, with a table of which preparation set a dependency: a root of dependency takes the latest prepared value |
| The built-in values (`date`, `uuid`, `withRandomNumberGenerator`, `locale`, `timeZone`, `calendar`, `urlSession`, `notificationCenter`, `openURL`, `assert`, `assertionFailure`, `precondition`, `fireAndForget`, `context`) | Point-Free's code: rule.codes keeps its keys beside their types, not in dependency ([rule-codes/Issues#162](https://github.com/rule-codes/Issues/issues/162)). `calendar` is Point-Free's key, not `Dependency.Values.calendar` of dependency, which is not a Point-Free key |
| The SwiftUI parts (`Dependency` as a `DynamicProperty`, `EnvironmentValues.dependencies`, `dependency(_:_:)` on `View` and `Scene`, the preview traits), the deprecated names, the XCTest observer | Point-Free's code |
| `DependenciesMacros`: `@DependencyClient`, `@DependencyEndpoint`, `@DependencyEntry` | Point-Free's code, over [swift-syntax](https://github.com/swiftlang/swift-syntax) |
| `DependenciesTestSupport`: `.dependency(_:_:)`, `.dependency(_:)`, `.dependencies`, `.dependencies { }`, `@Dependency(_:as:)` | Point-Free's code |
| `SWIFT_DEPENDENCIES_CONTEXT` | Point-Free's code |

```swift
.package(url: "https://github.com/rule-forks/pointfreeco-swift-dependencies", branch: "main")

.product(name: "Dependencies", package: "pointfreeco-swift-dependencies")
```

Name the branch `main`: there are no version tags until rule.codes' packages have theirs. It needs Swift 6.4 and macOS, iOS, tvOS, watchOS or visionOS 27; it was built and tested on macOS only. The traits are Point-Free's: `Clocks`, `CombineSchedulers`, `Foundation` and `FoundationNetworking`, all on by default.

No rule.codes package depends on this one.

## What differs from Point-Free's package

- `DependencyValues.$_current` does not exist. Point-Free's `_current` is a `@TaskLocal`, so its `$_current` is a `TaskLocal` that binds a scope of its own. Here the scope is `Dependency.Scope`, and `_current` is a computed property. Use `withDependencies { $0 = values } operation: { }` where Point-Free's code calls `DependencyValues.$_current.withValue(values) { }`. Swift does not take a property wrapper on a static property here, and only a macro can declare a name that starts with `$`.
- A file that imports both `Dependencies` and rule.codes' `Dependency` finds the names `Dependency` and `withDependencies` ambiguous. `Dependencies` does not re-export `Dependency`.
- A context that `prepareDependencies` sets is not the mode that rule.codes code reads: it is a prepared value of Point-Free's key. A context that `withDependencies` sets is.
- `@_spi(Internals)`: `cachedValues.cached` holds which preparation set a dependency, not the values; the values are in the roots. Emptying `cached` by hand does not empty the roots; `resetCache()` does.
- The floor is that of rule.codes: Swift 6.4 and macOS, iOS, tvOS, watchOS and visionOS 27. Point-Free's 1.17.2 also asks for Swift 6.4, with macOS 12, iOS 15, tvOS 15 and watchOS 9. Linux, Windows, Android and WebAssembly are not checked.
- The test target `DependenciesMacrosPluginTests` is not built: it needs forks of swift-macro-testing and swift-snapshot-testing, which do not exist yet.

## License

The names, documentation and the code marked above as Point-Free's are Point-Free's, under the MIT licence in `LICENSE`. This package's own code is under AGPL 3.0 only, in `LICENSE.md`.
