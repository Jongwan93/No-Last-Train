"""글씨가 있는 그림들의 영어판을 한 장(assets/art/sign_en.png)에 모아요. 게임을 영어로 두면 art.gd가 같은 이름의 그림을 이것으로 바꿔 써요.
  python tools/art/english.py assets/art
글씨를 쓰는 함수들을 한 번은 그대로, 한 번은 한글을 영어로 바꿔서 부르고, 달라진 그림만 담아요. 간판이나 이름을 더하면 다시 돌리면 돼요.
번역은 lang/en*.json(게임의 글)과 lang/signs_en.txt(그림에만 있는 글)에서 읽어요. 절의 현판 같은 한자는 그대로 둬요."""
import glob, json, os, re, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import air, base, facades, harbor, interiors, labs, metro, plant, ride, sewers, shops, town, town_walls, writing
from facades import Q, Face

HANGUL = re.compile("[가-힣]")
LATIN = "C:/Windows/Fonts/bahnschrift.ttf"
TALL = 1.16                     # 한글과 키를 맞추려고 로마자를 이만큼 키워요
missing = set()


def load():
    book = {}
    for f in sorted(glob.glob("lang/en*.json")):
        book.update(json.load(open(f, encoding="utf-8")))
    for l in open("lang/signs_en.txt", encoding="utf-8"):
        if "=" in l:
            k, v = l.rstrip("\r\n").split("=", 1)
            book[k] = v
    return book


BOOK = load()
TAILS = {"국제공항": "International Airport", "야구장": "Ballpark", "농구장": "Arena", "축구장": "Stadium", "하키장": "Ice Arena", "중앙역": "Central Station",
         "초등학교": "Elementary", "중학교": "Middle School", "고등학교": "High School"}


def title(s):
    """간판은 낱말마다 큰 글자로"""
    small = {"of", "the", "and", "in", "on", "at", "to", "a", "for", "by", "from"}
    return " ".join(w if i and w in small else w[:1].upper() + w[1:] for i, w in enumerate(s.split(" ")))


def tr(s):
    if s in BOOK:
        return title(BOOK[s])
    head, _, tail = s.rpartition(" ")
    if tail in TAILS and head:
        return tr(head) + " " + TAILS[tail]
    parts = s.split(" ")
    for i in range(len(parts) - 1, 0, -1):          # 도시 이름 + 팀 이름처럼 이어 붙인 것
        a, b = " ".join(parts[:i]), " ".join(parts[i:])
        if a in BOOK and b in BOOK:
            return title(BOOK[a]) + " " + title(BOOK[b])
    missing.add(s)
    return s


def runs(s, size):
    """로마자와 한자를 갈라 저마다의 글꼴로 [(글, 글꼴, 너비)]"""
    out = []
    for m in re.finditer(r"[\u3400-\u9fff]+|[^\u3400-\u9fff]+", s):
        if re.match(r"[\u3400-\u9fff]", m[0]):
            f = FONT0(facades.FONT, max(1, round(size)))
        else:
            f = FONT0(LATIN, max(1, round(size * TALL))); f.set_variation_by_name("Bold Condensed")
        out.append((m[0], f, LEN0(f, m[0])))
    return out


FONT0, LEN0 = ImageFont.truetype, ImageFont.FreeTypeFont.getlength
TEXT0, BOX0, WIDE0 = ImageDraw.ImageDraw.text, ImageDraw.ImageDraw.textbbox, ImageDraw.ImageDraw.textlength
CAP = 0.7 * TALL


def wide_of(s, size):
    return sum(w for _, _, w in runs(s, size))


def text(self, xy, s, fill=None, font=None, anchor=None, **more):
    if not HANGUL.search(s):
        return TEXT0(self, xy, s, fill=fill, font=font, anchor=anchor, **more)
    s, size, how = tr(s), float(font.size), (anchor or "la")
    room = self.im.size[0]
    room = {"m": 2 * min(xy[0], room - xy[0]), "l": room - xy[0], "r": xy[0]}[how[0]] * 0.97
    wide = wide_of(s, size)
    if wide > room:
        size *= room / wide; wide = wide_of(s, size)
    x = xy[0] - {"m": wide / 2, "l": 0, "r": wide}[how[0]]
    y = xy[1] + size * CAP * {"m": 0.5, "a": 1.0}[how[1]]
    for bit, f, w in runs(s, size):
        TEXT0(self, (x, y), bit, fill=fill, font=f, anchor="ls")
        x += w


def bbox(self, xy, s, font=None, **more):
    if not HANGUL.search(s):
        return BOX0(self, xy, s, font=font, **more)
    return (xy[0], xy[1], xy[0] + wide_of(tr(s), font.size), xy[1] + font.size * CAP)


def upright(w, h, s, size, back, ink):
    """위에서 아래로 읽게 눕힌 글씨 한 장 (게임 픽셀 w x h)"""
    im = Image.new("RGB", (h * Q, w * Q), back)
    d = ImageDraw.Draw(im)
    size *= Q
    size *= min(1.0, (h - 4) * Q / wide_of(s, size))
    x, y = (h * Q - wide_of(s, size)) / 2, w * Q / 2 + size * CAP / 2
    for bit, f, wide in runs(s, size):
        TEXT0(d, (x, y), bit, fill=ink, font=f, anchor="ls")
        x += wide
    return np.asarray(im.transpose(Image.ROTATE_270), np.float32)


