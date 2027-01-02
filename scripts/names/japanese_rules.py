#!/usr/bin/env python3
"""Prototype of the Japanese name rules (kana or romaji in, Hangul out), to be ported to Swift.
Follows the kana table of the Korean loanword rules for Japanese."""
INITIALS = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
MEDIALS = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
FINALS = "ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"
def compose(i, m, f=None):
    return chr(0xAC00 + (INITIALS.index(i) * 21 + MEDIALS.index(m)) * 28 + (FINALS.index(f) + 1 if f else 0))
MAX_BLOCKS = 6

# A mora: (consonant, glide, vowel, plain). Specials: ("N",), ("Q",), ("-",).
ROWS = {"": "あいうえお", "k": "かきくけこ", "g": "がぎぐげご", "s": "さしすせそ", "z": "ざじずぜぞ", "t": "たちつてと",
        "d": "だぢづでど", "n": "なにぬねの", "h": "はひふへほ", "b": "ばびぶべぼ", "p": "ぱぴぷぺぽ", "m": "まみむめも",
        "r": "らりるれろ"}
KANA = {}
for c, row in ROWS.items():
    for v, ch in zip("aiueo", row): KANA[ch] = (c, "", v)
KANA.update({"や": ("", "y", "a"), "ゆ": ("", "y", "u"), "よ": ("", "y", "o"), "わ": ("", "w", "a"), "を": ("", "", "o"),
             "ゔ": ("v", "", "u")})
SMALL_Y = {"ゃ": "a", "ゅ": "u", "ょ": "o"}
SMALL_V = {"ぁ": "a", "ぃ": "i", "ぅ": "u", "ぇ": "e", "ぉ": "o"}

def to_hiragana(ch):
    return chr(ord(ch) - 0x60) if "\u30a1" <= ch <= "\u30f6" else ch

def has_kana(text):
    return any("\u3041" <= to_hiragana(c) <= "\u3096" for c in text)

def morae_from_kana(text):
    out = []
    for raw in text:
        ch = to_hiragana(raw)
        if ch in KANA:
            c, g, v = KANA[ch]; out.append([c, g, v, False])
        elif ch == "ん": out.append(["N"])
        elif ch == "っ": out.append(["Q"])
        elif raw == "ー": out.append(["-"])
        elif ch in SMALL_Y and out and len(out[-1]) == 4:
            out[-1][1] = "y"; out[-1][2] = SMALL_Y[ch]
        elif ch in SMALL_V and out and len(out[-1]) == 4:
            m = out[-1]; v = SMALL_V[ch]
            if m[0] == "" and m[2] == "u" and m[1] == "": m[1] = "w"; m[2] = v                  # うぃ, うぇ, うぉ
            elif m[0] == "h" and m[2] == "u": m[0] = "f"; m[2] = v                               # ふぁ
            elif m[0] in ("s", "z", "t") and m[2] == "i" and v == "e": m[1] = "y"; m[2] = "e"    # しぇ, じぇ, ちぇ
            else: m[2] = v; m[3] = True                                                          # てぃ, でぃ, とぅ
        elif raw in " 　・": break                                                                # the first word only
        else: return None
    return out

