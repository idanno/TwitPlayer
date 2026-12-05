import SwiftUI

struct SettingsView: View {
    @Environment(\.appLayout) private var layout
    private static let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 30) {
                PageHeading(eyebrow: "Your viewing experience", title: "MAKE YOURSELF AT HOME.",
                            subtitle: "About TWiT Player and where its shows come from.")
                Rectangle().fill(TwitTheme.line).frame(height: 1).padding(.vertical, 12)
                Text("TWiT Player").font(.title2.bold())
                Text("An independent player by Dan Merchant. Unofficial and not supported by TWiT.\nShows, artwork, and episodes belong to TWiT and their respective creators.\nPublic content is provided by TWiT.tv under CC BY-NC-ND 4.0.")
                    .foregroundStyle(.secondary)
                Text("Version \(Self.version) • TWiT Player").font(.caption).foregroundStyle(.secondary)
            }.pagePadding(layout)
        }.frame(maxWidth: .infinity).networkPage()
    }
}
