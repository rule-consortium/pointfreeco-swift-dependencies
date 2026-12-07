# pointfreeco-swift-dependencies

The names of Point-Free's [swift-dependencies](https://github.com/pointfreeco/swift-dependencies), over rule.codes' [dependency](https://github.com/rule-codes/dependency).

Code that is written against Point-Free's library can move to rule.codes' stack by changing the package it names. The module is still `Dependencies`. It is a thin layer: one export and four type aliases. Everything works as `Dependency` works.

| Point-Free's name | rule.codes' name |
|---|---|
| `@Dependency(\.value)`, `@Dependency(Key.self)` | the same |
| `withDependencies`, `prepareDependencies`, `withEscapedDependencies` | the same, and `Dependency.Scope.with` |
| `DependencyKey` | `Dependency.Key` |
| `TestDependencyKey` | `Dependency.Key.Test` |
| `DependencyValues` | `Dependency.Values` |
| `DependencyContext` | the mode of `Dependency.Scope` |
| `DependenciesTestSupport`: `.dependency(_:_:)`, `.dependencies { }` | `Dependency Test Support` |

```swift
.package(url: "https://github.com/rule-codes/pointfreeco-swift-dependencies", branch: "main")

.product(name: "Dependencies", package: "pointfreeco-swift-dependencies")
```

Name the branch `main`. This repository is a GitHub fork, so it still holds the version tags of Point-Free's library, and a version requirement would resolve to their code.

## What it does not have

- The macros `@DependencyClient`, `@DependencyEndpoint` and `@DependencyEntry`. rule.codes declares a contract with `@Interface` ([interface](https://github.com/rule-codes/interface)).
- Point-Free's built-in values (`date`, `uuid`, `calendar`, `continuousClock`, `mainQueue` and the others). rule.codes' packages give their own keys: `Clock Dependency` in clock, `IETF RFC 4122 Dependency` in ietf-rfc-4122, `Kernel Dependency` in kernel.
- `withDependencies(from:)`. A `@Dependency` already keeps the values in scope where it was created.

No rule.codes package depends on this one.

## License

The names are Point-Free's; their license is in `LICENSE`.
