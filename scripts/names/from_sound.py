#!/usr/bin/env python3
"""An English name in Hangul from how it is said (its CMUdict pronunciation), by the Korean loanword rules
for English. A build-time tool: its output is committed as a list and read by a person. Not part of the app."""
import re
INITIALS = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
MEDIALS = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
FINALS = "ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"
def compose(i, m, f=None):
    return chr(0xAC00 + (INITIALS.index(i) * 21 + MEDIALS.index(m)) * 28 + (FINALS.index(f) + 1 if f else 0))

VOWELS = {"AA": ["ㅏ"], "AE": ["ㅐ"], "AH": ["ㅓ"], "AO": ["ㅗ"], "AW": ["ㅏ", "ㅜ"], "AY": ["ㅏ", "ㅣ"], "EH": ["ㅔ"],
          "ER": ["ㅓ"], "EY": ["ㅔ", "ㅣ"], "IH": ["ㅣ"], "IY": ["ㅣ"], "OW": ["ㅗ"], "OY": ["ㅗ", "ㅣ"], "UH": ["ㅜ"], "UW": ["ㅜ"]}
SHORT = {"AE", "EH", "IH", "AH", "UH"}            # a final p, t, k after these closes the block
CONS = {"B": "ㅂ", "CH": "ㅊ", "D": "ㄷ", "DH": "ㄷ", "F": "ㅍ", "G": "ㄱ", "HH": "ㅎ", "JH": "ㅈ", "K": "ㅋ", "L": "ㄹ",
        "M": "ㅁ", "N": "ㄴ", "P": "ㅍ", "R": "ㄹ", "S": "ㅅ", "T": "ㅌ", "TH": "ㅅ", "V": "ㅂ", "Z": "ㅈ", "ZH": "ㅈ"}
W = {"ㅏ": "ㅘ", "ㅐ": "ㅙ", "ㅔ": "ㅞ", "ㅣ": "ㅟ", "ㅓ": "ㅝ", "ㅗ": "ㅝ", "ㅜ": "ㅜ"}
Y = {"ㅏ": "ㅑ", "ㅐ": "ㅒ", "ㅓ": "ㅕ", "ㅔ": "ㅖ", "ㅗ": "ㅛ", "ㅜ": "ㅠ", "ㅣ": "ㅣ"}
CLOSE = {"P": "ㅂ", "T": "ㅅ", "K": "ㄱ"}

HIATUS = ("ia", "io", "eo", "ea", "ua", "ue", "oe", "iu", "ya", "ie", "oi", "ae", "ao", "ui", "ey", "ay", "ai", "ei", "oa", "ou", "ee", "oo")
def spelled_groups(name, spoken, ph):
    """Spelled vowel groups, lined up with the spoken vowels as well as a simple rule can."""
    body = name
    if re.search(r"[^aeiouy]e$", name) and ph[-1] not in VOWELS and len(re.findall(r"[aeiouy]+", name)) > 1:
        body = name[:-1]                      # a final silent e
    groups = re.findall(r"[aeiouy]+", body)
    guard = 0
    while len(groups) < spoken and guard < 6:
        guard += 1
        for idx, g in enumerate(groups):
            if len(g) >= 2 and g[:2] in HIATUS[:14]:
                groups[idx:idx + 1] = [g[0], g[1:]]; break
        else:
            for idx, g in enumerate(groups):
                if len(g) >= 2:
                    groups[idx:idx + 1] = [g[0], g[1:]]; break
            else: break
    return groups

