# pointfreeco-swift-dependencies

The API of Point-Free's [swift-dependencies](https://github.com/pointfreeco/swift-dependencies) 1.17.2, over rule.codes' [dependency](https://github.com/rule-codes/dependency). This package and the rule.codes packages it links are under AGPL 3.0 only (`LICENSE.md`); a commercial licence is sold at https://rule.codes.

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
.package(url: "https://github.com/rule-consortium/pointfreeco-swift-dependencies", branch: "main")

.product(name: "Dependencies", package: "pointfreeco-swift-dependencies")
```

Name the branch `main`: there are no version tags until rule.codes' packages have theirs.

## What it does not have

- The macros `@DependencyClient`, `@DependencyEndpoint` and `@DependencyEntry`. rule.codes declares a contract with `@Interface` ([interface](https://github.com/rule-codes/interface)).
- Point-Free's built-in values (`date`, `uuid`, `calendar`, `continuousClock`, `mainQueue` and the others). rule.codes' packages give their own keys: `Clock Dependency` in clock, `IETF RFC 4122 Dependency` in ietf-rfc-4122, `Kernel Dependency` in kernel.
- `withDependencies(from:)`. A `@Dependency` already keeps the values in scope where it was created.

No rule.codes package depends on this one.

## License

The names and documentation are Point-Free's, under the MIT licence in `LICENSE`. This package's own code is under AGPL 3.0 only, in `LICENSE.md`.
