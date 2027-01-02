#!/usr/bin/env python3
"""The Spanish spelling rules, letters in and Hangul out. The same rules as `transliterateSpanish` in
ObangKit/Sources/ObangKit/NameSpelling.swift, kept here so the list builder can spell Spanish and Italian names."""
INITIALS = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
MEDIALS = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
FINALS = "ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"
def compose(i, m, f=None):
    return chr(0xAC00 + (INITIALS.index(i) * 21 + MEDIALS.index(m)) * 28 + (FINALS.index(f) + 1 if f else 0))
VOW = {"a": "ㅏ", "e": "ㅔ", "i": "ㅣ", "o": "ㅗ", "u": "ㅜ"}
WITH_Y = {"ㅏ": "ㅑ", "ㅔ": "ㅖ", "ㅗ": "ㅛ", "ㅜ": "ㅠ"}
WITH_W = {"ㅏ": "ㅘ", "ㅔ": "ㅞ", "ㅣ": "ㅟ", "ㅗ": "ㅝ"}
PLAIN = {"b": "ㅂ", "v": "ㅂ", "d": "ㄷ", "f": "ㅍ", "k": "ㅋ", "m": "ㅁ", "p": "ㅍ", "t": "ㅌ", "r": "ㄹ", "s": "ㅅ", "z": "ㅅ", "n": "ㄴ", "l": "ㄹ", "j": "ㅎ"}
MAX_BLOCKS = 6

def spanish(key):
    s = key.replace("ck", "k").replace("th", "t").replace("ph", "f")
    out = []
    for ch in s:  # a doubled vowel is said once; so is a doubled consonant, except ll and nn
        if out and out[-1] == ch and ch not in "ln":
            continue
        out.append(ch)
    s = out
    is_v = lambda k: k < len(s) and s[k] in "aeiou"
    units = []  # ("V", jamo) or ("C", jamo, kind)
    y = w = False
    i = 0
    while i < len(s):
        c = s[i]
        nxt = s[i + 1] if i + 1 < len(s) else ""
        if c in VOW:
            v = VOW[c]
            if y: v = WITH_Y.get(v, v)
            if w: v = WITH_W.get(v, v)
            y = w = False
            units.append(("V", v)); i += 1; continue
        if c == "h":
            i += 1; continue
        if c == "c":
            if nxt == "h": units.append(("C", "ㅊ", "ch")); i += 2; continue
            units.append(("C", "ㅅ", "s") if nxt in ("e", "i", "y") else ("C", "ㅋ", "k")); i += 1; continue
        if c == "q":
            units.append(("C", "ㅋ", "k")); i += 2 if nxt == "u" else 1; continue
        if c == "g":
            if nxt in ("e", "i"): units.append(("C", "ㅎ", "gsoft")); i += 1; continue
            if nxt == "u" and i + 2 < len(s) and s[i + 2] in "ei": units.append(("C", "ㄱ", "g")); i += 2; continue
            if nxt == "u" and i + 2 < len(s) and s[i + 2] in "ao": units.append(("C", "ㄱ", "g")); w = True; i += 2; continue
            units.append(("C", "ㄱ", "g")); i += 1; continue
        if c == "l" and nxt == "l" and is_v(i + 2):
            y = True; i += 2; continue
        if c == "y":
            if is_v(i + 1): y = True
            else: units.append(("V", "ㅣ"))
            i += 1; continue
        if c == "w":
            if is_v(i + 1): w = True
            else: units.append(("V", "ㅜ"))
            i += 1; continue
        if c == "x":
            units.append(("C", "ㅅ", "s") if i == 0 else ("C", "ㅅ", "x")); i += 1; continue
        if c in PLAIN:
            units.append(("C", PLAIN[c], c if c in "nlmprk" else ("j" if c == "j" else "plain"))); i += 1; continue
        i += 1
    blocks = []  # [initial, medial, final]
    onset = None
    def open_last(): return blocks and blocks[-1][2] is None
    for n, u in enumerate(units):
        nu = units[n + 1] if n + 1 < len(units) else None
        if u[0] == "V":
            blocks.append([onset or "ㅇ", u[1], None]); onset = None; continue
        jamo, kind = u[1], u[2]
        if onset:  # two consonants with no vowel between: the first takes ㅡ
            blocks.append([onset, "ㅡ", None]); onset = None
        if nu and nu[0] == "V":
            if kind == "l" and open_last(): blocks[-1][2] = "ㄹ"
            if kind == "x" and open_last(): blocks[-1][2] = "ㄱ"
            onset = jamo; continue
        liquid_next = nu is not None and nu[0] == "C" and nu[2] in ("l", "r")
        if kind == "n" and open_last():
            blocks[-1][2] = "ㅇ" if nu and nu[0] == "C" and nu[2] in ("k", "g", "gsoft") else "ㄴ"
        elif kind == "m" and open_last(): blocks[-1][2] = "ㅁ"
        elif kind == "l" and open_last(): blocks[-1][2] = "ㄹ"
        elif kind == "k" and nu and not liquid_next and open_last(): blocks[-1][2] = "ㄱ"
        elif kind == "p" and nu and not liquid_next and open_last(): blocks[-1][2] = "ㅂ"
        elif kind == "x":
            if open_last(): blocks[-1][2] = "ㄱ"
            blocks.append(["ㅅ", "ㅡ", None])
        elif kind == "ch": blocks.append(["ㅊ", "ㅣ", None])
        else: blocks.append([jamo, "ㅡ", None])
    return "".join(compose(*b) for b in blocks[:MAX_BLOCKS])

if __name__ == "__main__":
    import sys
    want = dict(p.split("=") for p in open(sys.argv[1], encoding="utf-8").read().split())
    bad = [(k, v, spanish(k)) for k, v in want.items() if spanish(k) != v]
    print(len(want), "names;", len(bad), "differ")
    for k, v, got in bad: print(f"  {k}: want {v} got {got}")
