// swift-tools-version:6.0
import PackageDescription

// Builds ONE simulator-only dylib: InjectionLite (a Swift hot-reload engine) plus a small shim that reports what it does.
// The dylib is injected into the running app with SIMCTL_CHILD_DYLD_INSERT_LIBRARIES; the app never links it.
// InjectionLite is pinned to an exact release (commit 6deabedc623793c611275bf7ff5be7a1e27b4979); Package.resolved pins
// its own dependencies. Update both together, deliberately.
let package = Package(
    name: "HotReloadInjector",
    platforms: [.iOS("27.3"), .tvOS("27.0")],
    products: [
        .library(name: "HotReloadInjector", type: .dynamic, targets: ["HotReloadShim", "HotReloadBoot"]),
    ],
    dependencies: [
        .package(url: "https://github.com/johnno1962/InjectionLite.git", exact: "3.0.4"),
    ],
    targets: [
        // Objective-C, because only +load runs as soon as the dylib is inserted.
        .target(name: "HotReloadBoot"),
        .target(
            name: "HotReloadShim",
            dependencies: [.product(name: "InjectionLite", package: "InjectionLite")],
            swiftSettings: [.swiftLanguageMode(.v5)]
        ),
    ]
)
