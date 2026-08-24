# Check WireGuard (iPhone)

WKWebView wrapper for [check-wireguard.graphai.eu](https://check-wireguard.graphai.eu), matching the [Android app](https://github.com/martibayoalemany9/check-wireguard-android).

Native buttons import to [wireguard-data](https://wireguard-data.graphai.eu) (no GPS) and [wireguard-map](https://wireguard-map.graphai.eu) (with GPS).

## Install without the App Store

Apple will not run an **unsigned** IPA on a normal iPhone. Two store-free paths:

1. **Add to Home Screen (PWA)** — open [check-wireguard.graphai.eu](https://check-wireguard.graphai.eu) in Safari → Share → Add to Home Screen. No Apple ID, no store.
2. **Sideload the IPA** — download `CheckWireGuard.ipa` from the site. Sign it with your Apple ID in [AltStore](https://altstore.io), Sideloadly, or Xcode (free Apple ID, 7-day cert). Enterprise/ad-hoc signing needs a paid developer account.

```bash
# optional local build (unsigned)
xcodebuild -project CheckWireGuard.xcodeproj -scheme CheckWireGuard -sdk iphoneos \
  -configuration Release CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO \
  -derivedDataPath /tmp/cw-ios-dd build
```

Download: [check-wireguard.graphai.eu/apps](https://check-wireguard.graphai.eu/apps).
