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


CAR = 18                                        # 전동차 한 칸의 길이 (칸)
DOORS = (3, 8, 13)                              # 문이 시작하는 칸 (두 칸짜리 미닫이)


def smear(f, x, y, r, col="5a1512"):
    """유리나 벽에 남은 손자국과 끌린 피"""
    for i in range(4):
        dx = (i - 1.5) * 0.95
        f.poly([(x + dx, y), (x + dx + 0.7, y), (x + dx + 0.6 + r.random(), y + 5 + r.random() * 9), (x + dx + 0.2, y + 5 + r.random() * 9)], col, 150)
    f.poly([(x - 1.8, y + 1), (x + 2.2, y + 1), (x + 1.8, y + 4), (x - 1.4, y + 4)], col, 170)


def pane(f, x0, y0, x1, y1, seed, tone="2c3a40"):
    f.rect(x0 - 0.8, y0 - 0.8, x1 + 0.8, y1 + 0.8, "23272a")
    f.glass(x0, y0, x1, y1, 0, tone, seed, 0.35)


def carside(inside, opened):
    """전동차 한 칸의 옆면 전체. inside = 안에서 본 벽, opened = 문이 열린 모습"""
    wide = CAR * W
    f = Face(wide, H, seed=7 + inside)
    r = np.random.default_rng(5 + inside)
    top = 4 if not inside else 6
    if inside:
        f.rect(0, 0, wide, H, "c9ccc6"); f.speckle(0.05, 1.0)
        f.rect(0, 0, wide, 6, "8d9392"); f.shade(0, 6, wide, 8, 0.7, 1.0)
        for i in range(CAR // 2):                                    # 천장 밑의 광고
            c = ["3c6a8a", "a8553a", "d9c06a", "4a7a5a", "8a4a6a"][int(r.random() * 5)]
            f.rect(i * 64 + 4, 8.5, i * 64 + 30, 16, c); f.rect(i * 64 + 6, 10, i * 64 + 20, 11.4, "eeeae0", 0.8); f.rect(i * 64 + 6, 12.6, i * 64 + 26, 13.4, "eeeae0", 0.5)
            if r.random() < 0.7:
                f.rect(i * 64 + 34, 8.5, i * 64 + 60, 16, ["6a6f73", "c8854a", "5a7f9a"][int(r.random() * 3)]); f.rect(i * 64 + 37, 10.4, i * 64 + 54, 11.6, "eeeae0", 0.7)
        f.rect(0, 17.6, wide, 18.4, "e8ebea"); f.shade(0, 18.4, wide, 19.4, 0.7)
        f.rect(0, 48, wide, H, "a4aaa8"); f.shade(0, 48, wide, 49, 0.7)
    else:
        f.rect(0, 0, wide, H, "b3b9bc"); f.speckle(0.05, 0.6); f.speckle(0.07, 14, 3)
        f.shade(0, 0, wide, 4, 0.55, 0.9)
        for i in range(9):                                           # 주름진 강판
            y = 44 + i * 1.8
            f.shade(0, y, wide, y + 0.6, 0.8); f.shade(0, y + 0.6, wide, y + 1.1, 1.12)
        f.rect(0, 39.4, wide, 42.6, LINE); f.shade(0, 42.6, wide, 43.2, 0.7); f.shade(0, 39.4, wide, 39.9, 1.2)
        f.rect(0, 62, wide, H, "26282a"); f.speckle(0.06, 1.0, 5)     # 밑의 기계
        for x in range(10, wide, 46):
            f.rect(x, 63.5, x + 26, 70, "33373a"); f.shade(x, 63.5, x + 26, 64.3, 1.5)
    for a, b in ((0.35, 2.75), (5.25, 7.75), (10.25, 12.75), (15.25, 17.65)):
        x0, x1 = a * W, b * W
        if b - a > 2.4 or True:
            mid = (x0 + x1) / 2
            for u0, u1 in ((x0 + 2, mid - 1.4), (mid + 1.4, x1 - 2)):
                pane(f, u0, 20.5, u1, 37, int(u0))
                if r.random() < 0.6:
                    smear(f, u0 + 4 + r.random() * (u1 - u0 - 9), 23 + r.random() * 6, r)
    for d in DOORS:
        x0, mid, x1 = d * W + 4, (d + 1) * W, (d + 2) * W - 4
        f.rect(x0 - 2, top + 4, x1 + 2, 62 if not inside else 70, "6f7679"); f.rect(x0 - 1.2, top + 5, x1 + 1.2, 62 if not inside else 70, "2a2e31")
        low = 61.4 if not inside else 69
        if opened:
            # 문짝은 양옆으로 조금 남고, 가운데는 뚫려 있어요
            f.a[f.box(x0 + 4, top + 6, x1 - 4, H)] = 0
            leaves = ((x0, x0 + 4), (x1 - 4, x1))
        else:
            leaves = ((x0, mid - 0.4), (mid + 0.4, x1))
        for u0, u1 in leaves:
            f.rect(u0, top + 6, u1, low, "a9b0b2" if not inside else "b7bcb8"); f.shade(u0, top + 6, u0 + 0.6, low, 1.2); f.shade(u1 - 0.6, top + 6, u1, low, 0.75)
            if u1 - u0 > 8:
                pane(f, u0 + 4, 19, u1 - 4, 40, int(u0) + 3)
                f.shade(u0, 39.4, u1, 42.6, 0.95)
                if not inside:
                    f.rect(u0, 41.5, u1, 43.4, LINE, 0.85)
                if r.random() < 0.75:
                    smear(f, u0 + 6 + r.random() * (u1 - u0 - 13), 24 + r.random() * 8, r)
        if not opened:
            f.rect(mid - 0.5, top + 6, mid + 0.5, low, "17191b")
    for _ in range(26):
        x = r.random() * wide
        k = f.a[..., 3].copy()
        f.shade(x, 4 + r.random() * 20, x + 0.6 + r.random() * 3, 50 + r.random() * 20, 1 - 0.22 * r.random())
        f.a[..., 3] = k
    f.shade(0, 52, wide, H, 1.0, 0.72)
    return f.out()


def front():
    """맨 앞(운전실) 얼굴. 네 칸"""
    wide = 4 * W
    f = Face(wide, H, seed=12)
    r = np.random.default_rng(3)
    f.rect(0, 0, wide, H, "aab1b4"); f.speckle(0.06, 0.6); f.shade(0, 0, wide, 4, 0.6, 0.95)
    f.rect(6, 5, wide - 6, 45, "1d2124"); f.rect(7, 6, wide - 7, 13, "111416"); text(f, wide / 2, 9.6, "운행종료", 6.2, "ff9a3a")
    pane(f, 10, 15.5, 52, 40, 4, "26343a"); pane(f, 76, 15.5, wide - 10, 40, 9, "26343a"); pane(f, 55, 15.5, 73, 42, 6, "26343a")
    smear(f, 30, 22, r); smear(f, 88, 26, r); smear(f, 63, 24, r)
    f.rect(0, 46, wide, 51, LINE); f.shade(0, 46, wide, 46.6, 1.25); f.shade(0, 51, wide, 51.8, 0.7)
    for x in (9, wide - 25):
        f.rect(x, 53, x + 16, 59, "2a2d30"); f.rect(x + 1, 54, x + 7.4, 58, "d9d6c0"); f.rect(x + 8.6, 54, x + 15, 58, "8a2a22")
    text(f, wide / 2, 56, "K-0417", 4.6, "33393c")
    f.rect(0, 62, wide, H, "26282a"); f.rect(wide / 2 - 9, 62, wide / 2 + 9, 69, "3b4043"); f.shade(0, 52, wide, H, 1.0, 0.75)
    return f.out()


def cut(im, name, n):
    w = im.shape[1] // n
    return {f"{name}_{i}": im[:, i * w:(i + 1) * w].copy() for i in range(n)}


def train_all():
    """trout_0 ~ 17 = 바깥 옆면, trin_ = 안쪽 벽, 문 칸은 trouto_/trino_ 가 열린 모습, trfront_0 ~ 3 = 앞 얼굴"""
    out = {}
    for name, inside in (("trout", False), ("trin", True)):
        out.update(cut(carside(inside, False), name, CAR))
        opened = cut(carside(inside, True), name + "o", CAR)
        out.update({k: v for k, v in opened.items() if int(k.split("_")[1]) in [d + e for d in DOORS for e in (0, 1)]})
    out.update(cut(front(), "trfront", 4))
    return {k: (v, 0, 0, 2) for k, v in out.items()}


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
    return {k: (v, 0, 0, 2) for k, v in out.items()} | train_all()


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
