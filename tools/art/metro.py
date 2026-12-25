"""지하철 그림: 역과 터널의 벽(한 칸 32 x 높이 72), 역 이름판, 노선도, 표시등. animals.py가 둘째 그림에 모아요.
도구는 facades.py와 interiors.py의 것을 같이 써요.   혼자 돌리면 한눈에 보는 그림을 만들어요: python metro.py 저장할파일.png"""
import re

import numpy as np
from PIL import Image, ImageDraw, ImageFont

from facades import FONT, Q, Face, plain, rgb, text
from interiors import H, W, tiles

LINE = "e2762c"
SUBS = ["역", "중앙역", "서문역", "동문역", "북문역", "남문역"]


def grime(f, k, r):
    """위에서 흘러내린 때와 아래쪽에 낀 먼지"""
    for _ in range(4):
        x = r.random() * W
        f.shade(x, r.random() * 20, x + 0.8 + r.random() * 2.4, 40 + r.random() * 30, 1 - k * r.random())
    f.shade(0, 54, W, H, 1.0, 1 - k * 1.3)


def metro(f, v):
    """역의 벽: 작은 타일에 주황 띠, 아래는 짙은 돌"""
    r = np.random.default_rng(v + 11)
    tiles(f, 0, 0, W, H, "d9dbd4", 4.0, 0.86, 0.06)
    f.rect(0, 0, W, 5, "5c6164"); f.shade(0, 0, W, 5, 0.7, 1.1)
    f.rect(0, 10, W, 14.6, LINE); f.shade(0, 14.6, W, 15.1, 0.7); f.shade(0, 10, W, 10.5, 1.2)
    f.rect(0, 58, W, H, "5b5f61"); plain(f, 0.02); f.shade(0, 57.6, W, 58.2, 1.4); f.shade(0, 58.2, W, 58.8, 0.6)
    if v == 1:                                  # 떨어져 나간 타일
        for _ in range(7):
            x, y = int(r.random() * 8) * 4, 20 + int(r.random() * 8) * 4
            f.rect(x + 0.3, y + 0.3, x + 4, y + 4, "8d877b"); f.shade(x + 0.3, y + 0.3, x + 4, y + 1, 0.6)
    elif v == 2:                                # 광고판
        f.shade(4.6, 20.6, 28.8, 53.4, 0.6); f.rect(4, 20, 28, 52, "b9bdbe"); f.rect(5, 21, 27, 51, "27384a")
        f.poly([(5, 51), (12, 33), (17, 42), (21, 30), (27, 51)], "d8944a"); f.rect(7, 23.5, 22, 26, "f0ece0"); f.rect(7, 27.5, 18, 28.6, "c9c4b6", 0.8)
    elif v == 3:                                # 소화전
        f.rect(6, 34, 26, 58, "8f2a22"); f.shade(6, 34, 26, 35, 1.4); f.rect(7, 35, 25, 57, "a8332a"); text(f, 16, 40, "소화전", 5, "f4ece0"); f.rect(22, 47, 23.4, 50, "d9d4c8")
    grime(f, 0.2, r)


def tunnel(f, v):
    """터널의 벽: 콘크리트에 줄지은 전선, 물이 스민 자국"""
    r = np.random.default_rng(v + 31)
    f.rect(0, 0, W, H, "77736c"); f.speckle(0.09, 1.2); plain(f, 0.08)
    f.shade(0, 0, 0.7, H, 0.62); f.shade(0.7, 0, 1.3, H, 1.18)
    for y in (24, 48):
        f.shade(0, y, W, y + 0.6, 0.72)
    for i, (y, c) in enumerate(((15, "2b2c2e"), (17.6, "33302c"), (20.2, "26282b"), (30, "4a3a30"))):
        f.shade(0, y + 1.6, W, y + 2.8, 0.7); f.rect(0, y, W, y + 1.7, c); f.shade(0, y, W, y + 0.5, 1.5)
    for x in (8, 24):
        f.rect(x, 13, x + 1.2, 33, "8a8f92"); f.shade(x + 1.2, 13, x + 2, 33, 0.7)
    if v == 1:                                  # 벽등 (꺼져 있음)
        f.rect(12, 36, 20, 41, "3a3d40"); f.rect(13, 37, 19, 40, "b8b8a6"); f.shade(12, 41, 20, 42, 0.6)
    elif v == 2:                                # 거리 표지
        f.rect(11, 38, 22, 48, "e4e0d2"); text(f, 16.5, 43, "K7", 7, "23262a"); f.shade(11, 47.4, 22, 48, 0.6)
    elif v == 3:                                # 신호 상자
        f.rect(9, 36, 23, 56, "56605a"); f.shade(9, 36, 23, 37, 1.35); f.shade(15.7, 37, 16.3, 56, 0.6); f.rect(18, 45, 19.2, 48, "c9c4b0")
    for _ in range(3):                          # 허옇게 스민 물자국
        x = r.random() * 28
        f.rect(x, 24 + r.random() * 6, x + 0.6 + r.random() * 1.6, 50 + r.random() * 20, "b9b4a4", 0.16)
    grime(f, 0.34, r)


def board(w, h, back):
    f = Face(w, h)
    f.rect(0, 0, w, h, back)
    return f


def fit(words, size, wide):
    while ImageFont.truetype(FONT, round(size * Q)).getlength(words) > wide * Q:
        size -= 0.4
    return ImageFont.truetype(FONT, round(size * Q))


