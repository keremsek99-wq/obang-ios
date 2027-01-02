# Obang — learn Hangul, starting with your name

iOS app (SwiftUI, iOS 17+) that teaches the Korean alphabet as a system: five consonant shapes and three vowel
strokes grow into all 40 letters. The learner types a name, gets it as a red seal in Hangul, and learns to read it.
Brand: hanji paper, ink, seal vermilion and the five traditional colours, one per consonant family.
Mascot: Obang, a very serious little stamp whose face is made of Hangul letters.

## Layout

- `ObangKit/` — Swift package with everything that is not UI, tested with `swift test --package-path ObangKit`:
  the 40 letters and their families (`Jamo`), syllable blocks (`Syllable`), stroke shapes and tracing (`Glyph`),
  the 7-day course, derivations and reading packs (`Course`), name spelling for the seal (`NameSpelling`),
  spaced review and saved progress (`Progress`), anonymous funnel counts and their queue (`Funnel`).
- `Obang/` — the app: `Design/` (palette, type, tiles, seal, mascot), `Services/` (StoreKit 2, speech, reminders,
  the funnel sender),
  `Features/` (name entry, seal, lesson steps, paywall, reminder time, map, settings).
- `telemetry-worker/` — the Cloudflare Worker that adds up the anonymous counts (its README has the event list
  and the deploy steps). Not deployed by CI.
- `project.yml` — XcodeGen spec. The Xcode project is generated, not committed.

## Build

```
brew install xcodegen
xcodegen generate
open Obang.xcodeproj
```

The scheme runs with `Obang/Obang.storekit`, so the purchase works in the simulator without App Store Connect.

## CI

- `CI` (every pull request and push to `main`): ObangKit tests, an unsigned Release build, the funnel worker's
  tests and type check, and `scripts/check_funnel.py` (the app and the worker allow the same events; the privacy
  manifest declares the counts).
- `TestFlight` (push to `main`): signed archive and upload. Skips with a notice until the secrets below exist.
- `E2E` (push to `test/**`, or by hand): the app on a simulator from first launch to a purchase. `ObangUITests`
  drives the screens (the name, four names on the seal, the offer with its price, a purchase, a reset, a failed
  payment, Ask to Buy); `ObangStoreTests` runs the purchase code inside the app. Both use StoreKit Test with
  `Obang/Obang.storekit`, so no account and no money is involved, and the usage counts are written to a file
  instead of being posted (`Obang/App/TestHooks.swift`, debug builds only). Screenshots and the counts are in the
  run's `e2e` artifact.
- `Screenshots` (push to `feature/**`, or by hand): every screen on a simulator in English and Spanish, with the
  debug-only demo mode (`-demoScreen`, `Obang/App/Demo.swift`). Images land on the branch `shots/latest`.

## One-time setup

1. App ID `com.keremsekerci.obang`, then an app record named **Obang: Your Name in Korean**
   (subtitle **Learn Hangul: read & write**), primary category Education. The bundle ID and the App Store
   profile are created by `scripts/asc_signing.py` on the first TestFlight run.
2. Non-consumable `com.keremsekerci.obang.full` ("Obang Full Path"). Working price (Varsayım, to be confirmed):
   4.99 USD. Family Sharing: decide before it is turned on; it cannot be turned off again.
3. Repository secrets for TestFlight: `IOS_DIST_P12_BASE64`, `IOS_DIST_P12_PASSWORD`, `ASC_KEY_ID`,
   `ASC_ISSUER_ID`, `ASC_KEY_P8_BASE64`, `APPLE_TEAM_ID`, `ASC_APP_ID`.
4. GitHub Pages from `docs/` on `main`. Privacy URL `https://keremsek99-wq.github.io/obang-ios/privacy`,
   terms `…/terms`, support `…/`.
5. Funnel counts: the worker in `telemetry-worker/` is deployed as `obang-funnel` and its ingest URL is in
   `ObangFunnelEndpoint` in `Obang/Info.plist`. Clearing that key turns sending off.
6. App Privacy in App Store Connect, before the first build that sends counts goes to review: Data Not Linked
   to You → Usage Data → Product Interaction → Analytics; no tracking.

## Learning design

- Day 1 and day 2 are free: the five root consonants, six basic vowels, ㄱ → ㅋ, and the first words.
  Days 3 to 7, writing practice and the reading packs need the one-time purchase.
- A letter is never handed over as a chart entry. It is met with its origin, traced when it grows from another
  by an added stroke (ㄱ → ㅋ, ㄴ → ㄷ → ㅌ, ㅅ → ㅈ → ㅊ, ㅇ → ㅎ, ㅏ → ㅑ), built into blocks, and read in real words.
- No streak. A learned letter runs "low on ink" after 1, 3, 7, 16 and 35 days and comes back at the start of
  the next set. At most one reminder a day, at the hour the learner picked, and it is a question.
- The letters of the learner's name count as learned from the seal screen on.

## Known gaps in this first build

- Audio is the phone's own Korean voice (AVSpeechSynthesizer). It is synthesized: store text must not claim
  native or recorded voices. Generated clips (Azure, as in Pashmak) can replace it later.
- All Korean words, meanings, letter notes and name spellings need a native Korean speaker's review before release.
  Specific points: the 오방 association of the name, names spelled by sound, and the stroke counts of ㅈ, ㅊ and ㅉ
  (drawn in the printed form with a separate bar; school handwriting joins the bar and the left leg).
- The seal uses the system's Korean serif when the phone has it, otherwise the heavy system face.
- Funnel counts have not been read back from a device build yet: check `/summary?env=testflight` after the first
  TestFlight build that carries the endpoint.
- Interface languages: English and Spanish (from the device language).
- Type sizes are fixed; Dynamic Type is not applied yet.
