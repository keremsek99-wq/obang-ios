#!/usr/bin/env python3
"""Builds the six App Store screenshots per language from raw simulator captures.

    python3 AppStore/screenshots/generate.py <folder with the raw captures> [output folder]

The raw captures come from scripts/screenshots.sh (the "store" pass on the 6.9-inch simulator), published by the
Screenshots workflow on the branch shots/latest under shots/store/. Output: 1320 x 2868 PNG without alpha, the
6.9-inch size App Store Connect asks for, in AppStore/screenshots/<locale>/.

Every phone in a frame holds a real capture of the app. What is drawn here is the frame around it: the caption,
the background, Obang, and a few enlarged pieces of the same screens (the seal, letter tiles, the stamp).
No ratings, download counts, prices or awards are drawn.

Needs Pillow and a Korean font: Noto Sans CJK on Linux or Apple SD Gothic Neo on macOS.
"""
import json
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
W, H = 1320, 2868
U = 6  # pixels per design unit while drawing (440 x 956 units, drawn at 2x and scaled down for clean edges)

INK, PAPER, GRAY = (0x16, 0x14, 0x0F), (0xF4, 0xF1, 0xEA), (0x5E, 0x59, 0x4F)
RED, BLUE, YELLOW, WHITE, VOWEL = (0xC4, 0x32, 0x1E), (0x2A, 0x4F, 0xD0), (0xF2, 0xB7, 0x05), (255, 255, 255), (0xE9, 0xE4, 0xD8)

LATIN = os.path.join(ROOT, "Obang", "Fonts", "SpaceGrotesk.ttf")
KOREAN_CANDIDATES = [
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Black.ttc",
    "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc",
    "/System/Library/Fonts/AppleSDGothicNeo.ttc",
]


def latin(size, weight=700):
    font = ImageFont.truetype(LATIN, int(size))
    font.set_variation_by_axes([weight])
    return font


def _korean_face():
    for path in KOREAN_CANDIDATES:
        if not os.path.exists(path):
            continue
        best = None
        for index in range(0, 24):
            try:
                name = ImageFont.truetype(path, 40, index=index).getname()
            except Exception:
                break
            family, style = name[0], name[1] or ""
            if "CJK" in family and "KR" not in family:
                continue
            if "Mono" in family:
                continue
            score = {"Black": 4, "Heavy": 4, "ExtraBold": 3, "Bold": 2}.get(style, 0)
            if best is None or score > best[0]:
                best = (score, index)
        if best:
            return path, best[1]
    sys.exit("No Korean font found. Install Noto Sans CJK or run on macOS.")


KOREAN_PATH, KOREAN_INDEX = _korean_face()


def korean(size):
    return ImageFont.truetype(KOREAN_PATH, int(size), index=KOREAN_INDEX)


def is_hangul(ch):
    return "\u3131" <= ch <= "\u318E" or "\uAC00" <= ch <= "\uD7A3"


def runs(text):
    """Splits text into runs of Korean and of everything else."""
    out = []
    for ch in text:
        kind = is_hangul(ch)
        if out and out[-1][0] == kind:
            out[-1][1] += ch
        else:
            out.append([kind, ch])
    return out


def text_width(text, size, weight=700, tracking=0.0):
    total = 0.0
    for kind, part in runs(text):
        font = korean(size * 1.02) if kind else latin(size, weight)
        total += font.getlength(part) + tracking * size * len(part)
    return total


def draw_text(draw, xy, text, size, fill, weight=700, tracking=0.0):
    """Left-aligned text with the top of the line at y. Korean runs use the Korean face."""
    x, y = xy
    for kind, part in runs(text):
        if kind:
            font = korean(size * 1.02)
            draw.text((x, y + size * 0.74), part, font=font, fill=fill, anchor="ls")
            x += font.getlength(part)
        else:
            font = latin(size, weight)
            if tracking:
                for ch in part:
                    draw.text((x, y + size * 0.74), ch, font=font, fill=fill, anchor="ls")
                    x += font.getlength(ch) + tracking * size
            else:
                draw.text((x, y + size * 0.74), part, font=font, fill=fill, anchor="ls")
                x += font.getlength(part)
    return x


