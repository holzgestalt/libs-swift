import GNUstepSwift

private typealias ObjC = ObjectiveCSubclass
private typealias ViewFlag = @convention(c) (ObjC.Object?, ObjC.Selector?) -> ObjC.Boolean
private typealias ClassValue = @convention(c) (OpaquePointer?, ObjC.Selector?) -> CInt

private let isFlipped: ViewFlag = { _, _ in 1 }
private let smokeValue: ClassValue = { _, _ in 42 }

@_cdecl("GSRegisterSwiftView")
public func registerSwiftView() -> CInt {
    let name = "GNUstepSwiftExampleView"
    let flipped = ObjC.Method(
        "isFlipped",
        implementation: unsafeBitCast(isFlipped, to: ObjC.Implementation.self)
    )
    let value = ObjC.Method(
        "swiftSmokeValue",
        encoding: "i@:",
        isClassMethod: true,
        implementation: unsafeBitCast(smokeValue, to: ObjC.Implementation.self)
    )

    do {
        do {
            try ObjC.register(name, superclass: "NSView", methods: [flipped, flipped])
            return 1
        } catch ObjC.RegistrationError.duplicateMethod("-isFlipped") {
            // A failed definition must leave the name available for registration.
        }
        try ObjC.register(name, superclass: "NSView", methods: [flipped, value])
        do {
            try ObjC.register(name, superclass: "NSView", methods: [])
            return 1
        } catch ObjC.RegistrationError.classAlreadyExists(name) {
            return 0
        }
    } catch {
        print(error)
        return 1
    }
}
