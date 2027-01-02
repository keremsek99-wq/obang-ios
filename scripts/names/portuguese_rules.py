#!/usr/bin/env python3
"""The sound rules for Brazilian Portuguese names (Latin letters in, Hangul out), following the Korean loanword
rules for Portuguese in their Brazilian form. First written and tested here, then ported to Swift
(ObangKit/Sources/ObangKit/NameSpelling+Portuguese.swift)."""
import re
import unicodedata

INITIALS = "ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ"
MEDIALS = "ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ"
FINALS = "ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ"
MAX_BLOCKS = 6
MAX_LETTERS = 14


def compose(i, m, f=None):
    return chr(0xAC00 + (INITIALS.index(i) * 21 + MEDIALS.index(m)) * 28 + (FINALS.index(f) + 1 if f else 0))


def portuguese_key(raw):
    """First word, lower case. Keeps what Portuguese spelling needs: ã, õ, ç, and é for any stressed e."""
    word = re.split(r"[ \-]", raw.strip())[0].lower()
    word = unicodedata.normalize("NFC", word)
    out = ""
    for ch in word:
        if ch in "ãõç":
            out += ch
        elif ch in "éê":
            out += "é"
        else:
            plain = "".join(c for c in unicodedata.normalize("NFD", ch) if not unicodedata.combining(c))
            if len(plain) == 1 and "a" <= plain <= "z":
                out += plain
    return out[:MAX_LETTERS]


VOWELS = "aeiouãõé"
PLAIN = {"a": "ㅏ", "e": "ㅔ", "é": "ㅔ", "i": "ㅣ", "o": "ㅗ", "u": "ㅜ", "ã": "ㅏ", "õ": "ㅗ"}
WITH_Y = {"ㅏ": "ㅑ", "ㅔ": "ㅖ", "ㅗ": "ㅛ", "ㅜ": "ㅠ", "ㅣ": "ㅣ"}
WITH_W = {"ㅏ": "ㅘ", "ㅔ": "ㅞ", "ㅣ": "ㅟ", "ㅗ": "ㅝ", "ㅜ": "ㅜ"}
VOICED = "bdgmnlrvzj"


