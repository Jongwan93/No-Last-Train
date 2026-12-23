"""구운 그림을 도트로 줄이고, 땅과 벽 무늬를 만들어 한 장(assets/art/atlas.png)에 모아요.
  python finish.py <bake_people이 저장한 폴더> <bake_props가 저장한 폴더> <assets/art 폴더> [--small]
이름과 자리는 atlas.json에 적어요: 이름 -> [x, y, 너비, 높이, 기준점까지 x, 기준점까지 y]
사람은 people.json에 적어요: 누구 -> 동작 -> [방향 * 장수 + 장] -> [재질, x, y, 너비, 높이, 기준점까지 x, 기준점까지 y]들"""
import json, os, pickle, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd

RAW, PROPS, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
rng = np.random.default_rng(7)
sprites = {}          # 이름 -> (RGBA uint8 배열, 기준점 x, 기준점 y)
# 사람과 물건은 따로 도는 프로그램에서 줄이고, 그동안 여기서는 땅과 벽을 만들어요
os.makedirs(OUT, exist_ok=True)
packed = OUT + "/.shrunk.pickle"
work = subprocess.Popen([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "shrink.py"), RAW, PROPS, packed])


# ------------------------------------------------------------ 무늬 재료
def tnoise(h, w, cell_h, cell_w=None, seed=None):
    """이어 붙여도 끊기지 않는 잡음 (0~1)"""
    cell_w = cell_w or cell_h
    r = np.random.default_rng(seed) if seed is not None else rng
    g = r.random((max(1, round(h / cell_h)), max(1, round(w / cell_w))))
    gh, gw = g.shape
    y, x = np.arange(h) * gh / h, np.arange(w) * gw / w
    yi, xi = y.astype(int), x.astype(int)
    fy, fx = (y - yi)[:, None], (x - xi)[None]
    fy, fx = fy * fy * (3 - 2 * fy), fx * fx * (3 - 2 * fx)
    a, b = g[yi][:, xi], g[yi][:, (xi + 1) % gw]
    c, d = g[(yi + 1) % gh][:, xi], g[(yi + 1) % gh][:, (xi + 1) % gw]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def fbm(h, w, cell):
    return sum(tnoise(h, w, max(1, cell / 2 ** i)) / 2 ** i for i in range(4)) / 1.875


def cracks(n, count, width=1.0, length=70):
    """구불구불 갈라진 금 (이어 붙일 수 있게 둘러서 그려요)"""
    im = np.zeros((n, n), np.float32)
    for _ in range(count):
        p, a = rng.random(2) * n, rng.random() * 6.28
        for _ in range(int(length * (0.4 + rng.random()))):
            a += rng.normal(0, 0.16)
            p += (np.cos(a), np.sin(a))
            im[int(p[1]) % n, int(p[0]) % n] = 1
            if rng.random() < 0.02:
                a += rng.choice([-1, 1]) * 0.9
    return np.clip(nd.gaussian_filter(im, 0.55 * width, mode="wrap") * 2.4, 0, 1)


def paint(v, dark, light):
    v = np.clip(v, 0, 1)[..., None]
    return np.array(dark, np.float32) * (1 - v) + np.array(light, np.float32) * v


def steps(im, size=9.0):
    """색 단계를 줄여서 도트답게"""
    return np.clip(np.round(im / size) * size, 0, 255)


# ------------------------------------------------------------ 땅: 4x4칸짜리 무늬를 마름모로 눕혀요
T = 64
N = T * 4


