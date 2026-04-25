# Yutube

A native iOS YouTube viewer without ads, Shorts, or the algorithmic Home feed.
No login. No tracking. No App Store.

iPhone + iPad. iOS 17+. SwiftUI + WebKit + a Safari content blocker.

## What it is

- **Subscriptions** is the only landing screen. Add channels by `@handle` or URL; their latest videos arrive via YouTube's public RSS feeds — no auth.
- **Search** opens YouTube results stripped of ads and Shorts.
- **Library** is a local watch history.
- Pages render in a `WKWebView` configured for inline playback, **PiP**, **AirPlay**, and **background audio**.
- A `WKContentRuleList` (compiled from `blockerList.json` at launch) and three `WKUserScript` injections strip ads, hide Shorts shelves, kill autoplay-next, and rewrite `/shorts/<id>` links to `/watch?v=<id>`.
- The same JSON is also exposed as a Safari Content Blocker extension so you can block ads in Safari too.

## Setup

```bash
brew install xcodegen
make generate         # writes Yutube.xcodeproj
make build            # build for iPhone Simulator (no signing)
make open             # open in Xcode
```

Requires Xcode 16+ (for iOS 17 SDK / SwiftData / `@Observable`).

## Running on a physical device

The project is scaffolded with `CODE_SIGN_STYLE = Automatic` and **no team set** — sim builds work out of the box. To run on hardware:

1. Open `Yutube.xcodeproj` in Xcode.
2. Select the **Yutube** target → **Signing & Capabilities** → set **Team** to your paid Apple Developer team. Repeat for **YutubeBlocker**.
3. Pick your device, hit Run.

A free Apple ID also works (cert expires every 7 days; rebuild weekly via Xcode or AltStore). A paid Developer account ($99/yr) gives you a 1-year cert.

## Why not the App Store

Apple rejects standalone YouTube clients under guidelines [5.2.3](https://developer.apple.com/app-store/review/guidelines/#audio-video-downloading) and [5.2.5](https://developer.apple.com/app-store/review/guidelines/#legal). Even libraries that touch YouTube streams trigger auto-rejection. Apps like [Vinegar](https://apps.apple.com/us/app/vinegar-tube-cleaner/id1591303229) survive because they're Safari extensions, not standalone YouTube apps.

So Yutube ships **outside** the App Store: sideload via Xcode, AltStore, or AltStore PAL (EU only).

## Project layout

```
project.yml                 xcodegen spec (regenerate the xcodeproj from this)
Makefile                    generate / build / open
Yutube/                     iOS app target
  App/                      @main, RootView (TabView / NavigationSplitView)
  Features/                 Subscriptions, Search, Library, Watch, Settings
  Web/                      WKWebView wrapper, content blocker, JS injections
    PageScripts/            hide-shorts.js, disable-autoplay.js, detect-watch.js
  Data/                     SwiftData models, RSS client, channel resolver
  Resources/                blockerList.json (compiled into WKContentRuleList)
  SupportingFiles/          Info.plist (xcodegen-managed)
YutubeBlocker/              Safari Content Blocker extension target
```

## Caveats

- YouTube changes its DOM frequently. CSS selectors in `hide-shorts.js` and `blockerList.json` will drift; refresh them when something Shorts-shaped reappears.
- Background audio relies on `AVAudioSession.playback` + `UIBackgroundModes: ["audio"]`. Lock-screen scrubber is the system default — no custom Now Playing artwork yet.
- We deliberately do **not** support video downloads. That's the line that closes the App Store door permanently and isn't worth crossing.