def plate(words, right):
    """이름판의 반쪽. 왼쪽 판은 글을 오른쪽에, 오른쪽 판은 왼쪽에 붙여서 이어 보이게"""
    f = board(64, 20, "eceae2")
    im = Image.fromarray(np.clip(f.a[..., :3], 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    fnt = fit(words, 11.5, 54)
    d.text(((62.6 if right else 1.4) * Q, 8.4 * Q), words, font=fnt, fill=(28, 32, 38), anchor="rm" if right else "lm")
    f.a[..., :3] = np.asarray(im, np.float32)
    f.rect(0, 15.4, 64, 18.4, LINE)
    f.shade(0, 0, 64, 0.7, 0.7); f.shade(0, 19.3, 64, 20, 0.5)
    if right:
        f.rect(0, 0, 0.8, 20, "4a4f52"); f.rect(3, 4, 5, 12, LINE)
    else:
        f.rect(63.2, 0, 64, 20, "4a4f52")
    r = np.random.default_rng(len(words))
    for _ in range(3):
        x = r.random() * 60
        f.shade(x, 0, x + 2, 20, 0.9)
    return f.out()


def metromap():
    f = board(58, 36, "f0eee6")
    f.rect(0, 0, 58, 5.4, "2c3e50"); text(f, 29, 2.8, "지하철 노선도", 4.2, "ffffff")
    ways = [([(5, 28), (16, 28), (22, 20), (40, 20), (53, 12)], LINE), ([(10, 9), (22, 20), (22, 32)], "2f7fb8"), ([(40, 20), (46, 30), (54, 30)], "3f9a5a"), ([(30, 8), (30, 20), (36, 32)], "8a5fae")]
    for pts, col in ways:
        for a, b in zip(pts, pts[1:]):
            n = np.array([b[1] - a[1], a[0] - b[0]], float); n = n / np.hypot(*n) * 0.65
            f.poly([(a[0] + n[0], a[1] + n[1]), (b[0] + n[0], b[1] + n[1]), (b[0] - n[0], b[1] - n[1]), (a[0] - n[0], a[1] - n[1])], col)
    for pts, _ in ways:
        for x, y in pts:
            f.poly([(x + np.cos(t) * 1.3, y + np.sin(t) * 1.3) for t in np.arange(0, 6.2, 0.4)], "26292c")
            f.poly([(x + np.cos(t) * 0.7, y + np.sin(t) * 0.7) for t in np.arange(0, 6.2, 0.4)], "ffffff")
    for x0, y0, x1, y1 in ((0, 0, 58, 0.7), (0, 35.3, 58, 36), (0, 0, 0.7, 36), (57.3, 0, 58, 36)):
        f.rect(x0, y0, x1, y1, "7d848a")
    return f.out()


def exitsign():
    f = board(26, 11, "1f8a4c")
    f.shade(0, 0, 26, 11, 1.25, 0.95)
    f.poly([(4.2, 2.2), (5.6, 2.2), (5.6, 3.6), (4.2, 3.6)], "ffffff"); f.poly([(3, 4), (6.4, 4), (5.6, 7), (7, 9.4), (5.8, 9.4), (4.4, 7.4), (3, 9.4), (1.8, 9.4), (3.6, 6.4)], "ffffff")
    text(f, 16.6, 5.6, "나가는 곳", 4.0, "ffffff")
    f.rect(0, 0, 26, 0.5, "12502c"); f.rect(0, 10.5, 26, 11, "12502c")
    return f.out()


def metrologo():
    f = board(24, 18, "1c5fa8")
    f.shade(0, 0, 24, 18, 1.18, 0.95)
    f.rect(0, 0, 24, 1, "e8ecee"); f.rect(0, 17, 24, 18, "e8ecee"); f.rect(0, 0, 1, 18, "e8ecee"); f.rect(23, 0, 24, 18, "e8ecee")
    text(f, 12, 8.4, "지하철", 7.2, "ffffff"); f.rect(3, 13.4, 21, 14.8, LINE)
    return f.out()


def all_of(region="scripts/region.gd"):
    src = open(region, encoding="utf8").read()
    names = re.findall(r'"([^"]+)"', src[src.index("const TOWN_NAMES"):].split("]", 2)[1])
    out = {}
    for name, how in (("metro", metro), ("tunnel", tunnel)):
        for v in range(4):
            f = Face(W, H, seed=v + 1)
            how(f, v)
            out[f"in_{name}_{v}"] = f.out()
    for i, n in enumerate(names):
        out[f"plate_{i}"] = plate(n, True)
    for i, n in enumerate(SUBS):
        out[f"platesub_{i}"] = plate(n, False)
    out["metromap"], out["exitsign"], out["metrologo"] = metromap(), exitsign(), metrologo()
    return {k: (v, 0, 0, 2) for k, v in out.items()}


if __name__ == "__main__":
    import sys
    got = all_of()
    sheet, x, y, tall = Image.new("RGB", (1300, 1000), (60, 60, 64)), 6, 6, 0
    for k, (im, _, _, z) in got.items():
        if x + im.shape[1] > 1290:
            x, y, tall = 6, y + tall + 6, 0
        sheet.paste(Image.fromarray(im[..., :3]), (x, y))
        x, tall = x + im.shape[1] + 6, max(tall, im.shape[0])
    sheet.save(sys.argv[1])
    print(len(got), "장")