def balanced(text, size, weight, max_width):
    """Wraps text to the fewest lines that fit, then evens out the line lengths."""
    words = text.split(" ")
    lines, line = [], ""
    for word in words:
        trial = (line + " " + word).strip()
        if text_width(trial, size, weight) <= max_width or not line:
            line = trial
        else:
            lines.append(line)
            line = word
    lines.append(line)
    if len(lines) == 2:
        best = None
        for cut in range(1, len(words)):
            a, b = " ".join(words[:cut]), " ".join(words[cut:])
            wa, wb = text_width(a, size, weight), text_width(b, size, weight)
            if wa <= max_width and wb <= max_width and (best is None or abs(wa - wb) < best[0]):
                best = (abs(wa - wb), [a, b])
        if best:
            lines = best[1]
    return lines


def rounded(size, radius, fill, outline=None, width=0):
    layer = Image.new("RGBA", (int(size[0]), int(size[1])), (0, 0, 0, 0))
    ImageDraw.Draw(layer).rounded_rectangle([0, 0, size[0] - 1, size[1] - 1], radius=radius, fill=fill, outline=outline, width=int(width))
    return layer


def shadow_of(layer, blur, opacity, grow=0):
    alpha = layer.split()[3]
    pad = int(blur * 3 + grow)
    base = Image.new("L", (layer.width + 2 * pad, layer.height + 2 * pad), 0)
    base.paste(alpha, (pad, pad))
    base = base.filter(ImageFilter.GaussianBlur(blur)).point(lambda v: int(v * opacity))
    out = Image.new("RGBA", base.size, (22, 20, 15, 0))
    out.putalpha(base)
    return out, pad