def blade(words, back, ink):
    """벽에서 튀어나온 세로 간판: 한 자씩 쌓지 않고 글을 눕혀요"""
    if not HANGUL.search(words):
        return BLADE0(words, back, ink)
    h = max(54, len([c for c in words if c != " "][:6]) * 10 + 4)
    f = Face(13, h, clear=True)
    f.a[..., :3] = upright(13, h, tr(words), 8.4, "#" + back, "#" + ink); f.a[..., 3] = 255
    f.rect(0, 0, 13, 0.6, "1a1c1e"); f.rect(0, h - 0.6, 13, h, "1a1c1e"); f.rect(0, 0, 0.5, h, "1a1c1e"); f.rect(12.5, 0, 13, h, "1a1c1e")
    return f.out()


def pair(f, word):
    facades.text(f, 16, 30.4, {"수학": "MATH", "영어": "ENGLISH", "국어": "KOREAN", "과학": "SCIENCE", "논술": "ESSAYS", "입시": "EXAMS"}[word], 6.2 if word != "수학" else 9, "ffffff")


def strip(f, x, s):
    im = upright(5, 17, {"김밥": "ROLLS", "국밥": "SOUP", "라면": "RAMEN", "돈까": "CUTLET"}[s], 4.2, "#ff00ff", "#2a1c14")
    ink = np.clip(np.abs(im - np.array([255, 0, 255], np.float32)).sum(axis=2) / 400, 0, 1)[..., None]
    y0, x0 = round(15 * Q), round((x - 2.5) * Q)
    part = f.a[y0:y0 + im.shape[0], x0:x0 + im.shape[1], :3]
    part[:] = part * (1 - ink) + np.array([42, 28, 20], np.float32) * ink


BLADE0 = facades.blade


def everything():
    out = {}
    flat = {}
    for table in (facades.SIGNS, facades.MORE_SIGNS, facades.CIVIL_SIGNS, town.SIGNS, plant.SIGNS):
        flat.update(facades.signs(table))
    for name in ("tutor",):
        flat.update(facades.one_style(name))
    flat.update(town.welcome()); flat.update(town_walls.screens())
    flat["plate_56"] = metro.plate("포그헤이븐", True)
    for name in ("eat", "grill", "classroom", "hosp"):
        flat.update(interiors.one(name))
    out.update({k: (v, 0, 0, 2) for k, v in flat.items()})
    out.update({k: v for k, v in metro.all_of().items() if k != "plate_56"})
    out.update({k: v if isinstance(v, tuple) else (v, 0, 0, 2) for k, v in sewers.all_of().items()})
    out.update(labs.all_of())
    out.update(shops.all_of())
    paint = writing.all_of()
    out.update({k: v for k, v in paint.items() if k in {"t_" + w for w in writing.WORDS} or "paper" in k})
    for mod in (air, base, harbor, ride):
        out.update(mod.words())
    return out


if __name__ == "__main__":
    out = sys.argv[1]
    before = everything()
    ImageDraw.ImageDraw.text, ImageDraw.ImageDraw.textbbox = text, bbox
    ImageDraw.ImageDraw.textlength = lambda self, s, font=None, **more: wide_of(tr(s), font.size) if HANGUL.search(s) else WIDE0(self, s, font=font, **more)
    ImageFont.FreeTypeFont.getlength = lambda self, s, *a, **more: wide_of(tr(s), self.size) if HANGUL.search(s) else LEN0(self, s, *a, **more)
    facades.blade, facades.pair, interiors.strip = blade, pair, strip
    writing.WORDS = {k: tr(v) if HANGUL.search(v) else v for k, v in writing.WORDS.items()}
    shops.LATIN = True
    after = everything()
    things = {k: v for k, v in after.items() if k not in before or v[0].shape != before[k][0].shape or not np.array_equal(v[0], before[k][0])}
    # 지금 쓰는 그림과 자리가 어긋나지 않았는지
    now = {}
    for f in glob.glob(out + "/*.json"):
        if "sign_en" in f: continue
        d = json.load(open(f, encoding="utf-8")); d = d.get("@", d)
        now.update({k: v for k, v in d.items() if isinstance(v, list) and len(v) == 7})
    print("게임에 없는 이름", [k for k in things if k not in now][:20])
    print("크기가 달라진 원본", [k for k in things if k in now and (now[k][2], now[k][3]) != before[k][0].shape[1::-1]][:20])
    print("번역 없음", sorted(missing))
    things = {k: v for k, v in things.items() if k in now}
    WIDE, GAP, UNIT = 4096, 4, 4
    top = np.zeros(WIDE // UNIT, np.int64)
    spots = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], k)):
        h, w = (-(-(n + GAP * 2) // UNIT) for n in things[name][0].shape[:2])
        high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
        x = int(high.argmin())
        spots[name] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
        top[x:x + w] = high[x] + h
    sheet = np.zeros((-(-int(top.max()) * UNIT // 64) * 64, WIDE, 4), np.uint8)
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        if name.startswith(("fac_", "in_")):
            sheet[py - GAP:py + h + GAP, px - GAP:px + w + GAP] = np.pad(im, ((GAP, GAP), (GAP, GAP), (0, 0)), "edge")
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/sign_en.png", optimize=True)
    json.dump(book, open(out + "/sign_en.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/sign_en.png") / 1e6, 1), "MB")
