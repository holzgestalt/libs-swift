# Swift subclasses for GNUstep

`GNUstepSwift` lets Swift source register a subclass with GNUstep's
`libobjc2` runtime and implement Objective-C methods as Swift functions.
The registered class inherits its superclass's initializers, participates in
Objective-C dispatch, and is discoverable by name. Register it before creating
instances or loading an interface archive that refers to it.

The bridge uses the C interop available in stock Swift 6 on Linux. Subclasses
are declared through `ObjectiveCSubclass.register`. Native Swift syntax
requires a toolchain that emits GNUstep-compatible Objective-C class records.

## Build and run the example

From the workspace root, with Swift 6, Clang, GNU Make 4.3 or later, and the
modern GNUstep runtime and GUI libraries installed:

```sh
make -C gnuStep/Swift check
```

The Makefile prefers the workspace's `.projectcenter-build/install`. Set
`GNUSTEP_CONFIG=/path/to/gnustep-config` to select another GNUstep installation
or `SWIFTC=/path/to/swiftc` to select a toolchain. The example runs without a
display server. It creates the Swift-defined view from Objective-C and checks
its superclass, inherited frame initialization, `isFlipped` override, and a
class method implemented in Swift.

## Use the package

Add this directory as a local Swift package dependency and add its
`GNUstepSwift` product to your target. Build with `PKG_CONFIG_PATH` pointing to
the matching `libobjc2` installation's `lib/pkgconfig` directory. Link or load the
GNUstep libraries for the superclasses you use. The example Makefile shows how
to compile an Objective-C source with GNUstep's flags and link it with Swift
using `swiftc`.

```swift
import GNUstepSwift

typealias ObjC = ObjectiveCSubclass
typealias ViewFlag = @convention(c) (ObjC.Object?, ObjC.Selector?) -> ObjC.Boolean

let isFlipped: ViewFlag = { _, _ in 1 }
try ObjC.register("MyFlippedView", superclass: "NSView", methods: [
    .init("isFlipped", implementation: unsafeBitCast(isFlipped, to: ObjC.Implementation.self)),
])
```

Overrides inherit their Objective-C type encoding. Supply an encoding for a
new selector and set `isClassMethod: true` for a class method. Each Swift
callback must use the method's exact C ABI, including its receiver, selector,
arguments, and return type. The receiver is a borrowed Objective-C pointer.
Keep the image containing the callbacks loaded for the lifetime of the
registered class. Use a C-callable Objective-C helper when Swift needs to
send a message or use a GNUstep API that depends on Objective-C types.

## Native Swift subclass syntax

GNUstep GUI installs a Clang module map for `AppKit`. The
[`NativeSwiftView` example](Examples/NativeSwiftView/NativeSwiftView.swift)
uses `import AppKit`, subclasses `NSView`, and overrides `layout()` with a
call to `super` and an update to a Swift stored property.

Use a compiler and matching Swift runtime built from the
[experimental GNUstep Swift branch](https://github.com/danjboyd/swift/tree/gnustep-swift)
to try this example. The branch accepts the `-gnustep-objc-interop` driver
flag. A stock Linux Swift toolchain can build the runtime bridge above.

```sh
make -C gnuStep/Swift check-native NATIVE_SWIFTC=/path/to/interop-toolchain/usr/bin/swiftc
```

The native example was type-checked with Objective-C import enabled. Its
runtime check requires the experimental compiler and matching standard library.
