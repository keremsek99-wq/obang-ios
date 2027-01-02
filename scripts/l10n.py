#!/usr/bin/env python3
"""Checks the interface text tables, and writes an empty table for a new language.

    python3 scripts/l10n.py                 # check: exit 1 when a table is incomplete
    python3 scripts/l10n.py --new pt        # write ObangKit/Sources/ObangKit/Catalog+pt.swift to fill in

How the text works: the code holds the English text (`L.t("Your seal")`, `Line("One stroke")`,
`Word("가", "go!")`). The English text is the key. Every other language has one file,
ObangKit/Sources/ObangKit/Catalog+<code>.swift, with two tables: `text` (interface text and letter notes) and
`words` (the short meanings of the practice words, kept apart because one English word can need two
translations). A value that changes at run time is a numbered place, `{0}`, `{1}`, which a translation may
move but must keep.

The check: every key the code uses is in every table with a text that is not empty; no table has a key the
code does not use; the numbered places of a translation are those of its key; no key is there twice.
"""
import glob
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCES = ["Obang", "ObangKit/Sources"]
CATALOG = "ObangKit/Sources/ObangKit/Catalog+{code}.swift"


# MARK: Reading Swift string literals

def read_literal(src, i):
    """src[i] is the opening quote. Returns (parts, end) where parts are ("text", raw) and ("expr", source)."""
    assert src[i] == '"', src[i:i + 20]
    if src.startswith('"""', i):
        raise ValueError("multi-line string literals are not used for interface text")
    i += 1
    parts, raw = [], ""
    while True:
        c = src[i]
        if c == '"':
            if raw:
                parts.append(("text", raw))
            return parts, i + 1
        if c == "\\" and src[i + 1] == "(":
            if raw:
                parts.append(("text", raw))
                raw = ""
            depth, j = 1, i + 2
            while depth:
                if src[j] == '"':
                    _, j = read_literal(src, j)
                    continue
                depth += src[j] == "("
                depth -= src[j] == ")"
                j += 1
            parts.append(("expr", src[i + 2:j - 1].strip()))
            i = j
            continue
        if c == "\\":
            raw += src[i:i + 2]
            i += 2
            continue
        if c == "\n":
            raise ValueError("unterminated string literal")
        raw += c
        i += 1


def skip_space(src, i):
    while src[i] in " \t\n":
        i += 1
    return i


def read_text(src, i):
    """One literal, or literals joined by +. Returns (parts, end, source text of the whole expression)."""
    start, parts = i, []
    while True:
        more, i = read_literal(src, i)
        parts += more
        j = skip_space(src, i)
        if src[j] == "+" and src[skip_space(src, j + 1)] == '"':
            i = skip_space(src, j + 1)
            continue
        return parts, i, src[start:i]


def unescape(raw):
    out = re.sub(r"\\u\{([0-9a-fA-F]+)\}", lambda m: chr(int(m.group(1), 16)), raw)
    return out.replace('\\"', '"').replace("\\n", "\n").replace("\\t", "\t").replace("\\\\", "\\")


def key_of(parts):
    """The run-time key of a literal that holds no interpolation."""
    if any(kind == "expr" for kind, _ in parts):
        raise ValueError("interface text must use numbered places, not \\( ): " + repr(parts))
    return unescape("".join(raw for _, raw in parts))


# MARK: What the code uses

CALLS = (("text", re.compile(r"\bL\.t\(\s*(?=\")")), ("text", re.compile(r"\bLine\(\s*(?=\")")),
         ("words", re.compile(r"\bWord\(\s*\"[^\"\\]*\"\s*,\s*(?=\")")))


def swift_files():
    for folder in SOURCES:
        for path in sorted(glob.glob(os.path.join(ROOT, folder, "**", "*.swift"), recursive=True)):
            if "/Catalog+" not in path:
                yield path


def used_keys():
    """{"text": {key: first file}, "words": {...}}, in the order of first use."""
    used = {"text": {}, "words": {}}
    for path in swift_files():
        src = open(path, encoding="utf-8").read()
        for table, pattern in CALLS:
            for match in pattern.finditer(src):
                parts, _, _ = read_text(src, match.end())
                used[table].setdefault(key_of(parts), os.path.relpath(path, ROOT))
    return used