def place(canvas, layer, left, top, angle=0, shadow=None):
    """Pastes a layer with its top-left at (left, top) in design units, turned about its centre."""
    x, y = int(left * U), int(top * U)
    if shadow:
        blur, opacity, dy = shadow
        sh, pad = shadow_of(layer, blur * U, opacity)
        if angle:
            sh = sh.rotate(angle, resample=Image.BICUBIC, expand=True)
        cx, cy = x + layer.width // 2, y + layer.height // 2 + int(dy * U)
        canvas.alpha_composite(sh, (cx - sh.width // 2, cy - sh.height // 2))
    if angle:
        turned = layer.rotate(angle, resample=Image.BICUBIC, expand=True)
        cx, cy = x + layer.width // 2, y + layer.height // 2
        canvas.alpha_composite(turned, (cx - turned.width // 2, cy - turned.height // 2))
    else:
        canvas.alpha_composite(layer, (x, y))


def safe_composite(canvas, layer, pos):
    canvas.alpha_composite(layer, pos)


def mascot(size, mouth="calm"):
    """Obang: a red stamp with a black handle, two ㅇ for eyes and a letter for a mouth."""
    s = int(size * U)
    u = s / 96
    layer = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    d.rounded_rectangle([35 * u, 4 * u, 61 * u, 28 * u], radius=9 * u, fill=INK)
    d.rounded_rectangle([10 * u, 22 * u, 86 * u, 90 * u], radius=21 * u, fill=RED)
    d.rounded_rectangle([17 * u, 29 * u, 79 * u, 83 * u], radius=15 * u, outline=PAPER, width=max(1, int(2.5 * u)))
    pen = max(2, int(4.5 * u))
    for cx in (35, 61):
        d.ellipse([(cx - 8.7) * u, (51 - 8.7) * u, (cx + 8.7) * u, (51 + 8.7) * u], outline=PAPER, width=pen)

    def stroke(points):
        pts = [(x * u, y * u) for x, y in points]
        d.line(pts, fill=PAPER, width=pen, joint="curve")
        for x, y in pts:
            d.ellipse([x - pen / 2, y - pen / 2, x + pen / 2, y + pen / 2], fill=PAPER)

    if mouth == "calm":
        stroke([(41, 71), (48, 62), (55, 71)])
    elif mouth == "wow":
        d.rounded_rectangle([40 * u, 59 * u, 56 * u, 74 * u], radius=3 * u, outline=PAPER, width=pen)
    elif mouth == "flat":
        stroke([(40, 67), (56, 67)])
    else:
        stroke([(42, 60), (42, 72), (54, 72), (54, 60)])
        stroke([(42, 66), (54, 66)])
    return layer


def tile(ch, size, fill, fg, border=INK):
    s = int(size * U)
    layer = rounded((s, s), int(s * 0.27), fill, outline=border, width=max(2, int(2.5 * U)))
    d = ImageDraw.Draw(layer)
    font = korean(s * 0.52)
    d.text((s / 2, s / 2), ch, font=font, fill=fg, anchor="mm")
    return layer


def seal_layer(hangul):
    w, h = 236 * U, 468 * U
    layer = rounded((w, h), 28 * U, RED)
    d = ImageDraw.Draw(layer)
    inset = 12 * U
    d.rounded_rectangle([inset, inset, w - inset, h - inset], radius=18 * U, outline=PAPER, width=int(3.5 * U))
    size = 132 * U
    font = korean(size)
    step = 140 * U
    top = h / 2 - step * (len(hangul) - 1) / 2
    for i, ch in enumerate(hangul):
        d.text((w / 2, top + i * step), ch, font=font, fill=WHITE, anchor="mm")
    return layer


def phone(capture_path, bezel=INK):
    """A plain dark frame around a real capture of the app."""
    shot = Image.open(capture_path).convert("RGB")
    inner_w = int(332 * U)
    inner_h = int(inner_w * shot.height / shot.width)
    shot = shot.resize((inner_w, inner_h), Image.LANCZOS)
    edge = 9 * U
    outer = rounded((inner_w + 2 * edge, inner_h + 2 * edge), 52 * U, bezel)
    mask = Image.new("L", (inner_w, inner_h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, inner_w - 1, inner_h - 1], radius=43 * U, fill=255)
    outer.paste(shot, (edge, edge), mask)
    return outer


def caption(canvas, lines, sub, fg, subfg, size=54, max_width=376, sub_width=340, sub_top=0):
    d = ImageDraw.Draw(canvas)
    px = size * U
    widest = max(text_width(line, px, 700, -0.04) for line in lines)
    if widest > max_width * U:
        px = px * max_width * U / widest
    y = 64 * U
    for line in lines:
        draw_text(d, (32 * U, y), line, px, fg, 700, -0.04)
        y += px
    y = max(y + 14 * U, sub_top * U)
    sub_px = 20 * U
    # A line break written in captions.json is kept; otherwise the lines are evened out.
    for line in (sub.split("\n") if "\n" in sub else balanced(sub, sub_px, 500, sub_width * U)):
        draw_text(d, (32 * U, y), line, sub_px, subfg, 500)
        y += sub_px * 1.3
    return y / U


def new_canvas(bg):
    return Image.new("RGBA", (440 * U, 956 * U), bg + (255,))


SEAL_LEFT, SEAL_TOP = 236, 282

TEXT = {
    "en": {
        "label": "YOUR NAME", "speech": ["Stamped.", "It's official."], "equals": "= coffee",
        "ink": ["2 letters are", "low on ink."], "stamp": ["ONE-TIME", "NO SUBSCRIPTION"],
    },
    "es": {
        "label": "TU NOMBRE", "speech": ["Sellado.", "Es oficial."], "equals": "= café",
        "ink": ["A 2 letras les", "queda poca tinta."], "stamp": ["PAGO ÚNICO", "SIN SUSCRIPCIÓN"],
    },
}


def frame1(cap, t):
    c = new_canvas(PAPER)
    caption(c, cap[:2], cap[2], INK, GRAY, size=62)
    d = ImageDraw.Draw(c)
    draw_text(d, (32 * U, 296 * U), t["label"], 12 * U, GRAY, 700, 0.12)
    pill = rounded((178 * U, 60 * U), 18 * U, WHITE, outline=INK, width=int(2.5 * U))
    draw_text(ImageDraw.Draw(pill), (18 * U, 18 * U), "Sofia", 24 * U, INK)
    place(c, pill, 32, 318)
    rows = [("so", "ㅅ", WHITE, INK, "ㅗ"), ("pi", "ㅍ", YELLOW, INK, "ㅣ"), ("a", "ㅇ", INK, PAPER, "ㅏ")]
    y = 408
    for roman, consonant, fill, fg, vowel in rows:
        draw_text(d, (32 * U, (y + 13) * U), roman, 26 * U, INK)
        place(c, tile(consonant, 52, fill, fg), 80, y)
        place(c, tile(vowel, 52, VOWEL, INK), 142, y)
        y += 68
    place(c, seal_layer("소피아"), SEAL_LEFT, SEAL_TOP, angle=5, shadow=(14, 0.45, 18))
    place(c, mascot(116, "happy"), 24, 726)
    bubble = rounded((150 * U, 62 * U), 18 * U, WHITE, outline=INK, width=int(2.5 * U))
    bd = ImageDraw.Draw(bubble)
    draw_text(bd, (16 * U, 11 * U), t["speech"][0], 18 * U, INK)
    draw_text(bd, (16 * U, 32 * U), t["speech"][1], 18 * U, INK)
    place(c, bubble, 146, 754, angle=2)
    strip_top = (956 - 84) * U
    d.rectangle([0, strip_top - 3 * U, 440 * U, strip_top], fill=INK)
    for i, (ch, fill, fg) in enumerate([("ㄱ", BLUE, PAPER), ("ㄴ", RED, PAPER), ("ㅁ", YELLOW, INK), ("ㅅ", WHITE, INK), ("ㅇ", INK, PAPER)]):
        d.rectangle([i * 88 * U, strip_top, (i + 1) * 88 * U, 956 * U], fill=fill)
        d.text(((i + 0.5) * 88 * U, strip_top + 42 * U), ch, font=korean(40 * U), fill=fg, anchor="mm")
    return c


def frame2(cap, t, raw, lang):
    c = new_canvas(YELLOW)
    caption(c, cap[:2], cap[2], INK, (0x4A, 0x3A, 0x00), sub_width=262)
    # The seal runs on from the first frame, so the first two read as one picture in search results.
    place(c, seal_layer("소피아"), SEAL_LEFT - 440, SEAL_TOP, angle=5, shadow=(14, 0.45, 18))
    place(c, mascot(104, "wow"), 306, 236)
    place(c, phone(os.path.join(raw, f"{lang}-derive.png")), 45, 306, shadow=(16, 0.5, 26))
    card = rounded((284 * U, 98 * U), 28 * U, PAPER, outline=INK, width=3 * U)
    x = 14
    for i, ch in enumerate("ㄱㅋㄲ"):
        card.alpha_composite(tile(ch, 70, BLUE, PAPER), (x * U, 14 * U))
        x += 70
        if i < 2:
            ad = ImageDraw.Draw(card)
            mid = 49 * U
            ad.line([((x + 6) * U, mid), ((x + 24) * U, mid)], fill=INK, width=3 * U)
            ad.line([((x + 17) * U, mid - 7 * U), ((x + 24) * U, mid), ((x + 17) * U, mid + 7 * U)], fill=INK, width=3 * U, joint="curve")
            x += 30
    place(c, card, 78, 842, angle=4, shadow=(10, 0.5, 14))
    return c


def frame3(cap, t, raw, lang):
    c = new_canvas(BLUE)
    caption(c, cap[:2], cap[2], PAPER, (0xDD, 0xE3, 0xFA))
    place(c, phone(os.path.join(raw, f"{lang}-build.png")), 45, 306, angle=3, shadow=(16, 0.55, 26))
    word_px, rest_px = 46 * U, 24 * U
    width = text_width("커피", word_px) + 12 * U + text_width(t["equals"], rest_px)
    card = rounded((int(width + 44 * U), 82 * U), 26 * U, WHITE, outline=INK, width=3 * U)
    cd = ImageDraw.Draw(card)
    x = draw_text(cd, (22 * U, 16 * U), "커피", word_px, INK)
    draw_text(cd, (x + 12 * U, 34 * U), t["equals"], rest_px, INK)
    place(c, card, 440 - 36 - card.width / U, 804, angle=-5, shadow=(10, 0.6, 14))
    return c


def frame4(cap, t, raw, lang):
    c = new_canvas(INK)
    caption(c, cap[:2], cap[2], PAPER, (0xCF, 0xC9, 0xBB))
    place(c, phone(os.path.join(raw, f"{lang}-map.png"), bezel=(0x3A, 0x37, 0x2F)), 45, 352, shadow=(16, 0.6, 26))
    line_px = 20 * U
    width = max(text_width(line, line_px) for line in t["ink"])
    chip = rounded((int(width + 98 * U), 78 * U), 26 * U, PAPER, outline=INK, width=3 * U)
    chip.alpha_composite(mascot(56, "flat"), (12 * U, 11 * U))
    cd = ImageDraw.Draw(chip)
    draw_text(cd, (78 * U, 16 * U), t["ink"][0], line_px, INK)
    draw_text(cd, (78 * U, 40 * U), t["ink"][1], line_px, INK)
    place(c, chip, 34, 852, angle=3, shadow=(10, 0.8, 12))
    return c


def frame5(cap, t, raw, lang):
    c = new_canvas(RED)
    caption(c, cap[:2], cap[2], PAPER, (0xF8, 0xDD, 0xD6))
    place(c, phone(os.path.join(raw, f"{lang}-write.png")), 45, 306, angle=-3, shadow=(16, 0.5, 26))
    return c


def frame6(cap, t, raw, lang):
    c = new_canvas(PAPER)
    # The second line of text starts below Obang, whatever size the headline came out at.
    caption(c, cap[:2], cap[2], INK, GRAY, size=62, max_width=252, sub_width=376, sub_top=190)
    place(c, mascot(120, "flat"), 296, 58)
    place(c, phone(os.path.join(raw, f"{lang}-paywall.png")), 45, 414, shadow=(16, 0.4, 26))
    big, small = 26 * U, 13 * U
    width = max(text_width(t["stamp"][0], big, 700, 0.1), text_width(t["stamp"][1], small, 700, 0.14))
    stamp = rounded((int(width + 44 * U), 74 * U), 12 * U, PAPER, outline=RED, width=4 * U)
    sd = ImageDraw.Draw(stamp)
    draw_text(sd, ((stamp.width - text_width(t["stamp"][0], big, 700, 0.1)) / 2 + 0.05 * big, 12 * U), t["stamp"][0], big, RED, 700, 0.1)
    draw_text(sd, ((stamp.width - text_width(t["stamp"][1], small, 700, 0.14)) / 2 + 0.07 * small, 46 * U), t["stamp"][1], small, RED, 700, 0.14)
    place(c, stamp, 440 - 22 - stamp.width / U, 352, angle=8, shadow=(8, 0.4, 10))
    return c


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    raw = sys.argv[1]
    out = sys.argv[2] if len(sys.argv) > 2 else HERE
    captions = json.load(open(os.path.join(HERE, "captions.json"), encoding="utf-8"))
    for locale, lang in (("en-US", "en"), ("es-MX", "es")):
        caps, t = captions[locale], TEXT[lang]
        frames = [
            frame1(caps[0], t),
            frame2(caps[1], t, raw, lang),
            frame3(caps[2], t, raw, lang),
            frame4(caps[3], t, raw, lang),
            frame5(caps[4], t, raw, lang),
            frame6(caps[5], t, raw, lang),
        ]
        folder = os.path.join(out, locale)
        os.makedirs(folder, exist_ok=True)
        for number, frame in enumerate(frames, start=1):
            final = frame.convert("RGB").resize((W, H), Image.LANCZOS)
            path = os.path.join(folder, f"{number:02d}.png")
            final.save(path, optimize=True)
            print(path, final.size)


if __name__ == "__main__":
    main()
