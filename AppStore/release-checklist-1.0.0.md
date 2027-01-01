# Release checklist: Obang 1.0.0

Filled on 02.01.2027. Submission to App Review needs Kerem's explicit approval.

Legend: [x] done · [ ] open (owner in brackets)

## App Store Connect state (02.01.2027, as reported by Kerem)

App record: Apple ID 6855250323, SKU `obang-ios`, bundle `com.keremsekerci.obang`, primary language en-US.

- [x] App record "Obang: Your Name in Korean". App is free, all storefronts.
- [x] Non-consumable `com.keremsekerci.obang.full` (Apple ID 6855250705), 4.99 USD, 175 storefronts,
      en-US name and description. Family Sharing on (Kerem, 02.01.2027; cannot be turned off again).
- [x] TestFlight build 1.0.0 (101) valid.
- [ ] In-app purchase: es-MX localization (`AppStore/iap.json`) (bot, with approval).
- [ ] In-app purchase: review screenshot, the offer with the price on the button, taken on a device (Kerem).
- [ ] Version 1.0 text in en-US and es-MX from `AppStore/listing.json` (bot, with approval).
- [ ] Screenshots, 6.9" slot, six per language from `AppStore/screenshots/` (bot, with approval).
- [ ] Categories, age rating, content rights, support and privacy URLs, copyright, review notes
      (`AppStore/review-notes.md`) (bot, with approval).
- [ ] App Privacy (`AppStore/app-privacy.md`) — only after the funnel counts are in a build (see below).
- [ ] In-app purchase attached to version 1.0, then Add for Review → Submit (Kerem's approval).

## Blocking before submission (Kerem's decisions of 02.01.2027)

- [ ] Native Korean review: words and meanings, letter notes, names spelled by sound, the 오방 association of the
      name, and the stroke counts of ㅈ, ㅊ and ㅉ.
- [ ] "Obang": exact-name check on the App Store and a trademark search. Hukuk onayı gerekir.
- [ ] Anonymous funnel counts in the app, with the worker deployed, and a new build (separate pull request).
- [ ] Kerem's device test (`AppStore/testflight-what-to-test.md`).

## Product

- [x] The offer shows the store's own price on the button and says it is a one-time purchase, not a subscription.
      Restore purchase on the offer and in Settings. Terms and Privacy linked in Settings.
- [x] No account, so no in-app account deletion is needed.
- [x] Store text makes no voice claim the app cannot back: it says the audio is synthesized.
- [x] Store text and screenshots: no ratings, download counts, rank claims or "free" claims; nothing personal
      about the developer (checked by `scripts/check_listing.py` for the text).
- [ ] Lesson length measured on a device. Until then the store text says "a few minutes a day".
- [ ] Dynamic Type and VoiceOver pass.

## App Review risk

- [x] 4.3: differences from Kvi and Pashmak are written up in `AppStore/review-notes.md`.
- [x] Every screen in the store screenshots is a screen of the app, captured from the simulator.
- [x] No third-party brands, people or lyrics in the app or the store text.
- [x] No ad SDK, so no ATT prompt.