# MARK: The tables

ENTRY = re.compile(r'^\s*(")')


def read_catalog(path):
    """{"text": [(key, value)], "words": [...]} from a Catalog+xx.swift file."""
    tables, current = {"text": [], "words": []}, None
    for number, line in enumerate(open(path, encoding="utf-8").read().split("\n"), 1):
        opened = re.match(r"\s*static let (text|words): \[String: String\] = \[", line)
        if opened:
            current = opened.group(1)
            continue
        if current and line.strip().startswith("]"):
            current = None
            continue
        if current and ENTRY.match(line):
            i = line.index('"')
            key_parts, i = read_literal(line + "\n", i)
            i = skip_space(line + "\n", i)
            if line[i] != ":":
                raise ValueError(f"{path}:{number}: expected a colon after the key")
            value_parts, _ = read_literal(line + "\n", skip_space(line + "\n", i + 1))
            tables[current].append((key_of(key_parts), key_of(value_parts)))
    return tables


def places(text):
    return sorted(re.findall(r"\{\d\}", text))


def languages():
    found = []
    for path in sorted(glob.glob(os.path.join(ROOT, CATALOG.format(code="*")))):
        found.append((re.search(r"Catalog\+(.+)\.swift$", path).group(1), path))
    return found


def check():
    used = used_keys()
    problems = []
    for code, path in languages():
        tables = read_catalog(path)
        for name in ("text", "words"):
            keys = [k for k, _ in tables[name]]
            for key in sorted({k for k in keys if keys.count(k) > 1}):
                problems.append(f"{code}.{name}: twice: {key!r}")
            have = dict(tables[name])
            for key, where in used[name].items():
                if key == "":
                    continue
                if key not in have:
                    problems.append(f"{code}.{name}: missing (used in {where}): {key!r}")
                elif have[key] == "":
                    problems.append(f"{code}.{name}: not translated yet: {key!r}")
                elif places(have[key]) != places(key):
                    problems.append(f"{code}.{name}: numbered places differ: {key!r} -> {have[key]!r}")
            for key in have:
                if key not in used[name]:
                    problems.append(f"{code}.{name}: not used by the code any more: {key!r}")
        print(f"{code}: {len(tables['text'])} texts, {len(tables['words'])} word meanings")
    print(f"code: {len(used['text'])} texts, {len(used['words'])} word meanings, {len(languages())} language table(s)")
    for problem in problems:
        print("PROBLEM", problem)
    return 1 if problems else 0


# MARK: Writing a table

def swift_literal(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n").replace("\t", "\\t") + '"'


def write_catalog(code, name, text, words, used):
    """text and words: {key: value}. Keys are written in the order the code uses them, grouped by file."""
    type_name = "Catalog" + code.replace("-", "").upper()
    lines = [
        f"/// {name}. One line per text: the English text as the code has it, then its translation.",
        "/// Checked by scripts/l10n.py. A `{0}` is a value filled in at run time: keep it, move it if needed.",
        f"enum {type_name} {{",
    ]
    for table, values in (("text", text), ("words", words)):
        lines.append(f"    static let {table}: [String: String] = [")
        last = None
        for key, where in used[table].items():
            if key == "":
                continue
            if where != last:
                lines.append(f"        // {where}")
                last = where
            lines.append(f"        {swift_literal(key)}: {swift_literal(values.get(key, ''))},")
        lines.append("    ]")
        if table == "text":
            lines.append("")
    lines.append("}")
    path = os.path.join(ROOT, CATALOG.format(code=code))
    open(path, "w", encoding="utf-8").write("\n".join(lines) + "\n")
    return path


def main():
    if len(sys.argv) == 3 and sys.argv[1] == "--new":
        code = sys.argv[2]
        path = os.path.join(ROOT, CATALOG.format(code=code))
        if os.path.exists(path):
            sys.exit(f"{path} is already there")
        write_catalog(code, f"Language {code}", {}, {}, used_keys())
        print(f"wrote {os.path.relpath(path, ROOT)}: fill in the empty texts, then add the language to Lang and Catalog")
        return
    sys.exit(check())


if __name__ == "__main__":
    main()
