import AppKit

@objc(GNUstepNativeSwiftExampleView)
final class NativeSwiftView: NSView {
    private var layoutCount: CInt = 0

    override func layout() {
        super.layout()
        layoutCount += 1
    }

    @objc func swiftLayoutCount() -> CInt {
        layoutCount
    }
}