def portuguese(key):
    s = key.replace("th", "t").replace("ph", "f").replace("ck", "k")
    s = list(s)
    n = len(s)
    blocks = []          # [initial, medial, batchim]
    state = {"onset": None, "glide": None}

    def at(k): return s[k] if 0 <= k < n else ""
    def is_vowel(k): return at(k) != "" and at(k) in VOWELS
    def y_is_vowel(k): return at(k) == "y" and not is_vowel(k + 1)
    def vowel_like(k): return is_vowel(k) or y_is_vowel(k)
    def open_block(): return bool(blocks) and blocks[-1][2] is None
    def lone(initial):
        flush(); blocks.append([initial, "ㅡ", None])
    def flush():
        if state["onset"] is not None:
            blocks.append([state["onset"], "ㅡ", None]); state["onset"] = None
        state["glide"] = None
    def vowel(medial):
        if state["glide"] == "y": medial = WITH_Y.get(medial, medial)
        if state["glide"] == "w": medial = WITH_W.get(medial, medial)
        blocks.append([state["onset"] or "ㅇ", medial, None])
        state["onset"] = None; state["glide"] = None
    def coda(jamo):
        if open_block(): blocks[-1][2] = jamo
    def onset(jamo, glide=None):
        flush(); state["onset"] = jamo; state["glide"] = glide
    has_vowel_before = lambda k: any(c in VOWELS or c == "y" for c in s[:k])
    def weak_final(k):
        """An unstressed e or o at the end of the name, or before a final s."""
        if at(k) not in ("e", "o") or not has_vowel_before(k): return False
        if k == n - 1: return True
        if not (k == n - 2 and at(n - 1) == "s"): return False
        # After p, b, m, f and v a last -es keeps its e: Lopes 로페스, Gomes 고메스, Neves 네베스.
        return not (at(k) == "e" and at(k - 1) in ("p", "b", "m", "f", "v"))

    i = 0
    while i < n:
        c, nxt = s[i], at(i + 1)
        if c in VOWELS:
            if nxt == c:
                i += 1; continue                                       # Isaac, Aaron
            if c == "ã":
                vowel("ㅏ"); coda("ㅇ")
                if nxt == "o": i += 1
                i += 1; continue
            if c == "õ":
                vowel("ㅗ"); coda("ㅇ"); i += 1; continue
            if c == "o" and nxt == "u":
                vowel("ㅗ"); i += 2; continue
            if c == "e" and i == 0 and nxt == "s" and at(2) != "" and not is_vowel(2):
                vowel("ㅣ"); i += 1; continue                          # Ester 이스테르
            if weak_final(i):
                vowel("ㅣ" if c == "e" else "ㅜ"); i += 1; continue
            vowel(PLAIN[c]); i += 1; continue
        if c == "y":
            if is_vowel(i + 1):
                if state["onset"] is None: state["onset"] = "ㅇ"
                state["glide"] = "y"
            else: vowel("ㅣ")
            i += 1; continue
        if c == "w":
            if is_vowel(i + 1):
                flush(); state["onset"] = "ㅇ"; state["glide"] = "w"
            else: vowel("ㅜ")
            i += 1; continue
        if c == "h":
            i += 1; continue
        # a doubled letter is said once; rr and ss have a sound of their own
        if nxt == c and c not in "rs":
            i += 1; continue
        before_vowel = vowel_like(i + 1) or (nxt == "h" and vowel_like(i + 2) and c not in "cln")
        if c == "c" and nxt == "h":
            if vowel_like(i + 2): onset("ㅅ", "y")
            else: onset("ㅋ")                                            # Christian
            i += 2; continue
        if c == "l" and nxt == "h" and vowel_like(i + 2):
            coda("ㄹ"); onset("ㄹ", "y"); i += 2; continue
        if c == "n" and nxt == "h" and vowel_like(i + 2):
            onset("ㄴ", "y"); i += 2; continue
        if c == "s" and nxt == "h" and vowel_like(i + 2):
            onset("ㅅ", "y"); i += 2; continue
        if c in "cçkq":
            if c == "ç": onset("ㅅ")
            elif c == "c" and nxt in ("e", "i", "é", "y"): onset("ㅅ")
            elif c == "q" and nxt == "u" and is_vowel(i + 2):
                if at(i + 2) in ("e", "i", "é"): onset("ㅋ")
                else: onset("ㅋ", "w")
                i += 2; continue
            elif before_vowel: onset("ㅋ")
            elif nxt in ("l", "r") or nxt == "": lone("ㅋ")
            elif open_block(): coda("ㄱ")
            else: lone("ㅋ")
            i += 1; continue
        if c == "g":
            if nxt in ("e", "i", "é", "y"): onset("ㅈ")
            elif nxt == "u" and is_vowel(i + 2):
                if at(i + 2) in ("e", "i", "é"): onset("ㄱ")
                else: onset("ㄱ", "w")
                i += 2; continue
            elif before_vowel: onset("ㄱ")
            else: lone("ㄱ")
            i += 1; continue
        if c in "dt":
            soft = nxt in ("i", "y") and (nxt == "i" or y_is_vowel(i + 1)) or (nxt == "e" and weak_final(i + 1))
            if before_vowel: onset(("ㅈ" if c == "d" else "ㅊ") if soft else ("ㄷ" if c == "d" else "ㅌ"))
            else: lone("ㄷ" if c == "d" else "ㅌ")
            i += 1; continue
        if c == "l":
            if before_vowel:
                coda("ㄹ"); onset("ㄹ")
            elif at(i - 1) == "u" and open_block(): coda("ㄹ")           # Raul 하울
            else:
                flush(); blocks.append(["ㅇ", "ㅜ", None])                # Rafael 하파에우, Silva 시우바
            i += 1; continue
        if c == "m":
            if before_vowel: onset("ㅁ")
            elif nxt == "": coda("ㅇ")
            else: coda("ㅁ")
            i += 1; continue
        if c == "n":
            if before_vowel: onset("ㄴ")
            elif nxt == "" or (nxt == "s" and i + 2 == n): coda("ㅇ")
            elif nxt == "g" and not vowel_like(i + 2) and at(i + 2) != "u":
                coda("ㅇ"); i += 2; continue                             # Washington
            elif nxt in ("k", "q") or (nxt in ("c", "g") and at(i + 2) not in ("e", "i", "é", "h")): coda("ㅇ")
            else: coda("ㄴ")
            i += 1; continue
        if c == "r":
            double = nxt == "r"
            if double: i += 1
            first = i - (1 if double else 0)
            if vowel_like(i + 1) or (at(i + 1) == "h" and vowel_like(i + 2)):
                strong = first == 0 or double or at(first - 1) in ("n", "l", "s")
                onset("ㅎ" if strong else "ㄹ")
            else: lone("ㄹ")
            i += 1; continue
        if c == "s":
            doubled = nxt == "s"
            if doubled: i += 1; nxt = at(i + 1)
            if nxt == "c" and at(i + 2) in ("e", "i", "é"):
                onset("ㅅ"); i += 2; continue
            if vowel_like(i + 1):
                between = not doubled and i >= 1 and (at(i - 1) in VOWELS or at(i - 1) == "y")
                onset("ㅈ" if between else "ㅅ")
            elif nxt != "" and nxt in VOICED: lone("ㅈ")
            else: lone("ㅅ")
            i += 1; continue
        if c == "x":
            if vowel_like(i + 1): onset("ㅅ", "y")
            else:
                coda("ㄱ"); lone("ㅅ")
            i += 1; continue
        if c == "z":
            if vowel_like(i + 1): onset("ㅈ")
            elif nxt == "": lone("ㅅ")
            else: lone("ㅈ")
            i += 1; continue
        simple = {"b": "ㅂ", "p": "ㅍ", "f": "ㅍ", "v": "ㅂ", "j": "ㅈ"}
        if c in simple:
            if before_vowel: onset(simple[c])
            else: lone(simple[c])
            i += 1; continue
        i += 1
    flush()
    return "".join(compose(*b) for b in blocks[:MAX_BLOCKS])


