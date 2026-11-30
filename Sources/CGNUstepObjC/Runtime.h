#ifndef GNUSTEP_SWIFT_RUNTIME_H
#define GNUSTEP_SWIFT_RUNTIME_H

#include <objc/runtime.h>

// Swift cannot import libobjc2's variadic IMP type. The registered function
// must have the actual nonvariadic C signature of the Objective-C method.
typedef void (*GSMethodImplementation)(void);

static inline BOOL GSClassAddMethod(Class cls, SEL selector,
                                   GSMethodImplementation implementation,
                                   const char *encoding)
{
    return class_addMethod(cls, selector, (IMP)implementation, encoding);
}

static inline Class GSGetMetaclass(Class cls)
{
    return object_getClass((id)cls);
}

#endif
