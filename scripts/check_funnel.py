#!/usr/bin/env python3
"""The app's funnel allow-list and the worker's must be the same list, or the worker drops what the app sends.

Also checks that the privacy manifest declares the counts while the code can send them.
"""
import pathlib
import plistlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
swift = (ROOT / "ObangKit/Sources/ObangKit/Funnel.swift").read_text(encoding="utf-8")
worker = (ROOT / "telemetry-worker/src/validate.ts").read_text(encoding="utf-8")

problems = []


def names(text, pattern, label):
    match = re.search(pattern, text, re.S)
    if not match:
        problems.append(f"{label}: list not found")
        return set()
    return set(re.findall(r'"([a-z_0-9]+)"', match.group(1)))


def same(label, app, served):
    if app != served:
        problems.append(f"{label}: only in the app {sorted(app - served)}, only in the worker {sorted(served - app)}")


same("event names",
     names(swift, r"allowedNames: Set<String> = \[(.*?)\]", "Funnel.swift allowedNames"),
     names(worker, r"EVENT_NAMES = \[(.*?)\]", "validate.ts EVENT_NAMES"))
same("offer sources",
     names(swift, r"enum FunnelSource \{(.*?)public static let allowed", "Funnel.swift FunnelSource"),
     names(worker, r"export const SOURCES = \[(.*?)\]", "validate.ts SOURCES"))
same("notification sources",
     names(swift, r"enum FunnelNotif \{(.*?)public static let allowed", "Funnel.swift FunnelNotif"),
     names(worker, r"NOTIF_SOURCES = \[(.*?)\]", "validate.ts NOTIF_SOURCES"))
same("step kinds",
     names(swift, r"numbered: Set<String> = \[(.*?)\]", "Funnel.swift numbered")
     | names(swift, r"single: Set<String> = \[(.*?)\]", "Funnel.swift single"),
     set(re.findall(r"[a-z]+", re.search(r"STEP = /\^(.*?)\$/", worker).group(1).replace("[1-9]", ""))))

course = (ROOT / "ObangKit/Sources/ObangKit/Course.swift").read_text(encoding="utf-8")
same("reading packs",
     set(re.findall(r'ReadingPack\(id: "([a-z]+)"', course)),
     names(worker, r"export const PACKS = \[(.*?)\]", "validate.ts PACKS"))

free = re.search(r"static let freeDays = (\d+)", course)
step_max = re.search(r"STEP_LESSON_MAX = (\d+)", worker)
if not free or not step_max or free.group(1) != step_max.group(1):
    problems.append("free days: Course.freeDays and STEP_LESSON_MAX differ")

with open(ROOT / "Obang/PrivacyInfo.xcprivacy", "rb") as handle:
    manifest = plistlib.load(handle)
collected = manifest.get("NSPrivacyCollectedDataTypes", [])
declared = [item for item in collected
            if item.get("NSPrivacyCollectedDataType") == "NSPrivacyCollectedDataTypeProductInteraction"]
if len(declared) != 1 or len(collected) != 1:
    problems.append("PrivacyInfo.xcprivacy: expected exactly one collected type, Product Interaction")
else:
    item = declared[0]
    if item.get("NSPrivacyCollectedDataTypeLinked") is not False:
        problems.append("PrivacyInfo.xcprivacy: the counts must be declared as not linked")
    if item.get("NSPrivacyCollectedDataTypeTracking") is not False:
        problems.append("PrivacyInfo.xcprivacy: the counts must be declared as not used for tracking")
    if item.get("NSPrivacyCollectedDataTypePurposes") != ["NSPrivacyCollectedDataTypePurposeAnalytics"]:
        problems.append("PrivacyInfo.xcprivacy: the only purpose is Analytics")
if manifest.get("NSPrivacyTracking") is not False:
    problems.append("PrivacyInfo.xcprivacy: NSPrivacyTracking must be false")

with open(ROOT / "Obang/Info.plist", "rb") as handle:
    info = plistlib.load(handle)
endpoint = info.get("ObangFunnelEndpoint")
if not isinstance(endpoint, str):
    problems.append("Info.plist: ObangFunnelEndpoint is missing")
elif endpoint and not re.fullmatch(r"https://[a-z0-9.-]+/e", endpoint):
    problems.append("Info.plist: ObangFunnelEndpoint must be empty or an https URL ending in /e")

if problems:
    print("\n".join(problems))
    sys.exit(1)
print("Funnel lists match" + ("" if endpoint else "; sending is off (no endpoint)"))
