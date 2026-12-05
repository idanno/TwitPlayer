# TWiT Player

Native SwiftUI / AVKit app for tvOS 17 and iOS/iPadOS 17 and later. An independent, unofficial player by Dan Merchant.

## Open and run

Open `TwitPlayer.xcodeproj`, choose the `TwitPlayer` scheme and an Apple TV simulator, then Run. For a physical Apple TV, choose your development team under Signing & Capabilities and select the paired device. No API key is needed.

`project.yml` is the reproducible project definition; regenerate with `xcodegen generate` after changing project configuration. XcodeGen is not required to open the checked-in project.

## Included

- Latest episodes, paginated show episodes, artwork-only show browsing, current shows and a separate retired-show archive.
- Episode details, HD-first public video selection, native transport controls and local resume positions.
- Bounded ten-minute API response caching, request timeouts, loading/empty/error states. Latest and Shows refresh when stale, on return, or when pulled down.
- Artwork decoded at the size shown, taken from the smallest published size that fills the tile and kept in an in-memory cache.
- Settings tab with attribution and licensing information.

Official references:
- https://apidocs.twit.tv/ (downloaded schema in `Docs/twit-openapi.json`)
- https://twit.tv/about/developer-guidelines

## Validation

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -project TwitPlayer.xcodeproj -scheme TwitPlayer \
  -sdk appletvsimulator -configuration Debug -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO build
xcrun swiftc TwitPlayer/Models.swift Tests/ModelTests.swift -o /tmp/twit-model-tests
/tmp/twit-model-tests
xcrun swiftc TwitPlayer/Models.swift TwitPlayer/API.swift Tests/APISmoke.swift -o /tmp/twit-api-smoke
/tmp/twit-api-smoke
```

Verified unsigned Apple TV device build, simulator build and launch on Apple TV 4K (1080p), tvOS 26.5. Model tests cover video-quality fallback, plain-string media entries, missing/member-only media, artwork size selection and HTML cleanup. The API smoke test decoded all 76 shows, 25 recent episodes and 25 show-filtered episodes.

The user reports that show navigation works well. On the Apple TV 4K (1080p) simulator, a UI test opened an episode, played video, and returned to the episode list with the Menu button. Club TWiT authentication, signing and distribution are not included. Public video that is unavailable or member-only is clearly labeled. This app must remain free under TWiT's published developer guidelines; do not imply official affiliation.

## Visual design

The TV interface adapts TWiT’s palette for night viewing: near-black navy `#090C14`, charcoal cards `#151B28`, soft text `#E0E4ED`, sky blue `#53CCFF`, and gold `#EDAF0D`. The app always uses the dark system appearance, including tabs and text fields. Bold system headings and system serif descriptions echo the website's typography without bundling its licensed web fonts. Original show and episode artwork stays uncropped and unmodified. Native tab navigation and card focus behavior are retained; action buttons use a contrasting blue focus state and respect Reduce Motion.

Shared appearance components are in `TwitPlayer/Theme.swift`. The app icons in `Resources/` use the same palette: a sky play window and a gold play mark on navy. Updated simulator captures are in `Docs/Screenshots/*-refresh.png`. Debug builds support `TWIT_PREVIEW_TAB=0...2` when launched for visual inspection; release builds always start on Latest.

## iPhone, iPad, and Duo

Choose the **TwitPlayerMobile** scheme in Xcode for iPhone and iPad (iOS/iPadOS 17+), including the installed iPhone Duo simulator. The **TwitPlayer** scheme remains the Apple TV app. Select your development team for physical-device signing; simulator builds need no signing configuration.

The mobile layout uses the actual window width, not a device model lookup. Episode details stack in compact windows and become two columns when enough space is available. Artwork grids resize their column count automatically. Portrait and landscape are enabled, and iPad windows can resize without requiring fullscreen. Accessibility text sizes force stacked content; native tab navigation, safe areas, Dynamic Type, and 44-point minimum action targets are retained. The player has an explicit Close button on iOS.

`AdaptiveLayout.swift` contains the layout rules. `Tests/AdaptiveLayoutTests.swift` checks 28 width/text-size combinations from 320 through 1600 points, including the installed Duo's compact and expanded widths. These checks verify bounds and minimum sidebar space; they do not substitute for physical folding or touch testing.

```sh
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
xcodebuild -project TwitPlayer.xcodeproj -scheme TwitPlayerMobile \
  -sdk iphonesimulator -configuration Debug -derivedDataPath build-mobile \
  CODE_SIGNING_ALLOWED=NO build
xcrun swiftc TwitPlayer/AdaptiveLayout.swift TwitPlayer/Theme.swift Tests/AdaptiveLayoutTests.swift -o /tmp/twit-layout-tests
/tmp/twit-layout-tests
```

Mobile validation: iOS Simulator, unsigned iOS device, and tvOS Simulator builds pass. Layout tests pass for 28 width/accessibility combinations. The app launched on iPhone 17e, iPad mini (A20 Pro), and iPhone Duo simulators. The iPhone portrait, Duo compact display, and iPad portrait layouts were visually inspected. The Duo secondary display was inactive during capture, so its expanded-display transition and physical folding remain unverified. Physical-device playback and manual touch interaction remain unverified.

## App Store submission

Both targets use the bundle ID `com.danmerchant.TwitPlayer` and version 0.2.0 (2), so they ship as one App Store record with iOS and tvOS platforms. The icons live in `Resources/`: a 1024 px iOS icon, and the tvOS layered icon plus its 1280x768 App Store image. `TwitPlayer/PrivacyInfo.xcprivacy` declares the one required-reason API the app uses, `UserDefaults` (reason `CA92.1`). The app has no accounts, analytics or tracking SDKs, so its App Store privacy answers are "Data Not Collected".

Before submitting:

- The App Store description must say the app is unofficial and not supported by TWiT, and name Dan Merchant as its developer ([TWiT Developer Guidelines](https://twit.tv/about/developer-guidelines)). The app must stay free.
- In the App Review notes, link the TWiT Developer Guidelines and the [CC BY-NC-ND 4.0 licence](https://creativecommons.org/licenses/by-nc-nd/4.0/) as authorization to stream TWiT episodes; Guideline 5.2.2 asks for it on request.
- App Store Connect still needs a public privacy policy URL, a support URL, the age-rating questionnaire, and trader status if distributing in the EU.
