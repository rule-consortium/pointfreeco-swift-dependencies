@attached(member, names: named(init))
@attached(memberAttribute)
public macro DependencyClient() =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyClientMacro"
    )

@attached(accessor, names: named(init), named(get), named(set))
@attached(peer, names: arbitrary)
public macro DependencyEndpoint(method: String = "") =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEndpointMacro"
    )

@attached(accessor, names: named(willSet))
public macro DependencyEndpointIgnored() =
    #externalMacro(module: "DependenciesMacrosPlugin", type: "DependencyEndpointIgnoredMacro")

@attached(accessor, names: named(get), named(set))
@attached(peer, names: arbitrary)
public macro DependencyEntry<LiveValue, PreviewValue>(
    liveValue: LiveValue = (),
    previewValue: PreviewValue = ()
) = #externalMacro(module: "DependenciesMacrosPlugin", type: "DependencyEntryMacro")

@attached(accessor, names: named(get), named(set))
@attached(peer, names: arbitrary)
public macro DependencyEntry<LiveValue, PreviewValue>(
    _ keyName: String,
    liveValue: LiveValue = (),
    previewValue: PreviewValue = ()
) = #externalMacro(module: "DependenciesMacrosPlugin", type: "DependencyEntryMacro")

@attached(accessor, names: named(get))
public macro _DependencyEntryDefaultValue() =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntryDefaultValueMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro IsolationCheck(_: () -> Void) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntryIsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro IsolationCheck(_: @MainActor () -> Void) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntryMainActorIsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro IsolationCheck<Root, Value: Sendable>(keyPath: KeyPath<Root, Value>) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntryIsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro IsolationCheck<Root, Value>(keyPath: KeyPath<Root, Value>) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntrySendableCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro IsolationCheck(client: () -> Void) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntryIsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro IsolationCheck(client: @MainActor () -> Void) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyClientMainActorCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro TypeCheck<Root, Value>(
    _: KeyPath<Root, Value>,
    liveValue: @autoclosure @MainActor () -> Value
) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntryIsolationCheckMacro"
    )

@_documentation(visibility: private)
@freestanding(declaration)
public macro TypeCheck<Root, Value>(
    _: KeyPath<Root, Value>,
    previewValue: @autoclosure @MainActor () -> Value
) =
    #externalMacro(
        module: "DependenciesMacrosPlugin",
        type: "DependencyEntryIsolationCheckMacro"
    )
