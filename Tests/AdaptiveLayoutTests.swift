import SwiftUI

@main
struct AdaptiveLayoutTests {
    static func main() {
        // Compact phones, landscape widths, Duo display widths, and resizable iPad windows.
        for width in [320.0, 375, 390, 430, 466, 600, 669, 744, 834, 951, 1024, 1194, 1366, 1600] {
            for accessible in [false, true] {
                let layout = AppLayout(width: width, accessibilityText: accessible)
                precondition(layout.contentWidth > 0 && layout.contentWidth <= width)
                precondition(layout.videoWidth > 0 && layout.videoWidth <= layout.contentWidth)
                if accessible { precondition(!layout.sideBySide) }
                if layout.sideBySide {
                    precondition(layout.contentWidth - layout.videoWidth - layout.gap >= 280)
                }
                precondition(layout.videoWidth * 9 / 16 > 0)
            }
        }
        print("PASS: 28 width/text-size combinations, player bounds, sidebar room, accessibility stacking")
    }
}
