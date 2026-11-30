#import <AppKit/NSView.h>
#include <stdio.h>

extern int GSRegisterSwiftView(void);

@interface NSView (SwiftViewSmoke)
+ (int) swiftSmokeValue;
@end

int main(void)
{
  @autoreleasepool
    {
      if (GSRegisterSwiftView() != 0)
        {
          fputs("Swift subclass registration failed\n", stderr);
          return 1;
        }

      Class viewClass = objc_lookUpClass("GNUstepSwiftExampleView");
      if (viewClass == Nil || class_getSuperclass(viewClass) != [NSView class])
        {
          fputs("Swift view does not inherit directly from NSView\n", stderr);
          return 1;
        }

      NSRect frame = NSMakeRect(0, 0, 80, 40);
      NSView *view = [[viewClass alloc] initWithFrame: frame];
      BOOL passed = object_getClass(view) == viewClass && [view isFlipped]
        && NSEqualRects([view frame], frame) && [viewClass swiftSmokeValue] == 42;
      [view release];
      if (!passed)
        {
          fputs("Objective-C dispatch or inherited NSView behavior failed\n", stderr);
          return 1;
        }
    }
  puts("Swift-defined NSView subclass passed Objective-C dispatch checks");
  return 0;
}
