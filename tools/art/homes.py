"""재료별 집의 벽과 바닥과 지붕(여기서 그려요)과, 구운 살림 장치(home_props.gd)를 own.png의 아래에 이어 붙여요. 다시 돌리면 전에 붙인 것을 떼고 새로 붙여요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> home
  python tools/art/homes.py <폴더> assets/art
이름: own_<재료>_wall_0 처럼. 재료 = log 통나무, brick 벽돌, con 콘크리트 (carpentry.gd의 MATS)"""
import glob, json, os, sys
import numpy as np
from PIL import Image
from scipy import ndimage as nd
import own
from own import N, Sheet, noise
from shrink import prop

MINE = ("own_log_", "own_brick_", "own_con_", "own_yard_", "own_mesh", "own_ygate", "own_coil", "own_shards", "own_leaf_", "own_bar", "own_eye", "own_card", "own_skin", "own_rug_", "own_hang_", "in_earth_", "h_")
rng = np.random.default_rng(181)
own.rng = rng
PINE = own.PINE


def grid(s):
    yy, xx = np.mgrid[0:s.h * N, 0:s.w * N].astype(np.float32) / N
    return yy, xx


# ------------------------------------------------- 통나무

def logs(w=32, h=72, dark=1.0):
    """옆으로 눕혀 쌓은 통나무. 사이는 진흙으로 메웠어요"""
    s = Sheet(w, h)
    s.a[:] = 1
    s.c[:] = np.array((150, 138, 118), np.float32) * (0.75 + 0.3 * noise(h * N, w * N, 2, 5))[..., None]
    y = -1.0
    while y < h:
        t = rng.uniform(8.6, 9.6)
        b = s.box(0, y + 0.45, w, y + t - 0.45)
        hh, ww = s.a[b].shape
        if hh > 2:
            v = np.linspace(-1, 1, hh)[:, None]
            round_ = np.sqrt(np.clip(1 - v ** 2 * 0.96, 0, 1)) * 0.75 + 0.3 - v * 0.2
            bark = noise(hh, ww, 1.6, 42) * 0.34 + noise(hh, ww, 5, 90) * 0.2 + 0.72
            col = np.array([(138, 98, 62), (150, 108, 70), (126, 90, 58), (144, 110, 78)][rng.integers(4)], np.float32)
            s.c[b] = col * (round_ * bark * dark)[..., None]
            for _ in range(rng.integers(0, 3)):
                kx, ky = rng.uniform(2, w - 2), y + t * rng.uniform(0.35, 0.6)
                s.dot(kx, ky, 0.9, (84, 58, 38), 0.8)
                s.dot(kx, ky, 0.45, (56, 38, 26), 0.8)
        y += t
    return s


def log_wall(kind):
    s = logs()
    if kind == "window":
        s.board(4, 12.5, 28, 16.5, (132, 98, 64)); s.board(3, 41, 29, 45.5, (132, 98, 64))
        s.board(4.5, 16, 8, 42, (140, 104, 68), False); s.board(24, 16, 27.5, 42, (140, 104, 68), False)
        s.dim(8, 16.5, 24, 18, 0.6)
        s.hole(8, 16.5, 24, 41)
    return s


def log_inside():
    s = logs(dark=0.8)
    s.board(0, 66.5, 32, 72, (128, 94, 62)); s.board(0, 0, 32, 4.5, (136, 100, 66))
    return s


def shakes():
    """위에서 본 너와 지붕: 쪼갠 널을 비늘처럼 겹쳤어요"""
    s = Sheet(48, 48)
    s.a[:] = 1
    s.c[:] = (70, 60, 52)
    for r in range(6):
        y, x = r * 8, -rng.uniform(0, 5)
        while x < 48:
            w = rng.uniform(4.5, 8)
            s.board(x, y + rng.uniform(0, 0.8), x + w - 0.35, y + 8, [(124, 108, 90), (110, 96, 82), (136, 120, 98), (98, 90, 80)][rng.integers(4)], False, False, 0.9)
            x += w
        s.dim(0, y, 48, y + 1.1, 0.7)
    return s


# ------------------------------------------------- 벽돌

REDS = [(158, 82, 62), (146, 72, 54), (170, 94, 70), (134, 66, 52), (164, 88, 74), (150, 92, 72)]


def courses(s, x0, y0, x1, y1, bw=8.0, bh=4.0, cols=REDS, mortar=(176, 168, 154), shift=0.5):
    """벽돌 쌓기: 한 켜마다 반 장씩 어긋나요"""
    b = s.box(x0, y0, x1, y1)
    hh, ww = s.a[b].shape
    s.c[b] = np.array(mortar, np.float32) * (0.82 + 0.24 * noise(hh, ww, 3, 3))[..., None]
    s.a[b] = 1
    row, y = 0, y0
    while y < y1 - 0.3:
        x = x0 - (bw * shift if row % 2 else 0)
        while x < x1:
            a0, a1 = max(x + 0.28, x0), min(x + bw - 0.28, x1)
            k = s.box(a0, y + 0.28, a1, min(y + bh - 0.28, y1))
            h, w = s.a[k].shape
            if h > 1 and w > 1:
                col = np.array(cols[rng.integers(len(cols))], np.float32) * rng.uniform(0.9, 1.08)
                v = 0.86 + 0.26 * noise(h, w, 2, 2)
                v[:2] *= 1.14; v[-2:] *= 0.76; v[:, -2:] *= 0.86
                s.c[k] = col * v[..., None]
            x += bw
        y += bh
        row += 1


