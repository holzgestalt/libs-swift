#import <AppKit/NSView.h>
#include <stdio.h>

@interface NSView (NativeSwiftViewSmoke)
- (int) swiftLayoutCount;
@end

int main(void)
{
  @autoreleasepool
    {
      Class viewClass = objc_lookUpClass("GNUstepNativeSwiftExampleView");
      if (viewClass == Nil || class_getSuperclass(viewClass) != [NSView class])
        {
          fputs("Native Swift subclass registration failed\n", stderr);
          return 1;
        }

      NSView *view = [[viewClass alloc] initWithFrame: NSMakeRect(0, 0, 80, 40)];
      int initialCount = [view swiftLayoutCount];
      [view layout];
      BOOL passed = view != nil && [view swiftLayoutCount] == initialCount + 1;
      [view release];
      if (!passed)
        {
          fputs("Native Swift view override did not update its stored property\n", stderr);
          return 1;
        }
    }
  puts("Native Swift NSView subclass passed Objective-C dispatch checks");
  return 0;
}
