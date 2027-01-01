# Obang funnel counts

Anonymous aggregate counters for the Obang iPhone app. Same design as the Kvi and Pashmak workers, with its own D1
database. The worker adds up reports. It does not store a person, a device, a name, or an IP address.

This folder is not deployed by CI. It is deployed by hand (steps below); the worker has been live as
`obang-funnel` since 02.01.2027. The app sends to the URL in `ObangFunnelEndpoint` in `Obang/Info.plist`;
clearing that key turns sending off.

## What gets stored

One D1 row per combination of:

| Column | Meaning |
|---|---|
| `name` | Event name, from the allow-list below |
| `version` | App marketing version, such as `1.0.0` |
| `region` | Two-letter region code from the phone's settings, or `ZZ` |
| `lang` | The language the app is shown in: `en` or `es` |
| `env` | `appstore`, `testflight`, or `debug` |
| `day` | UTC calendar day, `yyyy-MM-dd` |
| `lesson` | The day of the path (1 to 7) for `lesson_completed` and `lesson_step`, otherwise `0` |
| `source` | For `paywall_shown` and `paywall_closed`: `first` (after day 1), `second` (after day 2), `gate` (a locked day was started) or `map` (a locked letter, a reading pack, writing practice or Settings). For `notif_allowed` and `notif_denied`: `lesson` (the reminder screen) or `settings`. For `lesson_step`: the step, such as `meet1`, `derive1`, `build2` or `read3`. For `pack_completed`: `signs`, `menus` or `names`. Otherwise empty |
| `n` | How many reports fell in that bucket |

A report that does not match the allow-list is ignored. Fields other than the ones above are ignored, so a client
bug cannot start storing an identifier. The name typed for the seal is never part of a report.

The connecting IP is hashed and used only as an in-memory rate-limit key (120 requests a minute per address, per
isolate). It is not written to D1 and not written to the worker log. The log line for a successful post is
`{"msg":"ingest","accepted":N}`.

## Endpoints

`POST /e`

```json
{
  "events": [
    { "name": "lesson_completed", "version": "1.0.0", "region": "US", "lang": "en",
      "env": "appstore", "day": "2027-01-02", "lesson": 1 }
  ]
}
```

At most 20 events, and at most 8 KB. `Content-Type` must be `application/json`. A well-formed batch returns `200`
and `{"accepted": N}` where N is how many events were counted. Invalid events inside an otherwise well-formed batch
are skipped. Malformed JSON returns `400`. A flood returns `429`.

`GET /summary`

Requires `Authorization: Bearer <SUMMARY_TOKEN>`. The token is a Worker secret. It is not in this repo.

```json
{ "funnel": [ { "name": "lesson_completed", "lesson": 1, "env": "appstore", "n": 40 } ] }
```

Query `env=appstore` to drop TestFlight and debug. Query `version=1.0.0` to one version. `detail=1` returns the
separate region, language, version and day buckets (up to 2000 rows) instead of the rolled-up funnel.

`GET /health` returns `{"ok":true}` and no counts.

## Events

Same list as `FunnelEvent.allowedNames` in `ObangKit/Sources/ObangKit/Funnel.swift`:

- `first_launch`, `app_open`
- `name_entered` (a seal was made; the name is not sent)
- `lesson_step` (requires `lesson`, 1 or 2, and `source`: `meet`, `derive`, `build`, `read`, `write` or `recall`
  followed by 1 to 9, or `info`). Only the day's own steps are counted, not letters that came back for review.
- `lesson_completed` (requires `lesson`, 1 through 16; the course has 7 days)
- `free_limit_reached` (a locked day was started)
- `paywall_shown`, `paywall_closed` (require `source`: `first`, `second`, `gate` or `map`; closed means closed
  without buying)
- `buy_tapped`, `purchase_success`, `purchase_failed`, `purchase_cancelled`, `restore_tapped`, `restore_success`
  (there is one product, so no plan is sent)
- `notif_allowed`, `notif_denied` (the answer to the system notification prompt; require `source`: `lesson` or
  `settings`), `reminder_skipped` ("No reminders" on the reminder screen)
- `practice_done`, `pack_completed` (requires `source`: `signs`, `menus` or `names`)

On the phone, `first_launch`, `name_entered`, `free_limit_reached`, `reminder_skipped`, each day number, each
`lesson_step` (per day and step), each reading pack, `paywall_shown` and `paywall_closed` per source, and
`buy_tapped` are queued once per install. These count people, not openings. The system asks about notifications
once per install, so `notif_allowed` / `notif_denied` come at most once too. `app_open` and `practice_done` are
queued once per UTC day. The purchase and restore outcomes are queued every time. An Ask to Buy request that is
still waiting is not counted. Resetting the app's data (deleting the app) resets the once-per-install flags.

## The funnel these answer

`first_launch` → `name_entered` → `lesson_step` 1:meet1 … → `lesson_completed` 1 → `paywall_shown` first →
`lesson_completed` 2 → `paywall_shown` second / gate → `buy_tapped` → `purchase_success`, and next-day return
through `app_open` by day.

## Deploy

1. `cd telemetry-worker && npm ci`
2. `npx wrangler login` (the Cloudflare account that runs `kartuli-funnel` and `pashmak-funnel`)
3. `database_id` in `wrangler.toml` is the deployed database `obang-funnel`
   (`e4d81dbd-521f-4e72-aeaf-eda63a627182`). Create a new one with `npx wrangler d1 create obang-funnel` only
   if it is gone.
4. `npx wrangler d1 migrations apply obang-funnel --remote`
5. `npx wrangler deploy`
6. Choose a long random token and set it without writing it into the repo: `npx wrangler secret put SUMMARY_TOKEN`
7. `ObangFunnelEndpoint` in `Obang/Info.plist` is `https://obang-funnel.ilmek-oyun.workers.dev/e`. It must stay
   `https`. Clear the key to turn sending off.
8. Read the App Store funnel:

   ```bash
   curl -sS -H "Authorization: Bearer $SUMMARY_TOKEN" \
     "https://obang-funnel.ilmek-oyun.workers.dev/summary?env=appstore"
   ```

Deploy before an app version that sends new events reaches users: the app does not resend events the worker
refused.

Do not commit `.dev.vars` or the token. For a local worker:

```bash
echo 'SUMMARY_TOKEN=local-dev-only' > .dev.vars
npx wrangler d1 migrations apply obang-funnel --local
npx wrangler dev
```

`npm test` checks validation, the rate limit, and the token compare. `npm run check` regenerates
`worker-configuration.d.ts` (gitignored) and type-checks the worker.

## Limits

Anyone who can see the ingest URL can post counts. The app has to contain that URL, so the totals can be inflated.
The rate limit only slows that down. There is no client secret: a secret shipped in the app is not a secret, and a
per-install id is what this design does not collect. Read the numbers as a rough funnel, and keep
`env=testflight` and `env=debug` out of the App Store total (`?env=appstore`).
