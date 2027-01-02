#!/usr/bin/env python3
"""Turns what the end-to-end run left behind into files a person can open.

    python3 scripts/e2e_collect.py <exported attachments folder> <funnel capture file or ''> <output folder>

- Screenshots and text attachments get the names the tests gave them (the export names them by id).
- The usage counts the app would have posted are listed in order, one line per count.
"""
import json
import os
import re
import shutil
import sys


def named_attachments(node):
    """Every {exportedFileName, suggestedHumanReadableName} pair anywhere in the manifest."""
    if isinstance(node, dict):
        if "exportedFileName" in node:
            yield node["exportedFileName"], node.get("suggestedHumanReadableName") or node["exportedFileName"]
        for value in node.values():
            yield from named_attachments(value)
    elif isinstance(node, list):
        for value in node:
            yield from named_attachments(value)


def collect_attachments(raw, out):
    manifest = os.path.join(raw, "manifest.json")
    if not os.path.exists(manifest):
        print("no manifest.json in", raw)
        return 0
    count = 0
    for exported, human in named_attachments(json.load(open(manifest, encoding="utf-8"))):
        source = os.path.join(raw, exported)
        if not os.path.exists(source):
            continue
        # "name_0_6F2C….png" -> "name.png"
        stem, ext = os.path.splitext(human)
        stem = re.sub(r"_\d+_[0-9A-Fa-f-]{36}$", "", stem)
        target = os.path.join(out, stem + ext)
        serial = 2
        while os.path.exists(target):
            target = os.path.join(out, f"{stem}-{serial}{ext}")
            serial += 1
        shutil.copyfile(source, target)
        count += 1
    return count


def list_counts(capture, out):
    lines = []
    for raw in open(capture, encoding="utf-8"):
        raw = raw.strip()
        if not raw:
            continue
        try:
            entry = json.loads(raw)
        except ValueError:
            lines.append("?? " + raw)
            continue
        if "note" in entry:
            lines.append("")
            lines.append(f"# launch: {entry.get('test', '')} (reset {entry.get('reset', '?')}, seeded days {entry.get('seedDays', '?')})")
            continue
        for event in entry.get("events", []):
            extras = " ".join(f"{k}={event[k]}" for k in sorted(event) if k != "name")
            lines.append(f"{event.get('name', '?'):<22} {extras}")
    text = "\n".join(lines).strip() + "\n"
    open(os.path.join(out, "funnel-in-order.txt"), "w", encoding="utf-8").write(text)
    return text


def main():
    raw, capture, out = sys.argv[1], sys.argv[2], sys.argv[3]
    os.makedirs(out, exist_ok=True)
    print(collect_attachments(raw, out), "attachments named")
    if capture and os.path.exists(capture):
        shutil.copyfile(capture, os.path.join(out, "funnel-capture.jsonl"))
        print("USAGE COUNTS, IN THE ORDER THE APP WOULD HAVE POSTED THEM (nothing was posted)")
        print(list_counts(capture, out))
    else:
        print("no funnel capture file")


if __name__ == "__main__":
    main()