def morae_from_romaji(key):
    s, i, out = key, 0, []
    vowels = "aiueo"
    def vowel_at(k): return k < len(s) and s[k] in vowels
    while i < len(s):
        c = s[i]
        if c in vowels:
            out.append(["", "", c, False]); i += 1; continue
        if c == "'":
            i += 1; continue
        # oh before a consonant or the end is a long o: Ohtani
        if c == "h" and out and len(out[-1]) == 4 and out[-1][2] == "o" and not vowel_at(i + 1) and not (i + 1 < len(s) and s[i + 1] == "y"):
            i += 1; continue
        if c == "n":
            nxt = s[i + 1] if i + 1 < len(s) else ""
            after_vowel = bool(out) and len(out[-1]) == 4
            if nxt == "'" : out.append(["N"]); i += 2; continue
            if nxt == "" or (nxt not in vowels and nxt != "y"): out.append(["N"]); i += 1; continue
            if nxt == "y" and after_vowel and vowel_at(i + 2): out.append(["N"]); i += 1; continue       # Shin'ya
            if after_vowel and s.startswith("nichi", i): out.append(["N"]); i += 1; continue             # Jun'ichi
        if c == "m" and i + 1 < len(s) and s[i + 1] in "bp":
            out.append(["N"]); i += 1; continue
        # a doubled consonant, and tch
        if i + 1 < len(s) and c in "kstpgdzbjcf" and (s[i + 1] == c or (c == "t" and s.startswith("tch", i))):
            out.append(["Q"]); i += 1; continue
        for token, cons, glide in (("sh", "s", "y"), ("ch", "t", "y"), ("ts", "t", ""), ("j", "z", "y"),
                                   ("ky", "k", "y"), ("gy", "g", "y"), ("sy", "s", "y"), ("zy", "z", "y"), ("jy", "z", "y"),
                                   ("ty", "t", "y"), ("dy", "d", "y"), ("ny", "n", "y"), ("hy", "h", "y"), ("by", "b", "y"),
                                   ("py", "p", "y"), ("my", "m", "y"), ("ry", "r", "y"),
                                   ("k", "k", ""), ("g", "g", ""), ("s", "s", ""), ("z", "z", ""), ("t", "t", ""), ("d", "d", ""),
                                   ("n", "n", ""), ("h", "h", ""), ("b", "b", ""), ("p", "p", ""), ("m", "m", ""), ("r", "r", ""),
                                   ("f", "f", ""), ("v", "v", ""), ("y", "", "y"), ("w", "", "w")):
            if s.startswith(token, i) and vowel_at(i + len(token)):
                v = s[i + len(token)]
                m = [cons, glide, v, False]
                if token in ("sh", "ch", "j"):
                    if v == "i": m[1] = ""                    # shi, chi, ji are the plain し, ち, じ
                elif token == "ts":
                    if v != "u": return None
                elif token == "f":
                    if v == "u": m[0] = "h"                   # fu is ふ
                elif token == "y" and v in "ie": return None
                elif token == "w" and v == "u": return None
                elif token == "w" and v == "o": m[1] = ""     # wo is を
                out.append(m); i += len(token) + 1; break
        else:
            return None
    return out

VOWEL = {"a": "ㅏ", "i": "ㅣ", "u": "ㅜ", "e": "ㅔ", "o": "ㅗ"}
WITH_Y = {"a": "ㅑ", "u": "ㅠ", "o": "ㅛ", "e": "ㅖ", "i": "ㅣ"}
WITH_W = {"a": "ㅘ", "i": "ㅟ", "e": "ㅞ", "o": "ㅝ", "u": "ㅜ"}
PLAIN = {"": "ㅇ", "k": "ㅋ", "g": "ㄱ", "s": "ㅅ", "z": "ㅈ", "t": "ㅌ", "d": "ㄷ", "n": "ㄴ", "h": "ㅎ", "b": "ㅂ", "p": "ㅍ",
         "m": "ㅁ", "r": "ㄹ", "f": "ㅍ", "v": "ㅂ"}

def hangul_from_morae(morae):
    # long vowels are not written
    kept = []
    for index, m in enumerate(morae):
        if m == ["-"]: continue
        if len(m) == 4 and m[0] == "" and m[1] == "" and kept and len(kept[-1]) == 4:
            p = kept[-1]
            nxt = morae[index + 1] if index + 1 < len(morae) else None
            same = p[2] == m[2]
            after_ei = (m[2] == "i" and p[0] == "" and p[1] == "" and len(kept) >= 2 and len(kept[-2]) == 4 and kept[-2][2] == "e")
            # Two places where a u after u or o is a sound of its own: つ + う (まつうら) and の + うえ (いのうえ).
            after_tsu = m[2] == "u" and p[:3] == ["t", "", "u"] and not p[3]
            before_ue = (m[2] == "u" and p[:3] == ["n", "", "o"] and nxt is not None and len(nxt) == 4
                         and nxt[:3] == ["", "", "e"])
            if not (after_tsu or before_ue) and ((same and not after_ei) or (p[2] == "o" and m[2] == "u")): continue
        kept.append(m)
    blocks = []
    for index, m in enumerate(kept):
        if m == ["N"]:
            if blocks and blocks[-1][2] is None: blocks[-1][2] = "ㄴ"
            else: blocks.append(["ㅇ", "ㅡ", "ㄴ"])
            continue
        if m == ["Q"]:
            if blocks and blocks[-1][2] is None: blocks[-1][2] = "ㅅ"
            continue
        c, g, v, plain = m
        first = index == 0
        initial = PLAIN[c]
        medial = WITH_Y[v] if g == "y" else WITH_W[v] if g == "w" else VOWEL[v]
        if c == "k": initial = "ㄱ" if first else "ㅋ"
        elif c == "t":
            if plain: initial = "ㅌ"
            elif g == "y" or v == "i":
                initial = "ㅈ" if first else "ㅊ"
                medial = VOWEL[v]                    # 자 주 조 and 지, without a y
            elif v == "u": initial, medial = "ㅆ", "ㅡ"
            else: initial = "ㄷ" if first else "ㅌ"
        elif c == "d":
            if not plain and (g == "y" or v == "i"): initial, medial = "ㅈ", VOWEL[v]
            elif not plain and v == "u": initial, medial = "ㅈ", "ㅡ"
        elif c == "z":
            medial = VOWEL[v]                        # 자 지 주 제 조
            if g == "" and v == "u": medial = "ㅡ"
        elif c == "s" and g == "" and v == "u": medial = "ㅡ"
        blocks.append([initial, medial, None])
    return "".join(compose(*b) for b in blocks[:MAX_BLOCKS])

