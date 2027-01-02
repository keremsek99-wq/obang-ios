#!/usr/bin/env python3
"""Builds ObangKit/Sources/ObangKit/NameListsBySound.swift: names that are on no hand-checked list, spelled from
how they are said.

    pip install cmudict names
    python3 scripts/names/build_by_sound.py            # rewrites the Swift file
    python3 scripts/names/build_by_sound.py --check    # prints the numbers, writes nothing

Where the names come from (all three are lists of given names in the United States):
  - the 1990 census first-name files, through the `names` package;
  - the top 1,000 baby names of each year from 1880 to 2008 (github.com/hadley/data-baby-names);
  - the top 1,000 of each year from 2009 to 2016 (github.com/aruljohn/popular-baby-names).
How a name is spelled: from its pronunciation in the CMU Pronouncing Dictionary, by the Korean loanword rules
for English (from_sound.py). A name ending in o is spelled by the Spanish rules instead (spanish_rules.py),
which also fit Italian names better than an English reading does. Names the dictionary does not have are left
out, and so are Japanese names ending in ko, which neither set of rules spells well.

The result is not checked name by name. On names that were never used to write the rules, about one spelling
in twelve was wrong when read by hand; see AppStore/korean-check.md. A wrong entry is fixed by adding the name
to a hand list in NameLists.swift, which always wins, and building again.
"""
import csv, io, json, os, re, sys, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
from from_sound import convert          # noqa: E402
from spanish_rules import spanish       # noqa: E402

HAND_LISTS = os.path.join(ROOT, "ObangKit/Sources/ObangKit/NameLists.swift")
OUTPUT = os.path.join(ROOT, "ObangKit/Sources/ObangKit/NameListsBySound.swift")
RANKS_1880_2008 = "https://raw.githubusercontent.com/hadley/data-baby-names/master/baby-names.csv"
RANKS_BY_YEAR = "https://raw.githubusercontent.com/aruljohn/popular-baby-names/master/{year}/{sex}_names_{year}.json"
ENGLISH_READING = {"margo", "milo", "marlo", "gino", "echo"}          # end in o, said the English way
LEFT_OUT = {"thao", "xiao", "maryjo", "deangelo", "edwardo", "oswaldo", "yolando"}
MAX_BLOCKS = 6


def fetch(url):
    with urllib.request.urlopen(url, timeout=60) as response:
        return response.read().decode("utf-8")


def hand_keys():
    text = open(HAND_LISTS, encoding="utf-8").read()
    return set(re.findall(r"(?<![a-z])([a-z]+)=[\uac00-\ud7a3]+", text))


def main():
    import cmudict
    import names as census_package
    said = cmudict.dict()
    on_hand_lists = hand_keys()

    share = {}                                   # name -> rough share of people, for the order of the list
    folder = os.path.dirname(census_package.__file__)
    for file in ("dist.male.first", "dist.female.first"):
        for line in open(os.path.join(folder, file), encoding="utf-8"):
            parts = line.split()
            if len(parts) >= 3:
                share[parts[0].lower()] = share.get(parts[0].lower(), 0) + float(parts[1])
    cohort, years = {}, set()
    for row in csv.DictReader(io.StringIO(fetch(RANKS_1880_2008))):
        year = int(row["year"])
        if 1985 <= year <= 2008:
            years.add(year)
            cohort[row["name"].lower()] = cohort.get(row["name"].lower(), 0) + float(row["percent"])
    for name in cohort:
        cohort[name] /= len(years) * 2
        share[name] = max(share.get(name, 0), cohort[name] * 100)
    recent = set()
    for year in range(2009, 2017):
        for sex in ("girl", "boy"):
            recent.update(n.lower() for n in json.loads(fetch(RANKS_BY_YEAR.format(year=year, sex=sex)))["names"])
    for name in recent:
        share.setdefault(name, 0.0005)

    built, skipped = {}, {"not in the dictionary": 0, "left out": 0, "too long": 0}
    for name in sorted(share, key=lambda n: (-share[n], n)):
        if name in on_hand_lists or not re.fullmatch("[a-z]{2,14}", name):
            continue
        if name.endswith("o") and len(name) > 3 and name not in ENGLISH_READING:
            if name.endswith("ko") or name in LEFT_OUT:
                skipped["left out"] += 1
                continue
            hangul = spanish(name)
        elif name in said:
            hangul = convert(name, said[name][0])
        else:
            skipped["not in the dictionary"] += 1
            continue
        if not hangul or len(hangul) > MAX_BLOCKS or not all("\uac00" <= c <= "\ud7a3" for c in hangul):
            skipped["too long"] += 1
            continue
        built[name] = hangul

    born = sum(cohort.values())
    covered_before = sum(v for k, v in cohort.items() if k in on_hand_lists)
    covered_after = sum(v for k, v in cohort.items() if k in on_hand_lists or k in built)
    print(f"{len(built)} names built; skipped: {skipped}")
    print(f"babies born 1985 to 2008 whose name is on a list: {covered_before:.1%} by the hand lists, "
          f"{covered_after:.1%} with this list (the rankings stop at {born:.1%})")
    print(f"names of the 2009 to 2016 rankings on a list: {sum(1 for k in recent if k in on_hand_lists)} by the "
          f"hand lists, {sum(1 for k in recent if k in on_hand_lists or k in built)} with this list, of {len(recent)}")
    if "--check" in sys.argv:
        return

    pairs = [f"{k}={v}" for k, v in built.items()]
    lines = ["    " + " ".join(pairs[i:i + 9]) for i in range(0, len(pairs), 9)]
    swift = (
        "// Built by scripts/names/build_by_sound.py. Do not edit by hand: fix a wrong spelling by adding the name\n"
        "// to a list in NameLists.swift, then build again.\n\n"
        "extension NameLists {\n"
        f"    /// {len(built)} more names of people in the United States, spelled from how each name is said in English\n"
        "    /// (names ending in o: by the Spanish rules), most common first. Not checked name by name, and used\n"
        "    /// only when the app is in English and the name is on no other list. See AppStore/korean-check.md.\n"
        '    static let bySound = """\n' + "\n".join(lines) + '\n    """\n}\n'
    )
    open(OUTPUT, "w", encoding="utf-8").write(swift)
    print(f"wrote {os.path.relpath(OUTPUT, ROOT)}")


if __name__ == "__main__":
    main()