def weather(s, k=0.12):
    """빗물이 흘러내린 자국과 밑동의 때"""
    yy, xx = grid(s)
    streak = noise(s.h * N, s.w * N, 70, 5)
    s.c *= (1 - k * np.clip(streak * 1.6 - 0.5, 0, 1) - 0.16 * np.clip((yy - s.h + 8) / 8, 0, 1))[..., None]


def slabstone(s, x0, y0, x1, y1, col=(182, 176, 164)):
    b = s.box(x0, y0, x1, y1)
    hh, ww = s.a[b].shape
    v = 0.86 + 0.2 * noise(hh, ww, 6, 6)
    s.c[b] = np.array(col, np.float32) * v[..., None]
    s.a[b] = 1
    s.dim(x0, y0, x1, y0 + 0.5, 1.12); s.dim(x0, y1 - 0.6, x1, y1, 0.62)


def brick_wall(kind):
    s = Sheet(32, 72)
    courses(s, 0, 0, 32, 72)
    slabstone(s, 0, 0, 32, 2.2)
    if kind == "window":
        k = s.box(6, 9, 26, 16.5)
        s.c[k] = (170, 160, 146)
        for i in range(6):                    # 세워 쌓은 인방
            courses(s, 6 + i * 3.35, 9, 6 + i * 3.35 + 3.2, 16.5, 40, 7.5)
        slabstone(s, 5, 41, 27, 44)
        s.board(8, 16.5, 9.6, 41, (92, 98, 92), False, False, 0.1); s.board(22.4, 16.5, 24, 41, (92, 98, 92), False, False, 0.1)
        s.dim(8, 16.5, 24, 18.4, 0.5)
        s.hole(9.6, 17, 22.4, 41)
    weather(s)
    return s


def brick_inside(torn=False):
    """안쪽: 미장만 한 회벽. 군데군데 떨어져 벽돌이 보여요"""
    s = Sheet(32, 72)
    courses(s, 0, 0, 32, 72)
    yy, xx = grid(s)
    skin = np.array((206, 198, 182), np.float32) * (0.9 + 0.12 * noise(72 * N, 32 * N, 8, 8))[..., None]
    off = np.clip((noise(72 * N, 32 * N, 12, 9) - 0.86) * 30, 0, 1)[..., None]
    if not torn:
        off = off * 0
    s.c = skin * (1 - off) + s.c * 0.8 * off
    s.board(0, 66.5, 32, 72, (128, 96, 66), nails=False)
    s.c *= 0.94
    return s


def paving():
    """마른 벽돌을 갈지자로 깐 바닥"""
    s = Sheet(48, 48)
    s.a[:] = 1
    s.c[:] = np.array((150, 140, 124), np.float32)
    for i in range(6):
        for j in range(6):
            x, y = i * 8, j * 8
            for k in range(2):
                r = (x + 0.3, y + k * 4 + 0.3, x + 7.7, y + k * 4 + 3.7) if (i + j) % 2 else (x + k * 4 + 0.3, y + 0.3, x + k * 4 + 3.7, y + 7.7)
                b = s.box(*r)
                hh, ww = s.a[b].shape
                v = 0.84 + 0.26 * noise(hh, ww, 3, 3)
                v[:2] *= 1.1; v[-2:] *= 0.8
                s.c[b] = np.array(REDS[rng.integers(6)], np.float32) * rng.uniform(0.86, 1.02) * v[..., None]
    return s


def tiles():
    """위에서 본 기와 지붕: 암키와와 수키와"""
    s = Sheet(48, 48)
    s.a[:] = 1
    yy, xx = grid(s)
    u = (xx % 8) / 8 * 2 - 1
    round_ = np.where(np.abs(u) < 0.45, 1.12 - np.abs(u) * 0.8, 0.62 + (np.abs(u) - 0.45) * 0.5)
    v = (yy % 9) / 9
    lap = 1.0 - 0.36 * np.clip((v - 0.86) / 0.14, 0, 1) + 0.12 * np.clip(1 - v * 8, 0, 1)
    tone = np.zeros_like(yy)
    for i in range(6):
        for j in range(6):
            tone[np.s_[j * 9 * N:(j + 1) * 9 * N, i * 8 * N:(i + 1) * 8 * N]] = rng.uniform(0.88, 1.1)
    s.c = np.array((92, 98, 106), np.float32) * (round_ * lap * tone * (0.86 + 0.26 * noise(48 * N, 48 * N, 3, 3)))[..., None]
    return s


# ------------------------------------------------- 콘크리트

def concrete(w, h, tone=(164, 164, 160)):
    s = Sheet(w, h)
    s.a[:] = 1
    s.c = np.array(tone, np.float32) * (0.8 + 0.16 * noise(h * N, w * N, 22, 22) + 0.1 * noise(h * N, w * N, 1.2, 1.2) + 0.06 * noise(h * N, w * N, 1, 40))[..., None]
    return s


