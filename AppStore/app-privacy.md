# App Privacy answers (draft, not entered in App Store Connect)

Kerem's decision of 02.01.2027: version 1.0 ships with anonymous funnel counts, the same kind Kvi and Pashmak send.

## Answers for 1.0 with funnel counts

| Question | Answer |
|---|---|
| Does the app collect data? | Yes |
| Data type | Usage Data → Product Interaction |
| Linked to the user's identity? | No ("Data Not Linked to You") |
| Used for tracking? | No |
| Purpose | Analytics |
| Anything else (contact info, identifiers, location, diagnostics, purchases) | Not collected |

## Where the counts stand (02.01.2027)

- Build 1.0.0 (101) sends nothing. It is not the build for review.
- Build 1.0.0 (201), made from `main` after the funnel pull request (#3) was merged, sends the counts: an event
  name with the app version, the region and language from the phone's settings, App Store or TestFlight, and the
  day. No identifier of any kind, and never the name typed for the seal.
- The counter is the Cloudflare Worker `obang-funnel` (code and event list in `telemetry-worker/` on `main`).
- `Obang/PrivacyInfo.xcprivacy` (Product Interaction, not linked, no tracking, purpose Analytics) and the
  "Anonymous usage counts" paragraph of `docs/privacy.md` are on `main`.

## Still to do

- Enter the answers above in App Store Connect before a build that sends counts goes to review. They have not
  been entered.
- Read a count back from a TestFlight install (`/summary?env=testflight`). Not done yet.
