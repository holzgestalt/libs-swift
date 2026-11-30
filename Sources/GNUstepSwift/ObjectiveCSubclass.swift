import CGNUstepObjC
import Synchronization

/// Registers classes with GNUstep's Objective-C runtime.
public enum ObjectiveCSubclass {
    public typealias Object = UnsafeMutablePointer<objc_object>
    public typealias Selector = OpaquePointer
    public typealias Boolean = BOOL
    public typealias Implementation = @convention(c) () -> Void

    public struct Method {
        fileprivate let selector: String
        fileprivate let encoding: String?
        fileprivate let isClassMethod: Bool
        fileprivate let implementation: Implementation

        /// The C callback must match the selector's ABI, including self and _cmd.
        /// Omit encoding to reuse an inherited method's encoding.
        public init(
            _ selector: String,
            encoding: String? = nil,
            isClassMethod: Bool = false,
            implementation: Implementation
        ) {
            self.selector = selector
            self.encoding = encoding
            self.isClassMethod = isClassMethod
            self.implementation = implementation
        }
    }

    public enum RegistrationError: Error, Equatable {
        case invalidName(String)
        case unknownSuperclass(String)
        case classAlreadyExists(String)
        case duplicateMethod(String)
        case missingInheritedMethod(String)
        case incompatibleEncoding(String)
        case couldNotAllocateClass(String)
        case couldNotAddMethod(String)
    }

    private static let registrationLock = Mutex(())

    /// The superclass's image must be loaded before registration. Use a globally
    /// unique class name and keep the code containing the callbacks loaded.
    @discardableResult
    public static func register(
        _ name: String,
        superclass superclassName: String,
        methods: [Method]
    ) throws -> OpaquePointer {
        for identifier in [name, superclassName] where !isValidName(identifier) {
            throw RegistrationError.invalidName(identifier)
        }

        let classAddress = try registrationLock.withLock { _ in
            guard let superclass = objc_lookUpClass(superclassName) else {
                throw RegistrationError.unknownSuperclass(superclassName)
            }
            guard objc_lookUpClass(name) == nil else {
                throw RegistrationError.classAlreadyExists(name)
            }

            var seen = Set<String>()
            let resolved = try methods.map { method in
                guard isValidName(method.selector) else {
                    throw RegistrationError.invalidName(method.selector)
                }
                let methodName = (method.isClassMethod ? "+" : "-") + method.selector
                guard seen.insert(methodName).inserted else {
                    throw RegistrationError.duplicateMethod(methodName)
                }
                let selector = sel_registerName(method.selector)!
                let inherited = method.isClassMethod
                    ? class_getClassMethod(superclass, selector)
                    : class_getInstanceMethod(superclass, selector)
                if let inherited, let types = method_getTypeEncoding(inherited) {
                    let encoding = String(cString: types)
                    if let explicitEncoding = method.encoding, explicitEncoding != encoding {
                        throw RegistrationError.incompatibleEncoding(methodName)
                    }
                    return (method, selector, encoding)
                }
                guard let encoding = method.encoding, isValidName(encoding) else {
                    throw RegistrationError.missingInheritedMethod(methodName)
                }
                return (method, selector, encoding)
            }

            guard let subclass = objc_allocateClassPair(superclass, name, 0) else {
                throw RegistrationError.couldNotAllocateClass(name)
            }
            for (method, selector, encoding) in resolved {
                let target = method.isClassMethod ? GSGetMetaclass(subclass) : subclass
                guard GSClassAddMethod(target, selector, method.implementation, encoding) != 0 else {
                    objc_disposeClassPair(subclass)
                    throw RegistrationError.couldNotAddMethod(method.selector)
                }
            }
            objc_registerClassPair(subclass)
            return UInt(bitPattern: subclass)
        }
        // The runtime owns the registered class for the life of the process.
        return OpaquePointer(bitPattern: classAddress)!
    }

    private static func isValidName(_ value: String) -> Bool {
        !value.isEmpty && !value.utf8.contains(0)
    }
}