def con_wall(kind, inside=False):
    s = concrete(32, 72, (174, 174, 170) if inside else (160, 161, 158))
    for y in (24, 48):                        # 거푸집 이음매
        s.dim(0, y, 32, y + 0.45, 0.7); s.dim(0, y + 0.45, 32, y + 0.9, 1.08)
    s.dim(15.8, 0, 16.2, 72, 0.76)
    for x in (4, 12, 20, 28):
        for y in (12, 36, 60):
            s.dot(x, y, 0.95, (112, 112, 108)); s.dot(x + 0.15, y + 0.2, 0.6, (70, 70, 68))
    if kind == "window":
        slabstone(s, 6, 41, 26, 44, (170, 170, 166))
        s.board(8, 16.5, 9.4, 41, (70, 74, 80), False, False, 0.05); s.board(22.6, 16.5, 24, 41, (70, 74, 80), False, False, 0.05)
        s.dim(8, 16.5, 24, 18.6, 0.45)
        s.hole(9.4, 17, 22.6, 41)
    weather(s, 0.06 if inside else 0.2)
    return s


def con_floor():
    s = concrete(48, 48, (150, 150, 146))
    for p in (0, 47.4):
        s.dim(p, 0, p + 0.6, 48, 0.72); s.dim(0, p, 48, p + 0.6, 0.72)
    x, y = rng.uniform(8, 40), 0.0            # 실금
    for _ in range(14):
        nx, ny = x + rng.uniform(-2.5, 2.5), y + rng.uniform(1, 3.4)
        s.line(x, y, nx, ny, 0.16, (96, 96, 92), False)
        x, y = nx, ny
    return s


def con_roof():
    s = concrete(48, 48, (142, 146, 142))
    s.c *= (0.9 + 0.2 * noise(48 * N, 48 * N, 0.8, 0.8))[..., None]
    for p in (0, 24):
        s.dim(0, p, 48, p + 0.5, 0.78); s.dim(p, 0, p + 0.5, 48, 0.78)
    return s


# ------------------------------------------------- 담 (키만 한 높이)

def tip(s, x, w, y0, y1, col):
    """널이나 말뚝의 뾰족한 끝"""
    n = round((y1 - y0) * N)
    for j in range(n):
        k = (j + 1) / n
        r = np.s_[round(y0 * N) + j, max(0, round((x + w / 2 * (1 - k)) * N)):round((x + w - w / 2 * (1 - k)) * N)]
        ww = s.a[r].shape[0]
        if ww:
            s.c[r] = np.array(col, np.float32) * np.linspace(1.12, 0.72, ww)[:, None]
            s.a[r] = 1


def yard(m):
    s = Sheet(32, 50)
    if m == "wood":
        s.board(0, 10, 32, 13.5, (118, 88, 58), nails=False); s.board(0, 38, 32, 41.5, (118, 88, 58), nails=False)
        for i in range(6):
            x, top = i * 5.34, rng.uniform(0.4, 2.6)
            col = np.array(PINE[rng.integers(5)]) * rng.uniform(0.82, 0.96)
            s.board(x + 0.12, top + 2, x + 5.2, 50, col, False, False, 0.9)
            tip(s, x + 0.12, 5.08, top, top + 2.05, col)
            for y in (11.8, 39.8):
                s.dot(x + 2.6, y, 0.5, (66, 62, 60))
    elif m == "log":                          # 끝을 깎은 말뚝을 촘촘히 세운 울짱
        for i in range(5):
            x, w, top = i * 6.4, 6.4, rng.uniform(0.2, 2.8)
            b = s.box(x, top + 5, x + w, 50)
            hh, ww = s.a[b].shape
            u = np.linspace(-1, 1, ww)[None, :]
            v = (np.sqrt(np.clip(1 - u ** 2 * 0.96, 0, 1)) * 0.75 + 0.3 - u * 0.16) * (noise(hh, ww, 40, 1.6) * 0.36 + noise(hh, ww, 90, 5) * 0.2 + 0.7)
            s.c[b] = np.array([(138, 98, 62), (126, 90, 58), (148, 110, 74)][rng.integers(3)], np.float32) * v[..., None]
            s.a[b] = 1
            tip(s, x, w, top, top + 5.05, (206, 168, 116))
        for y in (14, 37):
            s.line(0, y, 32, y + 0.3, 0.9, (176, 152, 108))
    elif m == "brick":
        courses(s, 0, 3.4, 32, 50)
        slabstone(s, 0, 0, 32, 3.6)
        s.dim(0, 3.6, 32, 4.8, 0.62)
        weather(s, 0.2)
    else:
        t = concrete(32, 50, (152, 153, 150))
        s.c, s.a = t.c, t.a
        slabstone(s, 0, 0, 32, 3.2, (176, 177, 172))
        s.dim(0, 3.2, 32, 4.4, 0.6); s.dim(0, 27, 32, 27.5, 0.72); s.dim(15.8, 3.2, 16.2, 50, 0.74)
        weather(s, 0.3)
    return s


