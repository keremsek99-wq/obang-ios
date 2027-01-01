import assert from "node:assert/strict";
import test from "node:test";
import { readLimited } from "../src/body.ts";
import { WindowLimiter } from "../src/limit.ts";
import { bearerToken, tokenMatches } from "../src/token.ts";
import { EVENT_NAMES, MAX_EVENTS, parseBatch } from "../src/validate.ts";

const base = {
  version: "1.0.0",
  region: "US",
  lang: "en",
  env: "appstore",
  day: "2027-01-02",
};

test("the allow-list is the nineteen Obang events", () => {
  assert.deepEqual(EVENT_NAMES, [
    "first_launch",
    "app_open",
    "name_entered",
    "lesson_step",
    "lesson_completed",
    "free_limit_reached",
    "paywall_shown",
    "paywall_closed",
    "buy_tapped",
    "purchase_success",
    "purchase_failed",
    "purchase_cancelled",
    "restore_tapped",
    "restore_success",
    "notif_allowed",
    "notif_denied",
    "reminder_skipped",
    "practice_done",
    "pack_completed",
  ]);
});

test("offers keep where they were opened, notification answers where they were asked, packs their name", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "paywall_shown", source: "first" },
      { ...base, name: "paywall_closed", source: "gate" },
      { ...base, name: "notif_allowed", source: "lesson" },
      { ...base, name: "notif_denied", source: "settings" },
      { ...base, name: "pack_completed", source: "menus" },
      { ...base, name: "paywall_shown", source: "onboarding" },
      { ...base, name: "paywall_shown" },
      { ...base, name: "notif_allowed", source: "trial" },
      { ...base, name: "pack_completed", source: "recipes" },
      { ...base, name: "pack_completed", source: "signs", lesson: 3 },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [
    { ...base, name: "paywall_shown", lesson: 0, source: "first" },
    { ...base, name: "paywall_closed", lesson: 0, source: "gate" },
    { ...base, name: "notif_allowed", lesson: 0, source: "lesson" },
    { ...base, name: "notif_denied", lesson: 0, source: "settings" },
    { ...base, name: "pack_completed", lesson: 0, source: "menus" },
  ]);
});

test("each event keeps only its own dimensions", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "first_launch" },
      { ...base, name: "name_entered" },
      { ...base, name: "lesson_completed", lesson: 7 },
      { ...base, name: "buy_tapped" },
      { ...base, name: "purchase_success" },
      { ...base, name: "first_launch", lesson: 1 },
      { ...base, name: "name_entered", source: "Sofia" },
      { ...base, name: "buy_tapped", source: "full" },
      { ...base, name: "lesson_completed" },
      { ...base, name: "lesson_completed", lesson: 0 },
      { ...base, name: "lesson_completed", lesson: 17 },
      { ...base, name: "lesson_completed", lesson: 1.5 },
      { ...base, name: "lesson_completed", lesson: 2, source: "meet1" },
      { ...base, name: "app_open", name2: "x", idfa: "00000000", device: "iPhone" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events, [
    { ...base, name: "first_launch", lesson: 0, source: "" },
    { ...base, name: "name_entered", lesson: 0, source: "" },
    { ...base, name: "lesson_completed", lesson: 7, source: "" },
    { ...base, name: "buy_tapped", lesson: 0, source: "" },
    { ...base, name: "purchase_success", lesson: 0, source: "" },
    // Extra fields are dropped, so a client bug cannot start storing an identifier.
    { ...base, name: "app_open", lesson: 0, source: "" },
  ]);
});

test("steps of the two free days keep their day and step", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "lesson_step", lesson: 1, source: "meet1" },
      { ...base, name: "lesson_step", lesson: 1, source: "derive1" },
      { ...base, name: "lesson_step", lesson: 2, source: "build2" },
      { ...base, name: "lesson_step", lesson: 2, source: "recall4" },
      { ...base, name: "lesson_step", lesson: 2, source: "info" },
      { ...base, name: "lesson_step", lesson: 3, source: "meet1" },
      { ...base, name: "lesson_step", lesson: 1, source: "meet0" },
      { ...base, name: "lesson_step", lesson: 1, source: "meet10" },
      { ...base, name: "lesson_step", lesson: 1, source: "win" },
      { ...base, name: "lesson_step", lesson: 1 },
      { ...base, name: "lesson_step", source: "meet1" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events.map((event) => `${event.lesson}:${event.source}`), [
    "1:meet1",
    "1:derive1",
    "2:build2",
    "2:recall4",
    "2:info",
  ]);
});

test("invalid events are skipped and a broken batch is refused", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "app_open" },
      { ...base, name: "screen_viewed" },
      { ...base, name: "app_open", region: "usa" },
      { ...base, name: "app_open", region: "us" },
      { ...base, name: "app_open", lang: "EN" },
      { ...base, name: "app_open", env: "prod" },
      { ...base, name: "app_open", day: "2027-02-30" },
      { ...base, name: "app_open", day: "02.01.2027" },
      { ...base, name: "app_open", version: "1.0.0 (101) with a very long tail" },
      "app_open",
      null,
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.equal(parsed.events.length, 1);

  assert.equal(parseBatch(null).ok, false);
  assert.equal(parseBatch([]).ok, false);
  assert.equal(parseBatch({ events: "app_open" }).ok, false);
  assert.equal(parseBatch({ events: new Array(MAX_EVENTS + 1).fill({ ...base, name: "app_open" }) }).ok, false);
  assert.equal(parseBatch({ events: new Array(MAX_EVENTS).fill({ ...base, name: "app_open" }) }).ok, true);
});

test("testflight and debug are accepted and can be filtered later by env", () => {
  const parsed = parseBatch({
    events: [
      { ...base, name: "app_open", env: "testflight" },
      { ...base, name: "app_open", env: "debug" },
    ],
  });
  assert.equal(parsed.ok, true);
  if (!parsed.ok) return;
  assert.deepEqual(parsed.events.map((event) => event.env), ["testflight", "debug"]);
});

test("the rate limit is per key and resets with the window", () => {
  const limiter = new WindowLimiter(2, 1000);
  assert.equal(limiter.allow("a", 0), true);
  assert.equal(limiter.allow("a", 1), true);
  assert.equal(limiter.allow("a", 2), false);
  assert.equal(limiter.allow("b", 2), true);
  assert.equal(limiter.allow("a", 1000), true);
});

test("the bearer token matches without accepting a prefix or an empty secret", async () => {
  assert.equal(bearerToken("Bearer abc"), "abc");
  assert.equal(bearerToken("bearer abc"), null);
  assert.equal(bearerToken(null), null);
  assert.equal(await tokenMatches("secret-token", "secret-token"), true);
  assert.equal(await tokenMatches("secret", "secret-token"), false);
  assert.equal(await tokenMatches("secret-token", ""), false);
  assert.equal(await tokenMatches("", "secret-token"), false);
});

test("a body over the cap is refused and a small one is kept", async () => {
  const small = new Blob(["{\"events\":[]}"]).stream() as ReadableStream<Uint8Array>;
  const kept = await readLimited(small, 64);
  assert.equal(new TextDecoder().decode(kept ?? new Uint8Array()), "{\"events\":[]}");
  const large = new Blob(["x".repeat(100)]).stream() as ReadableStream<Uint8Array>;
  assert.equal(await readLimited(large, 64), null);
  assert.deepEqual(await readLimited(null, 64), new Uint8Array());
});
