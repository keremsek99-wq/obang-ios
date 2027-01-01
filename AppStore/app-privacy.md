# App Privacy answers (draft, not entered in App Store Connect)

Default decision of 02.01.2027, until Kerem says otherwise: version 1.0 ships with anonymous funnel counts,
the same kind Kvi and Pashmak send.

## Answers for 1.0 with funnel counts

| Question | Answer |
|---|---|
| Does the app collect data? | Yes |
| Data type | Usage Data → Product Interaction |
| Linked to the user's identity? | No ("Data Not Linked to You") |
| Used for tracking? | No |
| Purpose | Analytics |
| Anything else (contact info, identifiers, location, diagnostics, purchases) | Not collected |

## Not true of the build yet

Build 1.0.0 (101) sends nothing, and `docs/privacy.md` and `Obang/PrivacyInfo.xcprivacy` say so.
Before these answers are published the counts have to exist. That is a separate pull request:

1. Funnel events in ObangKit and a sender in the app (the Pashmak pattern: event name, app version, region and
   language from the phone's settings, store or TestFlight, the day; no identifier of any kind).
2. A Cloudflare Worker and D1 database for Obang, deployed by Kerem's bot, and its endpoint in `Info.plist`.
3. `Obang/PrivacyInfo.xcprivacy`: Product Interaction, not linked, no tracking, purpose Analytics.
4. `docs/privacy.md`: the "Anonymous usage counts" paragraph.
5. A new TestFlight build.

If Kerem decides against the counts for 1.0, the answer is "Data Not Collected" and nothing else changes.