def mesh():
    """철망"""
    s = Sheet(32, 50)
    for k in np.arange(-50, 34, 3.6):
        s.line(k, 3, k + 47, 50, 0.22, (186, 192, 194), False); s.line(k + 47, 3, k, 50, 0.22, (168, 174, 176), False)
    s.a[s.box(0, 0, 32, 2.4)] = 0
    for y in (2.6, 48.4):
        s.line(0, y, 32, y, 0.75, (158, 164, 166))
    s.line(16, 26, 16.01, 26.01, 0.1, (150, 150, 150), False)
    return s


def ygate():
    """널대문 한 짝"""
    s = Sheet(21, 46)
    for i in range(4):
        s.board(i * 5.25, 0, i * 5.25 + 5.25, 46, np.array(PINE[(i * 3 + 1) % 5]) * 0.88, False, False, 0.8)
    s.line(2.5, 37, 18.5, 10, 1.5, (122, 90, 58))
    s.board(0.4, 6, 20.6, 10.4, (128, 94, 62)); s.board(0.4, 36, 20.6, 40.4, (128, 94, 62))
    for y in (8.2, 38.2):
        s.line(0.4, y, 9, y, 0.9, (52, 52, 56), False)
    s.dot(17.6, 24, 1.5, (40, 40, 44)); s.dot(17.3, 23.6, 0.5, (160, 160, 166))
    return s


def coil():
    """담 위에 얹은 둥근 철조망"""
    s = Sheet(32, 15)
    for i in range(9):
        cx = i * 3.6 + 1.6
        for a in np.linspace(0, 2 * np.pi, 15)[:-1]:
            b = a + 2 * np.pi / 14
            s.line(cx + np.cos(a) * 3.2, 7.6 + np.sin(a) * 6.2, cx + np.cos(b) * 3.2, 7.6 + np.sin(b) * 6.2, 0.3, (190, 194, 198) if np.sin(a) < 0.3 else (150, 145, 140), False)
        for a in (0.4, 1.9, 3.3, 4.8):
            x, y = cx + np.cos(a) * 3.2, 7.6 + np.sin(a) * 6.2
            s.line(x - 0.9, y - 0.6, x + 0.9, y + 0.6, 0.18, (206, 210, 214), False)
    return s


def shards():
    """시멘트에 박은 깨진 병 조각"""
    s = Sheet(32, 9)
    s.board(0, 7.4, 32, 9, (172, 170, 162), nails=False, worn=0.1)
    for i in range(11):
        x, h, w = i * 2.9 + rng.uniform(0.2, 0.8), rng.uniform(3.5, 7), rng.uniform(1.6, 2.4)
        col = [(96, 150, 104), (150, 180, 176), (134, 92, 52)][i % 3]
        tip(s, x, w, 7.8 - h, 7.9, col)
        s.line(x + w * 0.45, 8 - h, x + w * 0.3, 7.5, 0.14, (226, 240, 232), False)
    return s


def iron(s, x0, y0, x1, y1, tone, rust=0.5):
    """쇠판 한 장"""
    b = s.box(x0, y0, x1, y1)
    hh, ww = s.a[b].shape
    v = 0.88 + 0.14 * noise(hh, ww, 26, 26) + 0.08 * noise(hh, ww, 1, 30)
    r = np.clip(noise(hh, ww, 16, 7) * 1.7 - 1.0, 0, 1)[..., None] * rust
    s.c[b] = np.array(tone, np.float32) * v[..., None] * (1 - r) + np.array((124, 78, 50), np.float32) * v[..., None] * r
    s.a[b] = 1
    s.dim(x0, y0, x1, y0 + 0.5, 1.25); s.dim(x0, y1 - 0.6, x1, y1, 0.6); s.dim(x1 - 0.5, y0, x1, y1, 0.72); s.dim(x0, y0, x0 + 0.4, y1, 1.14)


def bolt(s, x, y, r=0.75):
    s.dot(x + 0.15, y + 0.2, r + 0.2, (50, 52, 56)); s.dot(x, y, r, (178, 182, 188))