def japanese(raw, key):
    """raw: what was typed. key: its letters a to z and the apostrophe, lower case. None when neither kana nor romaji."""
    if has_kana(raw):
        morae = morae_from_kana(raw.strip())
    elif key:
        morae = morae_from_romaji(key)
    else:
        return None
    if not morae or all(len(m) == 1 for m in morae): return None
    return hangul_from_morae(morae) or None

if __name__ == "__main__":
    import unicodedata, re
    def key(raw):
        first = re.split(r"[ \-]", raw.strip())[0].lower()
        folded = "".join(ch for ch in unicodedata.normalize("NFD", first) if not unicodedata.combining(ch))
        return "".join(ch for ch in folded if "a" <= ch <= "z" or ch == "'")
    tests = """たなか 다나카|さくら 사쿠라|はると 하루토|ゆい 유이|しょうた 쇼타|ゆうき 유키|けいこ 게이코|りょう 료|じゅんいち 준이치|しんや 신야|てつや 데쓰야|ちひろ 지히로|つばさ 쓰바사|かずき 가즈키|みづき 미즈키|ふみや 후미야|きょうこ 교코|ひゃくた 햐쿠타|いっせい 잇세이|てっぺい 뎃페이|れん 렌|こうへい 고헤이|とおる 도루|まあや 마야|けいいち 게이이치|いいだ 이다|おおたに 오타니|あつし 아쓰시|なつみ 나쓰미|しゅん 슌|じゅり 주리|みゆ 미유|ひなた 히나타|あおい 아오이|そうた 소타|サクラ 사쿠라|エマ 에마|ジョン 존|リサ 리사|ティナ 티나|ソフィア 소피아|マイケル 마이케루|ユーキ 유키|Tanaka 다나카|Sakura 사쿠라|Haruto 하루토|Shota 쇼타|Shouta 쇼타|Syouta 쇼타|Yuki 유키|Yuuki 유키|Yūki 유키|Keiko 게이코|Ryo 료|Ryou 료|Junichi 준이치|Jun'ichi 준이치|Shinya 신야|Tetsuya 데쓰야|Chihiro 지히로|Tsubasa 쓰바사|Kazuki 가즈키|Kyoko 교코|Issei 잇세이|Teppei 뎃페이|Ren 렌|Kohei 고헤이|Kouhei 고헤이|Toru 도루|Tooru 도루|Ohtani 오타니|Atsushi 아쓰시|Shun 슌|Juri 주리|Jumpei 준페이|Junpei 준페이|Kenta 겐타|Daichi 다이치|Hina 히나|Sofia 소피아|Keiichi 게이이치|Shinichiro 신이치로|Naomi 나오미|Mei 메이|Anna 안나|Chiaki 지아키|Fumiya 후미야|Jiro 지로|Hanako 하나코|Takeshi 다케시|Matcha 맛차|Emma None|Gemma None|Sarra None|Lisa None|George None|Thomas None|David None|Kerem None|山田 None|ちゃ 자|きょうへい 교헤이|ぎんじ 긴지|だいすけ 다이스케|まつうら 마쓰우라|いのうえ 이노우에|Inoue 이노우에|Matsuura 마쓰우라|かつうら 가쓰우라|こうえい 고에이|Homma None|Honma 혼마|Shimbashi 신바시|ふじい 후지|すずき 스즈키|たかはし 다카하시|さとう 사토|Kentarou 겐타로|ゔぃくとる 비쿠토루|ウィル 위루|シェリー 셰리|ジェーン 젠|チェ 제"""
    bad = 0
    for t in tests.split("|"):
        raw, want = t.rsplit(" ", 1)
        got = japanese(raw, key(raw))
        if str(got) != want: bad += 1; print("DIFF", raw, "want", want, "got", got)
    print(len(tests.split("|")), "cases,", bad, "differ")
