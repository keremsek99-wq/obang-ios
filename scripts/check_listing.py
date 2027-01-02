#!/usr/bin/env python3
"""Checks AppStore/listing.json and AppStore/iap.json against App Store Connect limits and this app's listing rules."""
import json, os, re, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
LIMITS = {"name": 30, "subtitle": 30, "promotionalText": 170, "keywords": 100, "description": 4000}
IAP_LIMITS = {"name": 30, "description": 45}
# Other apps' names, voice claims the app cannot back, rank and price claims the studio does not make.
BANNED = ["duolingo", "kvi", "pashmak", "han•gl", "native speaker", "recorded by", "hablante nativo", "hablantes nativos",
          "grabado por", "#1", "no. 1", "número 1", "best ", "el mejor", "free", "gratis", "k-pop", "kpop"]
listing = json.load(open(os.path.join(ROOT, "AppStore", "listing.json"), encoding="utf-8"))
problems = 0
for locale, fields in listing.items():
    print(locale)
    for key, limit in LIMITS.items():
        value = fields[key]
        size = len(value)
        flag = "" if size <= limit else "  <-- too long"
        print(f"  {key:16} {size:4}/{limit}{flag}")
        problems += size > limit
    kw = fields["keywords"]
    if " ," in kw or ", " in kw:
        print("  keywords: spaces around commas waste characters"); problems += 1
    title = (fields["name"] + " " + fields["subtitle"]).lower()
    repeated = [w for w in kw.split(",") if w and w in re.findall(r"\w+", title)]
    if repeated:
        print(f"  keywords repeat title words: {repeated}"); problems += 1
    text = " ".join(fields.values()).lower()
    for word in BANNED:
        if word in text:
            print(f"  banned word: {word}"); problems += 1
iap = json.load(open(os.path.join(ROOT, "AppStore", "iap.json"), encoding="utf-8"))
for locale, fields in iap["localizations"].items():
    print(f"iap {locale}")
    for key, limit in IAP_LIMITS.items():
        size = len(fields[key])
        flag = "" if size <= limit else "  <-- too long"
        print(f"  {key:16} {size:4}/{limit}{flag}")
        problems += size > limit
print("OK" if problems == 0 else f"{problems} problem(s)")
sys.exit(1 if problems else 0)