def leaf(kind):
    """새로 다는 문짝: iron 이어 박은 철판, steel 금고 같은 강철, slide 유리 띠가 난 미닫이"""
    s = Sheet(21, 62)
    if kind == "iron":
        iron(s, 0, 0, 21, 62, (128, 134, 140))
        for y in (0, 20.6, 41.2):
            iron(s, 0.8, y + 0.8, 20.2, y + 19.9, [(142, 148, 153), (130, 136, 142), (138, 142, 146)][int(y // 20)], 0.75)
            for x in (2.6, 10.5, 18.4):
                bolt(s, x, y + 2.6); bolt(s, x, y + 18.0)
        s.line(17.4, 28, 17.4, 35, 0.9, (46, 47, 50)); s.line(17.1, 28.4, 17.1, 34.6, 0.3, (150, 152, 156), False)
        for y in (9, 52):
            s.line(0.3, y, 3.4, y, 1.1, (62, 64, 68))
    elif kind == "steel":
        iron(s, 0, 0, 21, 62, (84, 92, 100), 0.12)
        iron(s, 2.0, 2.4, 19.0, 59.6, (106, 115, 124), 0.12)
        for y in (5.2, 31, 56.8):
            iron(s, 0.6, y - 1.7, 20.4, y + 1.7, (72, 79, 87), 0.1)
            for x in (2.4, 7.8, 13.2, 18.6):
                bolt(s, x, y, 0.6)
        s.board(5.6, 12.6, 15.4, 16.6, (40, 44, 50), nails=False, worn=0.05)      # 내다보는 구멍
        s.dim(6.2, 13.3, 14.8, 14.1, 1.7)
        for a in np.linspace(0, np.pi, 4)[:-1]:                                    # 둥근 손잡이
            s.line(10.5 - np.cos(a) * 4.6, 41 - np.sin(a) * 4.6, 10.5 + np.cos(a) * 4.6, 41 + np.sin(a) * 4.6, 0.75, (168, 172, 178))
        for i in range(24):
            a, b = i * np.pi / 12, (i + 1) * np.pi / 12
            s.line(10.5 + np.cos(a) * 4.8, 41 + np.sin(a) * 4.8, 10.5 + np.cos(b) * 4.8, 41 + np.sin(b) * 4.8, 0.7, (186, 190, 196) if np.sin(a) < 0.2 else (140, 144, 150), False)
        s.dot(10.5, 41, 1.3, (62, 66, 72)); s.dot(10.2, 40.6, 0.5, (190, 194, 200))
    else:
        iron(s, 0, 0, 21, 62, (158, 164, 168), 0.1)
        for x0, x1 in ((2.4, 9.6), (11.4, 18.6)):
            b = s.box(x0, 6, x1, 45)
            hh, ww = s.a[b].shape
            v = np.linspace(1.15, 0.7, hh)[:, None]
            s.c[b] = np.array((74, 100, 110), np.float32) * v[..., None]
            s.line(x0 + 1.2, 40, x1 - 1.0, 12, 0.5, (150, 178, 184), False)
            s.dim(x0, 6, x1, 6.8, 0.5); s.dim(x0, 6, x0 + 0.5, 45, 0.6)
        s.dim(10.1, 0, 10.9, 62, 0.45)
        for i in range(9):                                                         # 노랑 검정 띠
            s.line(i * 3.4 - 3, 54, i * 3.4 + 1, 49.5, 1.3, (214, 172, 52) if i % 2 else (44, 44, 46), False)
        s.dim(0, 48.4, 21, 48.9, 0.6); s.dim(0, 54.6, 21, 55.1, 0.6)
    return s


def bar(down):
    """빗장: 쇠고리 두 개와 굵은 각목"""
    s = Sheet(26, 8)
    if down:
        s.board(0.5, 2.0, 25.5, 6.4, (146, 106, 66), nails=False)
    for x in (4.2, 21.0):
        s.line(x, 1.2, x, 7.2, 0.85, (58, 60, 64)); s.line(x - 0.3, 1.6, x - 0.3, 6.8, 0.28, (150, 154, 158), False)
        if not down:
            s.line(x, 7.0, x + 2.0, 7.0, 0.8, (58, 60, 64)); s.line(x + 2.2, 7.0, x + 2.2, 4.6, 0.7, (58, 60, 64))
    return s


def small(kind):
    s = Sheet(8, 5) if kind == "eye" else Sheet(5, 10)
    iron(s, 0.3, 0.4, s.w - 0.3, s.h - 0.3, (66, 70, 76) if kind == "eye" else (52, 56, 62), 0.0)
    if kind == "eye":
        s.dot(3.0, 2.5, 1.2, (20, 24, 30)); s.dot(2.7, 2.1, 0.4, (150, 190, 220))
    else:
        s.dim(1.0, 5.2, 4.0, 5.7, 0.3); s.dim(1.0, 6.6, 4.0, 8.6, 1.5)
    return s


PAINT = {"white": (232, 228, 218), "cream": (236, 214, 174), "sky": (180, 202, 214), "sage": (176, 192, 158), "clay": (190, 134, 110)}


def skin(kind, h):
    """방 안쪽 벽에 바른 것. 아래에는 걸레받이, 위에는 몰딩"""
    s = Sheet(32, h)
    s.a[:] = 1
    yy, xx = grid(s)
    n = noise(h * N, 32 * N, 14, 14)
    if kind in PAINT:
        s.c[:] = np.array(PAINT[kind], np.float32) * (0.95 + 0.06 * n + 0.03 * noise(h * N, 32 * N, 2, 30))[..., None]
    elif kind == "stripe":
        band = ((xx / 4).astype(int) % 2)[..., None]
        s.c[:] = np.where(band, np.array((222, 208, 180), np.float32), np.array((196, 170, 140), np.float32)) * (0.97 + 0.04 * n)[..., None]
        thin = (np.abs(xx % 4 - 0.2) < 0.18)[..., None]
        s.c[:] = np.where(thin, np.array((168, 122, 96), np.float32), s.c)
    elif kind == "flower":
        s.c[:] = np.array((230, 218, 200), np.float32) * (0.97 + 0.04 * n)[..., None]
        for r in range(int(h / 6) + 1):
            for q in range(4):
                x, y = q * 8 + (4 if r % 2 else 0) + 2, r * 6 + 2
                for a in range(5):
                    s.dot(x + np.cos(a * 1.257) * 0.95, y + np.sin(a * 1.257) * 0.95, 0.62, (196, 112, 108))
                s.dot(x, y, 0.45, (226, 186, 96))
                s.line(x + 1.2, y + 1.4, x + 2.4, y + 2.8, 0.22, (128, 146, 104), False)
    elif kind == "leaf":
        s.c[:] = np.array((124, 150, 128), np.float32) * (0.95 + 0.06 * n)[..., None]
        for r in range(int(h / 8) + 1):
            for q in range(4):
                x, y, w = q * 8 + (4 if r % 2 else 0), r * 8, 1 if (q + r) % 2 else -1
                s.line(x, y + 7, x + w * 1.6, y + 0.6, 0.24, (84, 112, 92), False)
                for t in (0.25, 0.5, 0.75):
                    cx, cy = x + w * 1.6 * (1 - t), y + 0.6 + 6.4 * t
                    for d in (-1, 1):
                        s.line(cx, cy, cx + d * 1.8, cy - 1.2, 0.42, (162, 184, 150) if d > 0 else (98, 126, 104), False)
    else:
        for i in range(8):
            s.board(i * 4, 0, i * 4 + 4, h, np.array(PINE[(i * 3) % 5]) * 0.94, False, False, 0.4)
        s.board(0, h * 0.42, 32, h * 0.42 + 2.2, (148, 106, 68), nails=False)
    if kind != "panel":
        s.dim(0, 0, 32, 5, 0.94)
    s.board(0, h - 5, 32, h, (226, 220, 206) if kind != "panel" else (120, 84, 54), nails=False, worn=0.15)
    s.board(0, 0, 32, 1.8, (224, 218, 204) if kind != "panel" else (124, 88, 58), nails=False, worn=0.1)
    s.dim(0, h - 5.5, 32, h - 5, 0.75)
    return s


def earth(i):
    """파낸 흙벽. 흙의 켜와 박힌 돌, 나무뿌리, 천장을 받친 버팀목"""
    s = Sheet(32, 72)
    s.a[:] = 1
    yy, xx = grid(s)
    n = noise(72 * N, 32 * N, 9, 9)
    lay = (yy + 3.0 * noise(72 * N, 32 * N, 22, 22) * 2) / 15.0
    tones = np.array([(92, 72, 50), (112, 86, 58), (98, 76, 56), (124, 98, 68), (84, 66, 50)], np.float32)
    s.c[:] = tones[np.clip(lay.astype(int), 0, 4)] * (0.72 + 0.26 * n + 0.22 * noise(72 * N, 32 * N, 2, 2))[..., None]
    for _ in range(16):                       # 박힌 돌
        x, y, r = rng.uniform(1, 31), rng.uniform(8, 68), rng.uniform(0.5, 1.7)
        g = rng.uniform(96, 140)
        s.dot(x + 0.3, y + 0.5, r * 1.15, (52, 40, 30))
        s.dot(x, y, r, (g, g * 0.95, g * 0.86))
    for _ in range(3):                        # 뿌리
        x, y = rng.uniform(3, 29), rng.uniform(4, 9)
        for _ in range(5):
            u, v = x + rng.uniform(-1.8, 1.8), y + rng.uniform(1.6, 3.2)
            s.line(x, y, u, v, 0.26, (150, 118, 84))
            x, y = u, v
    for y in range(12, 66, 9):                # 삽 자국
        x = rng.uniform(2, 24)
        s.line(x, y, x + rng.uniform(3, 6), y + rng.uniform(1, 3), 0.3, (70, 54, 38), False)
    if i % 2 == 0:
        x = 13 if i == 0 else 15
        s.dim(x - 1, 0, x + 6, 72, 0.7)
        s.board(x, 0, x + 5, 72, (138, 98, 60), False, False, 0.8)
    s.board(0, 0, 32, 5.5, (146, 104, 64), nails=False, worn=0.8)
    s.dim(0, 5.5, 32, 7.5, 0.62)
    s.dim(0, 66, 32, 72, 0.8)
    return s


def rug(kind):
    s = Sheet(48, 48)
    s.a[:] = 1
    yy, xx = grid(s)
    weave = 0.92 + 0.1 * noise(48 * N, 48 * N, 0.7, 0.7) + 0.05 * noise(48 * N, 48 * N, 6, 6)
    base = {"red": (150, 56, 50), "blue": (60, 88, 124), "wool": (220, 210, 192)}[kind]
    s.c[:] = np.array(base, np.float32) * weave[..., None]
    if kind == "wool":
        s.c[:] *= (0.86 + 0.22 * noise(48 * N, 48 * N, 1.6, 2.6))[..., None]
    else:
        a, b = ((214, 172, 108), (96, 30, 32)) if kind == "red" else ((206, 214, 216), (34, 54, 84))
        d = np.abs(xx - 24) + np.abs(yy - 24)
        for r0, r1, col in ((17, 19, a), (13, 14, a), (0, 7, b), (3, 4.2, a)):
            m = ((d > r0) & (d < r1))[..., None]
            s.c[:] = np.where(m, np.array(col, np.float32) * weave[..., None], s.c)
        for cx, cy in ((0, 0), (48, 0), (0, 48), (48, 48)):
            d = np.abs(xx - cx) + np.abs(yy - cy)
            m = ((d < 8) & (d > 5.5) | (d < 2.5))[..., None]
            s.c[:] = np.where(m, np.array(a, np.float32) * weave[..., None], s.c)
    return s


def picture(i):
    """액자 넷: 바다, 산, 꽃병, 사람"""
    s = Sheet(16, 18)
    s.board(0, 0, 16, 18, (112, 76, 46), nails=False, worn=0.2)
    s.board(1.6, 1.6, 14.4, 16.4, (232, 226, 210), nails=False, worn=0.05)
    x0, y0, x1, y1 = 2.6, 2.6, 13.4, 15.4
    if i == 0:
        s.board(x0, y0, x1, 8.6, (158, 190, 206), nails=False, worn=0); s.board(x0, 8.6, x1, y1, (58, 104, 128), nails=False, worn=0)
        s.dot(10.4, 5.4, 1.3, (244, 214, 140)); tip(s, 4.6, 3.2, 6.0, 10.2, (240, 238, 230)); s.line(4.2, 10.4, 8.4, 10.4, 0.5, (96, 60, 40), False)
    elif i == 1:
        s.board(x0, y0, x1, y1, (226, 188, 150), nails=False, worn=0); tip(s, 3.0, 7.0, 5.6, 13.0, (104, 118, 136)); tip(s, 7.2, 6.0, 7.4, 13.0, (78, 94, 112)); s.board(x0, 12.8, x1, y1, (84, 106, 76), nails=False, worn=0)
    elif i == 2:
        s.board(x0, y0, x1, y1, (206, 198, 176), nails=False, worn=0); s.board(6.6, 10.6, 9.6, 14.6, (84, 112, 138), nails=False, worn=0)
        for x, y, c in ((5.6, 6.2, (204, 92, 84)), (8.2, 4.8, (232, 188, 84)), (10.6, 6.6, (176, 96, 140)), (8.0, 7.6, (222, 128, 104))):
            s.line(8.0, 10.8, x, y, 0.28, (88, 118, 76), False); s.dot(x, y, 1.2, c); s.dot(x, y, 0.4, (90, 60, 40))
    else:
        s.board(x0, y0, x1, y1, (150, 142, 122), nails=False, worn=0); s.dot(8, 7.4, 2.1, (222, 188, 158)); s.dot(8, 5.8, 1.9, (70, 48, 36)); s.dot(8, 7.8, 1.6, (222, 188, 158)); s.board(4.8, 10.6, 11.2, y1, (92, 60, 66), nails=False, worn=0)
    s.dim(1.6, 1.6, 14.4, 2.1, 0.6)
    return s


def hang(kind):
    if kind == "curtain":
        s = Sheet(26, 36)
        for side in (0, 1):
            for i in range(4):
                x = i * 2.1 if side == 0 else 26 - (i + 1) * 2.1
                s.board(x, 2, x + 2.2, 34 + (i % 2) * 0.8, np.array((172, 108, 88)) * (1.06 if i % 2 else 0.82), False, False, 0.05)
        s.line(0.4, 1.6, 25.6, 1.6, 0.55, (196, 164, 96)); s.dot(0.9, 1.6, 0.9, (214, 184, 110)); s.dot(25.1, 1.6, 0.9, (214, 184, 110))
        for x in (0.2, 17.8):
            s.board(x, 20, x + 8, 21.4, (206, 170, 104), nails=False, worn=0)
        return s
    if kind == "clock":
        s = Sheet(10, 12)
        s.dot(5, 6, 4.9, (92, 62, 40)); s.dot(5, 6, 4.1, (238, 232, 216))
        for a in range(12):
            s.dot(5 + np.sin(a * np.pi / 6) * 3.4, 6 - np.cos(a * np.pi / 6) * 3.4, 0.32, (60, 50, 44))
        return s
    if kind == "shelf":
        s = Sheet(22, 14)
        for i, (w, h, c) in enumerate(((1.7, 7.4, (152, 62, 52)), (1.5, 6.6, (70, 96, 122)), (1.9, 7.8, (196, 160, 92)), (1.4, 6.2, (92, 118, 84)), (1.6, 7.0, (120, 84, 110)))):
            s.board(1.6 + i * 1.75, 11 - h, 1.6 + i * 1.75 + w, 11, c, False, False, 0.1)
        s.board(14.6, 8.2, 18.4, 11, (176, 104, 74), nails=False)
        for a in (-1.0, -0.4, 0.3, 0.9):
            s.line(16.5, 8.4, 16.5 + a * 3.4, 3.6 - abs(a), 0.5, (92, 132, 76), False); s.dot(16.5 + a * 3.4, 3.4 - abs(a), 0.95, (112, 154, 88))
        s.board(0, 11, 22, 12.7, (150, 108, 68), nails=False); s.dim(0, 12.7, 22, 13.2, 0.4)
        return s
    if kind == "sconce":
        s = Sheet(7, 13)
        s.board(2.6, 6.4, 4.4, 12.4, (150, 124, 74), nails=False); tip(s, 0.6, 5.8, -1.5, 7.4, (242, 222, 172)); s.a[s.box(0, 0, 7, 1.2)] = 0
        s.dim(0.4, 6.6, 6.6, 7.3, 0.8)
        return s
    s = Sheet(17, 18)                                                    # 뿔
    s.board(5.6, 9.4, 11.4, 17.2, (112, 74, 44), nails=False)
    s.dot(8.5, 11.6, 1.9, (222, 212, 190)); s.dot(7.8, 11.2, 0.45, (50, 40, 34)); s.dot(9.2, 11.2, 0.45, (50, 40, 34)); s.line(8.5, 12, 8.5, 15.2, 1.0, (214, 202, 178))
    for d in (-1, 1):
        s.line(8.5 + d * 1.1, 10, 8.5 + d * 4.6, 6.4, 0.75, (196, 178, 142)); s.line(8.5 + d * 4.6, 6.4, 8.5 + d * 5.6, 1.6, 0.6, (200, 182, 148))
        s.line(8.5 + d * 4.8, 5.8, 8.5 + d * 7.6, 3.6, 0.48, (204, 188, 154)); s.line(8.5 + d * 3.0, 8, 8.5 + d * 3.0, 4.2, 0.48, (204, 188, 154))
    return s


def flats():
    more = {}
    for k in list(PAINT) + ["stripe", "flower", "leaf", "panel"]:
        more["own_skin_" + k] = skin(k, 72)
    more.update({"own_rug_" + k: rug(k) for k in ("red", "blue", "wool")})
    more.update({"own_hang_" + k: hang(k) for k in ("curtain", "clock", "shelf", "sconce", "trophy")})
    more.update({"own_hang_frame%d" % i: picture(i) for i in range(4)})
    more.update({"in_earth_%d" % i: earth(i) for i in range(4)})
    out = {"own_leaf_" + k: leaf(k) for k in ("iron", "steel", "slide")}
    out.update({"own_bar": bar(True), "own_barhook": bar(False), "own_eye": small("eye"), "own_card": small("card")})
    out.update({"own_mesh": mesh(), "own_ygate": ygate(), "own_coil": coil(), "own_shards": shards()})
    for i in range(2):
        for m in ("wood", "log", "brick", "con"):
            out[("own_yard_%d" if m == "wood" else "own_" + m + "_yard_%d") % i] = yard(m)
    for i in range(4):
        out[f"own_log_wall_{i}"], out[f"own_brick_wall_{i}"], out[f"own_con_wall_{i}"] = log_wall("wall"), brick_wall("wall"), con_wall("wall")
    for i in range(2):
        out[f"own_log_window_{i}"], out[f"own_brick_window_{i}"], out[f"own_con_window_{i}"] = log_wall("window"), brick_wall("window"), con_wall("window")
        out[f"own_log_studs_{i}"], out[f"own_brick_studs_{i}"], out[f"own_con_studs_{i}"] = log_inside(), brick_inside(), con_wall("wall", True)
    for i in range(3):
        out[f"own_brick_floor_{i}"], out[f"own_con_floor_{i}"] = paving(), con_floor()
        out[f"own_log_roof_{i}"], out[f"own_brick_roof_{i}"], out[f"own_con_roof_{i}"] = shakes(), tiles(), con_roof()
    out.update(more)
    return {k: v.done() for k, v in out.items()}


def join(things, out, mine=lambda k: k.startswith(MINE)):
    """own.png의 맨 아래에 이어 붙여요 (doors.py와 같아요)"""
    Image.MAX_IMAGE_PIXELS = None
    book = {k: v for k, v in json.load(open(out + "/own.json")).items() if not mine(k)}
    old = np.array(Image.open(out + "/own.png").convert("RGBA"))
    y0 = -(-(max(v[1] + v[3] for v in book.values()) + 4) // 4) * 4
    WIDE, GAP = old.shape[1], 4
    x, y, tall = GAP, y0 + GAP, 0
    spots = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], k)):
        h, w = things[name][0].shape[:2]
        if x + w + GAP > WIDE:
            x, y, tall = GAP, y + tall + GAP, 0
        spots[name] = (x, y)
        x, tall = x + w + GAP, max(tall, h)
    sheet = np.zeros((-(-(y + tall + GAP) // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 16384, "그림이 너무 커요: %d" % sheet.shape[0]
    sheet[:min(y0, old.shape[0])] = old[:y0]
    for name, (px, py) in spots.items():
        im, ax, ay, r = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), r]
    Image.fromarray(sheet).save(out + "/own.tmp.png", compress_level=6)
    with open(out + "/own.tmp.json", "w") as f:
        json.dump(book, f, separators=(",", ":"))
    for kind in ("png", "json"):
        os.replace(f"{out}/own.tmp.{kind}", f"{out}/own.{kind}")
    print(len(things), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/own.png") / 1e6, 1), "MB")


if __name__ == "__main__":
    shots, out = sys.argv[1:3]
    things = flats()
    for path in sorted(glob.glob(shots + "/h_*.png")):
        things.update(prop(path))
    join(things, out)
