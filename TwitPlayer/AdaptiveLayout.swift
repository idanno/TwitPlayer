import SwiftUI

struct AppLayout {
    var width: CGFloat = 390
    var accessibilityText = false
    static var isTV: Bool {
        #if os(tvOS)
        true
        #else
        false
        #endif
    }
    var padding: CGFloat { Self.isTV ? 60 : (width < 600 ? 20 : 32) }
    var gap: CGFloat { Self.isTV ? 40 : 20 }
    var contentWidth: CGFloat { max(0, min(width, Self.isTV ? width : 1440) - padding * 2) }
    var sideBySide: Bool { Self.isTV || (contentWidth >= 800 && !accessibilityText) }
    var splitLayout: AnyLayout {
        sideBySide ? AnyLayout(HStackLayout(alignment: .top, spacing: gap))
                   : AnyLayout(VStackLayout(alignment: .leading, spacing: 24))
    }
    var controlsLayout: AnyLayout {
        width >= 600 && !accessibilityText ? AnyLayout(HStackLayout(spacing: 20))
                                          : AnyLayout(VStackLayout(alignment: .leading, spacing: 16))
    }
    var showColumns: [GridItem] {
        [GridItem(.adaptive(minimum: Self.isTV ? 280 : (width < 600 ? 130 : 170)), spacing: gap)]
    }
    var episodeColumns: [GridItem] {
        [GridItem(.adaptive(minimum: min(contentWidth, Self.isTV ? 420 : (accessibilityText ? 500 : 300))), spacing: gap)]
    }
    var videoWidth: CGFloat { sideBySide ? (contentWidth - gap) * 0.63 : contentWidth }
}
private struct AppLayoutKey: EnvironmentKey { static let defaultValue = AppLayout() }
extension EnvironmentValues {
    var appLayout: AppLayout {
        get { self[AppLayoutKey.self] }
        set { self[AppLayoutKey.self] = newValue }
    }
}
extension Font {
    static func adaptive(_ tvSize: CGFloat, _ mobile: Font) -> Font {
        AppLayout.isTV ? .system(size: tvSize) : mobile
    }
}
extension View {
    @ViewBuilder func artworkButton() -> some View {
        #if os(tvOS)
        self.buttonStyle(.card)
        #else
        self.buttonStyle(.plain)
        #endif
    }
    func pagePadding(_ layout: AppLayout) -> some View {
        self.padding(layout.padding).frame(maxWidth: AppLayout.isTV ? .infinity : 1440)
            .frame(maxWidth: .infinity, alignment: .top)
    }
}

// Measure each tab's content region, after the system reserves space for navigation.
// In particular, Duo can place its tab controls along the side of the display.
struct AdaptiveContainer<Content: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicType
    @ViewBuilder let content: () -> Content
    var body: some View {
        GeometryReader { geometry in
            content().environment(\.appLayout, AppLayout(
                width: geometry.size.width, accessibilityText: dynamicType.isAccessibilitySize))
        }.background(TwitTheme.background.ignoresSafeArea())
    }
}