def convert(name, phones):
    ph = [re.sub(r"\d", "", p) for p in phones]
    stress = [p[-1] if p[-1].isdigit() else "" for p in phones]
    n = len(ph)
    is_v = lambda k: 0 <= k < n and ph[k] in VOWELS
    # which spelled vowel group goes with which spoken vowel, roughly: the k-th with the k-th
    groups = spelled_groups(name, sum(1 for q in ph if q in VOWELS), ph)
    vcount = -1
    blocks = []            # [initial, medial, final]
    state = {"short": False}
    def open_(): return bool(blocks) and blocks[-1][2] is None
    def add(initial, medial): blocks.append([initial, medial, None])
    onset = None; glide = None
    k = 0
    while k < n:
        p = ph[k]
        nxt = ph[k + 1] if k + 1 < n else None
        if p in VOWELS:
            vcount += 1
            spelled = groups[vcount] if vcount < len(groups) else ""
            nuc = list(VOWELS[p])
            if p == "AA" and spelled.startswith("o"): nuc = ["ㅗ"]; short = True          # British short o: Scott, Tom
            elif p == "AA" and (spelled[:2] == "au" or (spelled == "a" and "aw" in name)): nuc = ["ㅗ"]; short = False        # August 오거스트, Tawny 토니
            elif p == "AA": short = False
            else: short = p in SHORT
            if p == "AH" and stress[k] == "0" and spelled in ("i", "y"): nuc = ["ㅣ"]       # Madison, Allison
            last_vowel = not any(q in VOWELS for q in ph[k + 1:])
            rest = ph[k + 1:]
            if p == "AH" and stress[k] == "0":
                if k == n - 1 and (name.endswith("a") or name.endswith("ah")): nuc = ["ㅏ"]          # Amanda, Sarah
                elif k == 0 and name.startswith("alex"): nuc = ["ㅏ"]                              # Alexis 알렉시스
                elif last_vowel and rest == ["L"] and ((name.endswith("ell") and ph[k - 1] in ("S", "CH")) or re.search(r"[iou]el$", name)): nuc = ["ㅔ"]   # Mitchell, Joel
                elif last_vowel and rest in (["N", "T"], ["TH"]) and spelled == "e": nuc = ["ㅔ"]    # Vincent, Kenneth
                elif last_vowel and rest == ["N"] and (name.endswith("son") or name.endswith("den")): nuc = ["ㅡ"]   # Jason 제이슨, Hayden 헤이든
            if p == "EH" and nxt == "R" and spelled == "a": nuc = ["ㅐ"]                           # Karen, Harold, Carol
            if p == "AA" and nxt == "R" and is_v(k + 2) and "arr" in name: nuc = ["ㅐ"]             # Darren 대런
            if p in ("AH", "ER") and stress[k] == "0" and vcount == 0 and spelled == "o" and len(ph) > 3 and not last_vowel:
                nuc = ["ㅗ"]                                                                       # Loretta, Roberta, Monique
            if (p == "AH" and stress[k] == "0" and last_vowel and rest == ["L"] and k > 0 and ph[k - 1] in ("B", "K", "G", "P", "D", "T", "Z")
                    and not name.endswith(("al", "ol", "il", "yl"))):
                blocks.append([onset, "ㅡ", "ㄹ"]); onset = None; k += 2; continue                 # Mabel 메이블, Kendall 켄들
            if p == "AH" and stress[k] == "0" and last_vowel and rest == ["L"] and name.endswith(("il", "yl")): nuc = ["ㅣ"]   # April, Cheryl
            if p == "AW" and nxt in ("ER", "AH"): nuc = ["ㅏ"]; glide_next_w = True               # Howard 하워드
            else: glide_next_w = False
            if p == "UW" and onset in ("ㄷ", "ㅌ", "ㄴ") and glide is None and (spelled[:1] == "u" or (spelled == "e" and "ew" in name)): glide = "Y"   # Duke 듀크, Newton 뉴턴
            if glide == "W": nuc[0] = W.get(nuc[0], nuc[0]); glide = None
            if glide == "Y": nuc[0] = Y.get(nuc[0], nuc[0]); glide = None
            if p == "AH" and k == n - 1 and name.endswith("ia") and onset and not is_v(k - 1) and ph[k - 1] not in ("SH", "ZH", "Y"):
                add(onset, "ㅣ"); onset = None
            if (p == "AH" and k == n - 1 and name.endswith("ya") and k > 0 and ph[k - 1] in ("OY", "AY", "EY")
                    and blocks and blocks[-1] == ["ㅇ", "ㅣ", None]):
                blocks[-1][1] = "ㅑ"; k += 1; continue                                            # Latoya 러토야
            if glide == "YSPLIT":                       # d, l, n (and others) + y + a weak vowel: 대니얼, 제이비어
                add(onset or "ㅇ", "ㅣ"); onset = None; glide = None
            add(onset or "ㅇ", nuc[0]); onset = None
            for extra in nuc[1:]:
                if extra == "ㅣ" and nxt in ("IY", "IH"): continue                               # Reina 레이나
                add("ㅇ", extra)
            if len(nuc) > 1: short = False
            if glide_next_w: glide = "W"
            if p == "ER" and is_v(k + 1): onset = "ㄹ"   # Cameron 캐머런, Avery 에이버리
            if p == "AO" and nxt == "R" and k + 2 == n: add("ㅇ", "ㅓ")   # Theodore 시어도어
            # r after a vowel is not said unless a vowel follows; ER already is one vowel
            if nxt == "R" and not is_v(k + 2):
                if p in ("IH", "IY", "EH", "UH", "UW"): add("ㅇ", "ㅓ")       # Pierce 피어스, Claire 클레어
                short = False
                k += 1
            if p in ("ER",): short = False
            state["short"] = short
            k += 1; continue
        # consonants
        if p == "W":
            if is_v(k + 1):
                if onset and onset not in ("ㅋ", "ㅎ"): add(onset, "ㅡ"); onset = None
                glide = "W"
            k += 1; continue
        if p == "Y":
            if is_v(k + 1):
                weak = ph[k + 1] in ("AH", "ER") and stress[k + 1] == "0"
                spelled_y = bool(re.search(r"[^aeiou]y[aeou]", name)) or name.endswith("ya")
                glide = "YSPLIT" if (onset and weak and not spelled_y) else "Y"
            k += 1; continue
        if p == "R":
            if is_v(k + 1): onset = "ㄹ"
            k += 1; continue
        before_v = is_v(k + 1) or (nxt in ("W", "Y") and is_v(k + 2)) or (nxt == "R" and is_v(k + 2) and False)
        if p == "NG":
            if open_(): blocks[-1][2] = "ㅇ"
            k += 1; continue
        if p in ("M", "N"):
            if before_v: onset = CONS[p]
            elif open_(): blocks[-1][2] = CONS[p]
            else: add(CONS[p], "ㅡ")
            k += 1; continue
        if p == "L":
            after_nasal = bool(blocks) and blocks[-1][2] in ("ㄴ", "ㅁ")
            if before_v:
                if open_(): blocks[-1][2] = "ㄹ"
                elif not blocks or after_nasal: pass
                onset = "ㄹ"
            elif open_(): blocks[-1][2] = "ㄹ"
            else: add("ㄹ", "ㅡ")
            k += 1; continue
        if p == "SH":
            if before_v and nxt not in ("W",): onset = "ㅅ"; glide = "Y"
            elif nxt is None: add("ㅅ", "ㅣ")
            else: add("ㅅ", "ㅠ")
            k += 1; continue
        if p in ("CH", "JH", "ZH"):
            if before_v: onset = CONS[p]
            else: add(CONS[p], "ㅣ")
            k += 1; continue
        if p == "B" and nxt is None and open_() and state["short"]:
            blocks[-1][2] = "ㅂ"; k += 1; continue
        if p == "Z" and nxt is None and name.endswith("s"):
            add("ㅅ", "ㅡ"); k += 1; continue
        if p in CLOSE and not before_v:
            liquid_or_nasal = nxt in ("L", "R", "M", "N")
            if open_() and state["short"] and not liquid_or_nasal: blocks[-1][2] = CLOSE[p]
            else: add(CONS[p], "ㅡ")
            state["short"] = False
            k += 1; continue
        if p == "D" and nxt == "Z" and is_v(k + 2):
            k += 1; continue
        if before_v: onset = CONS[p]
        else:
            add(CONS[p], "ㅡ"); state["short"] = False
        k += 1
    # an onset waiting for a liquid cluster: consonant + l/r handled above through "ㅡ" blocks
    return "".join(compose(*b) for b in blocks)