def lay_ground(name, tex, step=7.0):
    w, h, s = 256, 128, 3
    py, px = np.mgrid[0:h * s, 0:w * s]
    sx, sy = (px + 0.5) / s - w / 2, (py + 0.5) / s
    tx, ty = (sx / 32 + sy / 16) / 2, (sy / 16 - sx / 32) / 2
    c = tex[(ty * T).astype(int) % N, (tx * T).astype(int) % N]
    c = c.reshape(h, s, w, s, 3).mean((1, 3))
    im = np.full((h, w, 4), 255, np.uint8)
    im[..., :3] = steps(c, step)
    sprites[name] = (im, w // 2, 0)


speck = rng.random((N, N))
base = fbm(N, N, 90) * 0.55 + fbm(N, N, 20) * 0.25 + nd.gaussian_filter(speck, 0.8, mode="wrap") * 0.4
ck = cracks(N, 3, 0.8, 80)
asphalt = paint(base * 1.1 - 0.12, (62, 61, 60), (118, 115, 108))
asphalt *= (1 - 0.26 * ck)[..., None]
asphalt *= (1 - 0.2 * np.clip(fbm(N, N, 40) * 3.2 - 1.95, 0, 1))[..., None]
lay_ground("asphalt", asphalt)

yy, xx = np.mgrid[0:N, 0:N]
slab_id = (yy // 32) * 8 + xx // 32
tone = rng.random(64)[slab_id]
jy, jx = yy % 32, xx % 32
joint = ((jy < 2) | (jx < 2)).astype(float)
edge = ((jy == 2) | (jx == 2)).astype(float)
walk = paint(0.35 + tone * 0.22 + fbm(N, N, 26) * 0.4 + speck * 0.12, (82, 80, 75), (152, 147, 134))
walk *= (1 - 0.55 * joint + 0.12 * edge)[..., None] * (1 - 0.5 * cracks(N, 3))[..., None]
walk *= (1 - 0.3 * np.clip(fbm(N, N, 50) * 3 - 1.6, 0, 1))[..., None]
lay_ground("walk", walk)

blade = nd.gaussian_filter(rng.random((N, N)), (0.7, 0.7), mode="wrap")
gv = fbm(N, N, 60) * 0.8 + (blade - 0.5) * 2.0 + 0.1
grass = paint(gv, (46, 53, 31), (112, 117, 66))
dirt = paint(fbm(N, N, 14) + speck * 0.2 - 0.1, (68, 57, 42), (116, 99, 74))
k = np.clip(fbm(N, N, 48) * 7 - 4.1, 0, 1)[..., None]
lay_ground("grass", grass * (1 - k) + dirt * k)
lay_ground("sand", paint(fbm(N, N, 30) * 0.8 + speck * 0.35 - 0.05, (112, 101, 72), (164, 150, 112)))

# 눈: 다른 땅 위에 덮어요. snow는 풀밭에 수북이, slush는 길에 얼룩덜룩하게
deep = fbm(N, N, 50) * 0.7 + fbm(N, N, 9) * 0.3
for name, cover in [("snow", np.clip(deep * 5 - 0.9, 0, 1) * 235), ("slush", np.clip(deep * 5 - 2.2, 0, 1) * 150)]:
    lay_ground(name, paint(deep * 1.3 - 0.1 + speck * 0.12, (138, 148, 162), (206, 213, 220)))
    lay_ground("_a", np.repeat(cover[..., None], 3, 2), 30)
    sprites[name][0][..., 3] = np.minimum(sprites.pop("_a")[0][..., 0], 240)

# 바닥과 지붕은 무채색으로 만들고, 건물마다 다른 색은 게임에서 곱해요
plank = yy // 11
off = (rng.random(64) * 128).astype(int)[plank]
pid = plank * 4 + (xx + off) // 100 % 3
wood = 0.52 + rng.random(400)[pid] * 0.28 + (tnoise(N, N, 2, 40) - 0.5) * 0.3 + (fbm(N, N, 60) - 0.5) * 0.35
wood *= 1 - 0.5 * (yy % 11 == 0) - 0.4 * ((xx + off) % 100 == 0)
lay_ground("floor_wood", paint(wood, (30, 28, 28), (255, 250, 240)), 11)
tile = 0.66 + rng.random(300)[(yy // 16) * 16 + xx // 16] * 0.1 + (fbm(N, N, 40) - 0.5) * 0.4
tile *= 1 - 0.4 * ((yy % 16 == 0) | (xx % 16 == 0))
lay_ground("floor_tile", paint(tile * (1 - 0.4 * cracks(N, 3)), (20, 20, 22), (255, 252, 246)), 11)
roof = 0.5 + (fbm(N, N, 70) - 0.5) * 0.55 + (speck - 0.5) * 0.24
roof *= 1 - 0.32 * (xx % 64 < 2) + 0.1 * (xx % 64 == 2)
roof *= 1 - 0.35 * np.clip(fbm(N, N, 30) * 4 - 2.5, 0, 1)
lay_ground("roof", paint(roof, (28, 28, 30), (255, 250, 242)), 11)
row = yy // 8
sh = 0.52 + rng.random(4000)[row * 40 + (xx + (row % 2) * 6) // 12] * 0.26 + (fbm(N, N, 60) - 0.5) * 0.5
sh *= 1 - 0.45 * (yy % 8 == 0) - 0.25 * ((xx + (row % 2) * 6) % 12 == 0) + 0.08 * (yy % 8 == 7)
lay_ground("roof_shingle", paint(sh, (24, 24, 26), (255, 248, 240)), 11)


# ------------------------------------------------------------ 벽: 한 칸짜리 면을 옆으로 기울여요
def lay_face(name, tex, right, step=9.0, anchor_h=None):
    """tex[높이(위가 0), 가로 0~32*4] RGBA. 왼쪽 면은 오른쪽으로 갈수록 내려가고, 오른쪽 면은 올라가요."""
    q = 4
    th, tw = tex.shape[0] // q, tex.shape[1] // q
    slope = tw // 2
    im = np.zeros((th + slope, tw, 4), np.float32)
    small = tex.reshape(th, q, tw, q, 4).astype(np.float32)
    a = small[..., 3:].mean((1, 3))
    c = (small[..., :3] * small[..., 3:]).sum((1, 3)) / np.maximum(small[..., 3:].sum((1, 3)), 1e-3)
    for x in range(tw):
        drop = (x // 2) if not right else (tw - 1 - x) // 2
        im[drop:drop + th, x, :3] = c[:, x]
        im[drop:drop + th, x, 3] = (a[:, x, 0] > 127) * 255
    im[..., :3] = steps(im[..., :3], step)
    sprites[name] = (im.astype(np.uint8), 0, th)      # 기준점 = 왼쪽 끝의 (기울기를 뺀) 바닥
    return im


def rgba(c, a=255):
    return np.dstack([np.broadcast_to(c, c.shape), np.full(c.shape[:2], a, np.float32)])


def grime(h, w, seed):
    """위에서 흘러내린 물때와 아래쪽의 때"""
    y = np.linspace(0, 1, h)[:, None]
    streak = tnoise(1, w, 1, 5, seed) * np.exp(-y * 3.5) * 0.5
    low = np.clip(y * 1.5 - 0.72 + (tnoise(h, w, 24, 24, seed + 1) - 0.5) * 0.5, 0, 1) * 0.62
    blot = np.clip(tnoise(h, w, 40, 40, seed + 2) * 3 - 2, 0, 1) * 0.25
    return (1 - streak) * (1 - low) * (1 - blot)


# 벽은 층마다 따로: 이름 wall_재질_층_모양_쪽. 층 0 = 땅 층(72픽셀), 1 = 그 위층들(54픽셀). 색은 게임에서 곱해요
W4 = 128
for kind in ["siding", "plaster", "brick", "metal", "cement", "danji", "panel"]:
    for up, hp in enumerate([72, 54]):
        H4 = hp * 4
        y, x = np.mgrid[0:H4, 0:W4]
        for var in range(4):
            seed = 100 * var + hp
            n1 = tnoise(H4, W4, 6, 30, seed)
            if kind == "siding":
                v = 0.72 + (n1 - 0.5) * 0.16 - 0.34 * (y % 24 < 4) + 0.08 * (y % 24 > 19) + (rng.random(80)[y // 24] - 0.5) * 0.1
                gone = tnoise(H4, W4, 26, 34, seed + 5) > 0.83
                v = np.where(gone, 0.36 + (n1 - 0.5) * 0.25, v)
            elif kind == "plaster":
                v = 0.72 + (tnoise(H4, W4, 20, 20, seed) - 0.5) * 0.14 + (rng.random((H4, W4)) - 0.5) * 0.08
                gone = tnoise(H4, W4, 34, 30, seed + 5) > 0.84
                rim = gone ^ nd.binary_dilation(gone, iterations=3)
                bricks = 0.5 - 0.16 * ((y % 14 < 3) | ((x + (y // 14 % 2) * 14) % 28 < 3))
                v = np.where(gone, bricks, v) - 0.12 * rim
            elif kind == "brick":
                r2 = y // 14
                v = 0.58 + (np.random.default_rng(seed).random(9000)[r2 * 20 + (x + (r2 % 2) * 14) // 28] - 0.5) * 0.3 + (n1 - 0.5) * 0.1
                v = np.where((y % 14 < 3) | ((x + (r2 % 2) * 14) % 28 < 3), 0.38, v)
            elif kind == "metal":
                v = 0.6 + 0.16 * np.sin(x / 16 * 6.283) + (n1 - 0.5) * 0.12
                rust = np.clip(tnoise(H4, W4, 60, 9, seed + 5) * 3 - 1.9, 0, 1)
                v = v * (1 - 0.45 * rust)
            elif kind in ("cement", "danji"):
                # 시멘트: 넓은 얼룩, 거푸집 자국, 때때로 금
                v = 0.7 + (tnoise(H4, W4, 46, 30, seed) - 0.5) * 0.22 + (rng.random((H4, W4)) - 0.5) * 0.06
                if kind == "cement":
                    v -= 0.1 * ((x % 64 < 3) | (y % 96 < 3))
                    v *= 1 - 0.5 * np.tile(cracks(W4, 2, 0.9, 60), (3, 1))[:H4]
                else:
                    v += 0.05
            else:
                v = 0.62 + (tnoise(H4, W4, 50, 50, seed) - 0.5) * 0.12 - 0.2 * (y % 108 < 4) - 0.14 * (x % 64 < 3)
            if up:
                streak = tnoise(1, W4, 1, 6, seed + 9) ** 2 * np.linspace(0.55, 0.1, H4)[:, None]
                v = v * (1 - streak) * (1 - 0.2 * np.clip(tnoise(H4, W4, 40, 40, seed + 11) * 3 - 1.8, 0, 1))
            else:
                v = v * grime(H4, W4, seed + 9)
                v = np.where((y >= H4 - 12), v * 0.62, v)              # 바닥 닿는 곳
            if kind in ("cement", "danji", "brick") and up:
                # 층과 층 사이의 턱
                lip = 14 if kind != "danji" else 20
                v = np.where(y >= H4 - lip, 0.8 + (n1 - 0.5) * 0.12, v)
                v = np.where((y >= H4 - 4), v * 0.55, v)
            for right in [False, True]:
                lay_face(f"wall_{kind}_{up}_{var}_{'r' if right else 'l'}", rgba(paint(v, (12, 12, 16), (255, 251, 243))), right, 11)

# 방 안쪽 벽: 바랜 벽지와 굽도리
for var in range(4):
    H4 = 72 * 4
    y, x = np.mgrid[0:H4, 0:W4]
    v = 0.66 + 0.05 * ((x // 16) % 2) + (tnoise(H4, W4, 40, 40, var) - 0.5) * 0.22
    v *= 1 - 0.5 * np.clip(tnoise(H4, W4, 60, 34, var + 30) * 4 - 2.9, 0, 1)
    v *= 1 - 0.3 * np.clip(1 - y / 60.0, 0, 1)
    v = np.where(y > H4 - 26, 0.42, v)
    v = np.where((y > H4 - 30) & (y <= H4 - 26), 0.72, v)
    for right in [False, True]:
        lay_face(f"inner_{var}_{'r' if right else 'l'}", rgba(paint(v, (14, 13, 16), (255, 250, 238))), right, 11)


def face_draw(w, h):
    im = Image.new("RGBA", (w * 4, h * 4), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def finish_face(name, im, tint_noise=0.18, step=8.0):
    a = np.asarray(im).astype(np.float32).copy()
    n = tnoise(a.shape[0], a.shape[1], 5, 14, 5) - 0.5
    a[..., :3] *= (1 + n * 2 * tint_noise)[..., None]
    for right in [False, True]:
        b = a.copy()
        if right:
            b[..., :3] *= 0.8
        lay_face(f"{name}_{'r' if right else 'l'}", np.clip(b, 0, 255), right, step)


# 창문: 0 어두움, 1 불빛, 2 판자, 3 깨짐, 4 커튼
GLASS = {0: (24, 29, 34), 1: (196, 142, 66), 2: (15, 14, 14), 3: (30, 37, 43), 4: (22, 25, 29)}


def panes(d, box, st, bar, cols=2, rows=2, seed=0):
    """유리창 하나: 비친 하늘, 커튼, 창살, 깨진 조각, 덧댄 판자. box는 4배 크기의 자리"""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    at = lambda u, v: (x0 + w * u, y0 + h * v)
    d.rectangle(box, fill=GLASS[st])
    if st in (0, 4):
        d.polygon([at(0, .6), at(.78, 0), at(1, 0), at(1, .08), at(.1, .8), at(0, .8)], fill=(43, 52, 58))
    if st == 4:
        d.polygon([at(0, 0), at(.4, 0), at(.2, .5), at(.26, 1), at(0, 1)], fill=(92, 80, 66))
        d.polygon([at(1, 0), at(.7, 0), at(.86, .5), at(.76, 1), at(1, 1)], fill=(80, 69, 58))
        for u in (.09, .21, .8, .91):
            d.line((*at(u, .02), *at(u - .03, .98)), fill=(62, 53, 45), width=2)
    if st == 1:
        d.rectangle((*at(0, .72), *at(1, 1)), fill=(150, 104, 48))
    if st in (0, 1, 4):
        for i in range(1, cols):
            d.rectangle((at(i / cols, 0)[0] - 2, y0, at(i / cols, 0)[0] + 2, y1), fill=bar)
        for i in range(1, rows):
            d.rectangle((x0, at(0, i / rows)[1] - 2, x1, at(0, i / rows)[1] + 2), fill=bar)
    d.rectangle((x0, y0, x1, y0 + 5), fill=tuple(int(c * 0.5) for c in GLASS[st]))
    if st == 3:
        # 들쭉날쭉한 구멍과 거기서 뻗은 금
        r = np.random.default_rng(seed + 60)
        cu, cv = 0.35 + 0.3 * r.random(), 0.4 + 0.25 * r.random()
        hole = []
        for i in range(11):
            a = i / 11 * 6.283
            far = (0.2 if i % 2 else 0.42) * (0.7 + 0.6 * r.random())
            hole.append(at(np.clip(cu + np.cos(a) * far, 0, 1), np.clip(cv + np.sin(a) * far, 0.02, 1)))
            if i % 2 == 0:
                d.line((*hole[-1], *at(np.clip(cu + np.cos(a) * 0.8, 0, 1), np.clip(cv + np.sin(a) * 0.8, 0, 1))), fill=(78, 92, 98), width=2)
        d.polygon(hole, fill=(6, 6, 8))
        d.line((*hole, hole[0]), fill=(98, 113, 118), width=2)
        for i in range(1, cols):
            d.rectangle((at(i / cols, 0)[0] - 2, y0, at(i / cols, 0)[0] + 2, y1), fill=bar)
    if st == 2:
        r = np.random.default_rng(seed + 3)
        n = max(3, round(h / 26))
        for i in range(n):
            c = [(104, 80, 54), (88, 67, 46), (112, 88, 62), (82, 62, 43)][i % 4]
            yy0, dy = y0 + h * (i + 0.12) / n, float(r.normal(0, 5))
            d.polygon([(x0 - 7, yy0), (x1 + 7, yy0 + dy), (x1 + 7, yy0 + dy + 17), (x0 - 7, yy0 + 17)], fill=c)
            d.line((x0 - 7, yy0 + 17, x1 + 7, yy0 + dy + 17), fill=(34, 26, 19), width=4)
            for nx, ny in ((x0 - 2, yy0 + 6), (x1 - 3, yy0 + dy + 6)):
                d.ellipse((nx, ny, nx + 5, ny + 5), fill=(30, 28, 26))


for st in range(5):
    im, d = face_draw(18, 30)                       # 집과 가게의 나무 창
    d.rectangle((0, 0, 71, 119), fill=(118, 108, 92))
    d.rectangle((0, 0, 71, 5), fill=(146, 135, 116))
    d.rectangle((-1, 110, 72, 119), fill=(150, 140, 122))
    panes(d, (7, 8, 64, 109), st, (104, 95, 80), seed=st)
    finish_face(f"window{st}", im)
    im, d = face_draw(18, 34)                       # 벽돌 건물의 좁고 긴 창: 돌 창틀 위아래
    d.rectangle((0, 0, 71, 15), fill=(132, 124, 110))
    d.rectangle((0, 124, 71, 135), fill=(140, 131, 116))
    d.rectangle((5, 16, 66, 124), fill=(58, 50, 44))
    panes(d, (10, 18, 61, 122), st, (92, 86, 76), 1, 2, st + 10)
    finish_face(f"brickwin{st}", im)
    im, d = face_draw(24, 26)                       # 시멘트 건물의 알루미늄 창
    d.rectangle((0, 0, 95, 103), fill=(96, 99, 99))
    d.rectangle((0, 97, 95, 103), fill=(126, 126, 122))
    panes(d, (6, 6, 89, 96), st, (104, 107, 107), 2, 1, st + 20)
    finish_face(f"cementwin{st}", im)
    im, d = face_draw(30, 44)                       # 아파트 단지의 베란다
    d.rectangle((0, 0, 119, 175), fill=(88, 90, 88))
    panes(d, (5, 5, 114, 108), st, (112, 114, 111), 4 if st % 2 else 2, 1, st + 30)
    d.rectangle((0, 108, 119, 175), fill=(126, 122, 110))
    for bx in range(6, 116, 10):
        d.rectangle((bx, 118, bx + 5, 164), fill=(92, 89, 81))
    d.rectangle((0, 106, 119, 114), fill=(150, 147, 135))
    finish_face(f"danjiwin{st}", im, 0.24)
    im, d = face_draw(32, 40)                       # 유리 건물의 이어진 창
    d.rectangle((0, 0, 127, 159), fill=(52, 58, 63))
    panes(d, (3, 6, 124, 152), st if st != 4 else 0, (62, 69, 74), 2, 1 if st == 4 else 2, st + 40)
    finish_face(f"glasswin{st}", im, 0.24)
    im, d = face_draw(30, 40)                       # 가게 앞의 큰 유리창
    d.rectangle((0, 0, 119, 159), fill=(74, 66, 56))
    d.rectangle((0, 134, 119, 159), fill=(92, 80, 66))
    panes(d, (6, 6, 113, 132), st, (84, 75, 63), 2, 1, st + 50)
    finish_face(f"shopwin{st}", im)

# 가게의 차양 (줄무늬, 색은 게임에서 곱해요), 바깥 비상계단, 에어컨 실외기, 물받이
im, d = face_draw(32, 13)
for i in range(4):
    d.rectangle((i * 32, 0, i * 32 + 31, 41 + (i % 2) * 4), fill=(236, 230, 220) if i % 2 else (150, 146, 140))
d.rectangle((0, 0, 127, 5), fill=(120, 116, 110))
finish_face("awning", im, 0.3)
im, d = face_draw(32, 50)
iron, lit = (44, 44, 46), (74, 74, 76)
d.rectangle((0, 178, 127, 190), fill=iron)
d.line((0, 178, 127, 178), fill=lit, width=3)
d.line((0, 112, 127, 112), fill=lit, width=5)
for bx in range(2, 128, 14):
    d.line((bx, 112, bx, 178), fill=iron, width=4)
for bx in (18, 38):
    d.line((bx, 0, bx + 60, 178), fill=iron, width=5)
for i in range(9):
    d.line((20 + i * 7, i * 20, 42 + i * 7, i * 20), fill=lit, width=4)
finish_face("escape", im, 0.3)
im, d = face_draw(13, 11)
d.rectangle((0, 0, 51, 38), fill=(128, 128, 122))
d.ellipse((7, 5, 35, 33), fill=(58, 60, 60))
d.ellipse((17, 15, 25, 23), fill=(104, 104, 100))
d.rectangle((40, 6, 46, 32), fill=(92, 92, 88))
d.rectangle((4, 38, 10, 43), fill=(50, 50, 50)); d.rectangle((40, 38, 46, 43), fill=(50, 50, 50))
finish_face("aircon", im, 0.3)

# 문
for name in ["door", "door_open"]:
    im, d = face_draw(20, 44)
    d.rectangle((0, 0, 79, 175), fill=(86, 74, 60))
    d.rectangle((0, 0, 79, 6), fill=(122, 108, 90))
    if name == "door":
        d.rectangle((8, 9, 71, 175), fill=(96, 66, 44))
        for bx in [(15, 20, 36, 70), (43, 20, 64, 70), (15, 86, 36, 160), (43, 86, 64, 160)]:
            d.rectangle(bx, fill=(74, 50, 33))
            d.line((bx[0], bx[3], bx[2], bx[3]), fill=(122, 86, 58), width=3)
        d.ellipse((60, 92, 68, 100), fill=(178, 158, 104))
        d.rectangle((8, 9, 71, 14), fill=(50, 34, 24))
    else:
        d.rectangle((8, 9, 71, 175), fill=(11, 11, 13))
        d.polygon([(8, 9), (20, 16), (20, 175), (8, 175)], fill=(70, 48, 32))
    finish_face(name, im)

# 울타리: 낡은 판자. 몇 장은 부러지거나 비스듬해요
for var in range(3):
    im, d = face_draw(32, 34)
    for y0 in (44, 104):
        d.rectangle((0, y0, 127, y0 + 9), fill=(66, 51, 37))
    for i in range(8):
        top = 6 + int(rng.integers(0, 8))
        r = rng.random()
        if r < 0.10:
            top = 62 + int(rng.integers(0, 24))
        if r > 0.95 and var:
            continue
        x0, lean = i * 16, int(rng.integers(-2, 3))
        c = np.array((124, 98, 70)) * (0.74 + rng.random() * 0.36)
        d.polygon([(x0 + lean, top), (x0 + 13 + lean, top + int(rng.integers(-4, 5))), (x0 + 13, 135), (x0, 135)], fill=tuple(int(q) for q in c))
        d.line((x0 + 1 + lean, top, x0 + 1, 135), fill=tuple(int(q * 1.22) for q in c), width=3)
        for ny in (47, 107):
            d.rectangle((x0 + 5, ny, x0 + 8, ny + 3), fill=(38, 32, 27))
    a = np.asarray(im).copy()
    a[110:, :, :3] = a[110:, :, :3] * np.linspace(1, 0.62, 26)[:, None, None]
    finish_face(f"fence{var}", Image.fromarray(a), 0.3)

# ------------------------------------------------------------ 상자, 가구, 차에 입히는 결 (무채색)
gh, gw = 64, 192
g = 0.8 + (tnoise(gh, gw, 1.6, 22, 1) - 0.5) * 0.24 + (tnoise(gh, gw, 12, 24, 2) - 0.5) * 0.2 + (rng.random((gh, gw)) - 0.5) * 0.07
sprites["grain"] = (rgba(steps(paint(g, (0, 0, 0), (255, 252, 246)), 12)).astype(np.uint8), 0, 0)
g = 0.84 + (tnoise(gh, gw, 9, 14, 3) - 0.5) * 0.18 - np.clip(tnoise(gh, gw, 14, 9, 4) * 5 - 3.6, 0, 1) * 0.42 + (rng.random((gh, gw)) - 0.5) * 0.05
sprites["rust"] = (rgba(steps(paint(g, (18, 8, 2), (255, 254, 250)), 12)).astype(np.uint8), 0, 0)


# 뾰족지붕의 기와와 박공벽의 판자: 기울어진 면에 게임이 직접 펴서 입혀요
y, x = np.mgrid[0:64 * 4, 0:64 * 4]
r2 = y // 32
v = 0.6 + np.random.default_rng(5).random(900)[(r2 * 9 + (x + (r2 % 2) * 20) // 40 % 7) % 900] * 0.24 + (fbm(N, N, 40) - 0.5) * 0.4
v *= 1 - 0.45 * (y % 32 < 6) - 0.22 * ((x + (r2 % 2) * 20) % 40 < 4)
c = paint(v, (24, 24, 26), (255, 248, 240)).reshape(64, 4, 64, 4, 3).mean((1, 3))
sprites["shingle"] = (rgba(steps(c, 11)).astype(np.uint8), 0, 0)
v = 0.72 + (tnoise(N, N, 6, 30, 8) - 0.5) * 0.18 - 0.34 * (y % 24 < 5)
c = paint(v, (12, 12, 16), (255, 251, 243)).reshape(64, 4, 64, 4, 3).mean((1, 3))
sprites["boards"] = (rgba(steps(c, 11)).astype(np.uint8), 0, 0)


# ------------------------------------------------------------ 땅에 놓이는 것
def lit_blobs(size, foot, blobs, leaf, seed, count, leaf_px):
    """둥근 덩어리들 겉에 잎을 뿌려서 나무를 만들어요"""
    r = np.random.default_rng(seed)
    q = 3
    im = Image.new("RGBA", (size[0] * q, size[1] * q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    trunk = (62, 49, 37)
    fx, fy = foot
    d.polygon([((fx - 3) * q, fy * q), ((fx + 4) * q, fy * q), ((fx + 2) * q, (fy - 42) * q), ((fx - 1.5) * q, (fy - 42) * q)], fill=trunk)
    d.polygon([((fx + 1) * q, fy * q), ((fx + 4) * q, fy * q), ((fx + 2) * q, (fy - 42) * q)], fill=(40, 31, 24))
    for bx, by, br in blobs:
        d.line((fx * q, (fy - 30) * q, (fx + bx) * q, (fy + by) * q), fill=trunk, width=q * 2)
    items = []
    for _ in range(count):
        bx, by, br = blobs[r.integers(len(blobs))]
        v = r.normal(size=3)
        v /= np.linalg.norm(v)
        v *= r.random() ** 0.25
        lit = np.clip(0.42 + 0.5 * (-0.55 * v[0] - 0.75 * v[1] + 0.3 * v[2]) + r.normal(0, 0.09) + (-by - 45) * 0.006, 0.08, 1)
        items.append((v[2] * br - by * 0.3, fx + bx + v[0] * br, fy + by + v[1] * br * 0.85, lit))
    items.sort()
    for _, x, y, lit in items:
        c = np.array(leaf[0]) * (1 - lit) + np.array(leaf[1]) * lit
        a, l = r.random() * 6.28, leaf_px * (0.7 + r.random() * 0.6)
        dx, dy = np.cos(a) * l, np.sin(a) * l * 0.7
        d.ellipse(((x - abs(dx) - 0.5) * q, (y - abs(dy) - 0.5) * q, (x + abs(dx) + 0.5) * q, (y + abs(dy) + 0.5) * q), fill=tuple(int(k) for k in c))
    a = np.asarray(im).reshape(size[1], q, size[0], q, 4).astype(np.float32)
    al = a[..., 3:].mean((1, 3))
    c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
    return np.dstack([steps(c, 9), (al > 127) * 255]).astype(np.uint8)


for var in range(4):
    r = np.random.default_rng(40 + var)
    blobs = [(0, -58, 15)] + [(float(np.cos(a) * 15), float(-44 + np.sin(a) * 9 - r.random() * 6), float(9 + r.random() * 4)) for a in np.linspace(0, 6.28, 7)[:-1] + r.random()]
    sprites[f"tree{var}"] = (lit_blobs((84, 92), (42, 86), blobs, ((22, 28, 17), (92, 102, 56)), var, 1700, 1.5), 42, 86)
# 겨울 나무: 앙상한 가지에 눈이 조금 얹혀요
for var in range(4):
    r = np.random.default_rng(140 + var)
    q = 4
    im = Image.new("RGBA", (84 * q, 92 * q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def branch(px, py, a, l, w):
        ex, ey = px + np.cos(a) * l, py + np.sin(a) * l * 0.9
        d.line((px * q, py * q, ex * q, ey * q), fill=(52, 43, 36), width=max(2, round(w * q)))
        d.line((px * q + 1, py * q - w * q * 0.3, ex * q + 1, ey * q - w * q * 0.3), fill=(82, 70, 58), width=max(1, round(w * q * 0.35)))
        if w < 2.2 and r.random() < 0.55 and abs(np.cos(a)) > 0.45:
            d.line((px * q, (py - w * 0.5) * q, ex * q, (ey - w * 0.5) * q), fill=(188, 196, 204), width=max(2, round(w * q * 0.7)))
        if w > 0.7:
            for _ in range(2 + (r.random() < 0.6)):
                k = 0.55 + 0.45 * r.random()
                branch(px + (ex - px) * k, py + (ey - py) * k, a + r.normal(0, 0.62), l * (0.55 + 0.25 * r.random()), w * 0.6)

    branch(42, 87, -1.57 + r.normal(0, 0.06), 30, 4.4)
    a = np.asarray(im).reshape(92, q, 84, q, 4).astype(np.float32)
    al = a[..., 3:].mean((1, 3))
    c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
    sprites[f"bare{var}"] = (np.dstack([steps(c, 9), (al > 85) * 255]).astype(np.uint8), 42, 86)
for var in range(3):
    im = Image.new("RGBA", (18 * 4, 14 * 4), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for _ in range(11):
        x, l = 36 + rng.normal(0, 9), 14 + rng.random() * 30
        c = np.array((92, 98, 52)) * (0.6 + rng.random() * 0.6)
        d.line((x, 54, x + rng.normal(0, 13), 54 - l), fill=tuple(int(k) for k in c), width=4)
    sprites[f"weed{var}"] = (np.asarray(im.resize((18, 14), Image.BOX).point(lambda v: v)).copy(), 9, 13)
    sprites[f"weed{var}"][0][..., 3] = (sprites[f"weed{var}"][0][..., 3] > 90) * 255
for var in range(4):
    w, h = 48, 26
    y, x = np.mgrid[0:h, 0:w]
    r = np.random.default_rng(80 + var)
    f = np.zeros((h, w))
    for i in range(15):
        a, far = r.random() * 6.28, (r.random() ** 1.4) * 17
        s = 7.5 if i == 0 else 0.7 + r.random() * 3.2
        cx, cy = 24 + (0 if i == 0 else np.cos(a) * far), 13 + (0 if i == 0 else np.sin(a) * far * 0.5)
        f += np.exp(-(((x - cx) / s) ** 2 + ((y - cy) / (s * 0.55)) ** 2))
    f += (r.random((h, w)) - 0.5) * 0.3
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = np.where((f > 1.0)[..., None], (46, 12, 11), (70, 20, 17))
    im[..., 3] = np.where(f > 0.5, np.where(f > 0.85, 215, 150), 0)
    sprites[f"blood{var}"] = (im, 24, 13)

# ------------------------------------------------------------ 한 장에 모으기
assert work.wait() == 0
sprites.update(pickle.load(open(packed, "rb")))
os.remove(packed)
SIZE = 4096
sheet = np.zeros((SIZE, SIZE, 4), np.uint8)
sheet[:4, :4] = 255                     # 왼쪽 위 흰 점: 무늬 없는 도형이 쓰는 자리
info = {}
x = y = 6
tall = 0
people = {}
same = {}                               # 똑같은 그림은 한 번만 넣어요
for name in sorted(sprites, key=lambda k: (-sprites[k][0].shape[0], k)):
    im, ax, ay = sprites[name]
    h, w = im.shape[:2]
    key = (h, w, im.tobytes())
    if key not in same:
        if x + w + 1 > SIZE:
            x, y, tall = 6 if y < 6 else 1, y + tall + 1, 0
        assert y + h + 1 <= SIZE, "한 장에 다 안 들어가요"
        sheet[y:y + h, x:x + w] = im
        same[key] = (x, y)
        x, tall = x + w + 1, max(tall, h)
    spot = [*same[key], w, h, int(ax), int(ay)]
    if name[0] != "@":
        info[name] = spot
        continue
    one, anim, d, i, k = name[1:].split("/")
    people.setdefault(one, {}).setdefault(anim, {}).setdefault((int(d), int(i)), []).append([int(k), *spot])
for one in people.values():
    for anim, f in one.items():
        n = max(i for _, i in f) + 1
        one[anim] = [f.get((d, i), []) for d in range(8) for i in range(n)]
sheet = sheet[:-(-(y + tall + 1) // 64) * 64]
small = "--small" in sys.argv
Image.fromarray(sheet).save(OUT + "/atlas.png", optimize=small, compress_level=9 if small else 1)
json.dump(info, open(OUT + "/atlas.json", "w"), separators=(",", ":"))
json.dump(people, open(OUT + "/people.json", "w"), separators=(",", ":"))
print(len(sprites), "장, 크기", sheet.shape[1], sheet.shape[0])
