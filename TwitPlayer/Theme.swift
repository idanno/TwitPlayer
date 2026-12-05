import SwiftUI

// TWiT accents adapted for a low-glare, always-dark TV interface.
enum TwitTheme {
    static let background = Color(red: 9 / 255, green: 12 / 255, blue: 20 / 255)
    static let surface = Color(red: 21 / 255, green: 27 / 255, blue: 40 / 255)
    static let text = Color(red: 224 / 255, green: 228 / 255, blue: 237 / 255)
    static let navy = Color(red: 23 / 255, green: 30 / 255, blue: 66 / 255)
    static let cream = Color(red: 244 / 255, green: 241 / 255, blue: 233 / 255)
    static let sky = Color(red: 83 / 255, green: 204 / 255, blue: 255 / 255)
    static let gold = Color(red: 237 / 255, green: 175 / 255, blue: 13 / 255)
    static let muted = Color(red: 157 / 255, green: 169 / 255, blue: 189 / 255)
    static let line = Color(red: 43 / 255, green: 53 / 255, blue: 72 / 255)
    static let brick = Color(red: 255 / 255, green: 157 / 255, blue: 125 / 255)
}

struct PageHeading: View {
    @Environment(\.appLayout) private var layout
    let eyebrow: String
    let title: String
    let subtitle: String
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 12) {
                Rectangle().fill(TwitTheme.gold).frame(width: 36, height: 5)
                Text(eyebrow.uppercased()).font(.adaptive(18, .caption).bold()).tracking(2)
                if layout.width >= 700 {
                    Spacer()
                    Text("TWiT Player").font(.adaptive(21, .headline).bold())
                }
            }.foregroundStyle(TwitTheme.muted)
            Text(title).font(.adaptive(52, .largeTitle).weight(.heavy)).tracking(-0.8).foregroundStyle(TwitTheme.text)
            Text(subtitle).font(AppLayout.isTV ? .system(size: 25, design: .serif) : .body).foregroundStyle(TwitTheme.muted)
        }
    }
}

struct NetworkButtonStyle: ButtonStyle {
    var prominent = false
    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration, prominent: prominent)
    }
    private struct Face: View {
        let configuration: ButtonStyle.Configuration
        let prominent: Bool
        @Environment(\.isFocused) private var focused
        @Environment(\.isEnabled) private var enabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        var body: some View {
            configuration.label
                .font(.adaptive(23, .headline).bold())
                .padding(.horizontal, AppLayout.isTV ? 27 : 18).padding(.vertical, AppLayout.isTV ? 19 : 13)
                .frame(minHeight: 44)
                .foregroundStyle(focused || prominent ? TwitTheme.background : TwitTheme.text)
                .background(focused ? TwitTheme.sky : (prominent ? TwitTheme.gold : TwitTheme.surface), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(focused ? TwitTheme.sky : TwitTheme.line, lineWidth: 3))
                .scaleEffect(focused && !reduceMotion ? 1.04 : 1)
                .opacity(!enabled ? 0.45 : (configuration.isPressed ? 0.8 : 1))
                .animation(reduceMotion ? nil : .easeOut(duration: 0.16), value: focused)
        }
    }
}

extension View {
    func networkPage() -> some View {
        self.background(TwitTheme.background.ignoresSafeArea()).foregroundStyle(TwitTheme.text)
    }
}