if __name__ == "__main__":
    tests = """Pedro 페드루|Paulo 파울루|Gabriel 가브리에우|Rafael 하파에우|Miguel 미게우|Lucas 루카스|Matheus 마테우스|Guilherme 길례르미|Felipe 펠리피|Gustavo 구스타부|Rodrigo 호드리구|Bruno 브루누|Thiago 치아구|Tiago 치아구|Leonardo 레오나르두|Eduardo 에두아르두|Vinícius 비니시우스|Henrique 엔히키|Caio 카이우|Diego 지에구|Daniel 다니에우|Marcelo 마르셀루|André 안드레|Luiz 루이스|Carlos 카를루스|Fernando 페르난두|Ricardo 히카르두|Roberto 호베르투|Maria 마리아|Ana 아나|Júlia 줄리아|Beatriz 베아트리스|Larissa 라리사|Camila 카밀라|Letícia 레치시아|Mariana 마리아나|Gabriela 가브리엘라|Amanda 아만다|Bruna 브루나|Fernanda 페르난다|Juliana 줄리아나|Patrícia 파트리시아|Aline 알리니|Jéssica 제시카|Vitória 비토리아|Isabela 이자벨라|Alice 알리시|Helena 엘레나|Valentina 발렌치나|Sophia 소피아|Sofia 소피아|Laura 라우라|Manuela 마누엘라|Heloísa 엘로이자|Luiza 루이자|Cecília 세실리아|Lívia 리비아|Lorena 로레나|Giovanna 지오바나|Raquel 하케우|Renata 헤나타|Rebeca 헤베카|Rita 히타|Rosa 호자|Sérgio 세르지우|Jorge 조르지|José 조제|Joaquim 조아킹|Antônio 안토니우|Francisco 프란시스쿠|Marcos 마르쿠스|Vítor 비토르|Arthur 아르투르|Davi 다비|David 다비드|Bernardo 베르나르두|Heitor 에이토르|Murilo 무릴루|Samuel 사무에우|Benício 베니시우|Otávio 오타비우|Neymar 네이마르|Pelé 펠레|Ronaldinho 호나우지뉴|Ronaldo 호나우두|Kaká 카카|Romário 호마리우|Zico 지쿠|Rivaldo 히바우두|Sócrates 소크라치스|Garrincha 가힌샤|Silva 시우바|Santos 산투스|Xavier 샤비에르|Alexandre 알레샨드리|Vicente 비센치|Robson 호브송|William 윌리앙|Washington 와싱통|Cláudia 클라우지아|Flávia 플라비아|Carla 카를라|Tatiana 타치아나|Denise 데니지|Simone 시모니|Michele 미셸리|Ester 이스테르|Raul 하울|Israel 이즈하에우|Igor 이고르|Yuri 유리|Yasmin 야즈밍|Thaís 타이스|Moisés 모이제스|Jesus 제주스|Cauã 카우앙|Leandro 레안드루|Priscila 프리실라|Gisele 지젤리|Xuxa 슈샤|Chico 시쿠|Dunga 둥가|Carvalho 카르발류|Cunha 쿠냐|Ferreira 페헤이라|Sousa 소자|Gomes 고메스|Lopes 로페스|Neves 네베스|Chaves 샤베스|Alves 아우베스|Gonçalves 곤사우베스|Esteves 이스테베스|Soares 소아리스|Mendes 멘지스|Dias 지아스|Tavares 타바리스|Marcos 마르쿠스|Campos 캄푸스|Fernandes 페르난지스|Domingos 도밍구스|Branco 브랑쿠|Ângelo 안젤루|Léo 레우|Theo 테우|Noah 노아|Kevin 케빙|Emanuel 에마누에우|Vanessa 바네사|Sabrina 사브리나|Natália 나탈리아|Isadora 이자도라|Clara 클라라|Lara 라라|Enzo 엔주|Lorenzo 로렌주|Anthony 안토니|Bento 벤투|Victor 빅토르|Isaac 이자크|Barros 바후스|Larissa 라리사|Vanessa 바네사|Wesley 웨즐레이|Jefferson 제페르송|Anderson 안데르송|Emerson 에메르송|Edson 에드송|Nelson 네우송|Wilson 위우송|Milton 미우통|Rui 후이|Caue 카우이|Ayrton 아이르통|Hugo 우구|Otto 오투|Paola 파올라|Ivan 이방|Ruan 후앙|Luan 루앙|Alan 알랑|Renan 헤낭|Natan 나탕|Jonas 조나스|Elias 엘리아스|Tomás 토마스|Inês 이네스|Kauê 카우에|Zé 제|Taís 타이스|Luís 루이스|Agnes 아그니스|Wagner 와그네르|Christian 크리스치앙|Guimarães 기마랑이스|João 조앙"""
    bad = 0
    for t in tests.split("|"):
        raw, want = t.rsplit(" ", 1)
        got = portuguese(portuguese_key(raw))
        if got != want: bad += 1; print("DIFF", raw, portuguese_key(raw), "want", want, "got", got)
    print(len(tests.split("|")), "cases,", bad, "differ")
