"""구운 그림을 도트로 줄이고, 땅과 벽 무늬를 만들어 한 장(assets/art/atlas.png)에 모아요.
  python finish.py <bake_people이 저장한 폴더> <assets/art 폴더>
이름과 자리는 atlas.json에 적어요: 이름 -> [x, y, 너비, 높이, 기준점까지 x, 기준점까지 y]"""
import glob, json, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.cluster.vq import kmeans2, vq

RAW, OUT = sys.argv[1], sys.argv[2]
SS, CW, CH, FX, FY = 4, 96, 88, 48, 66
rng = np.random.default_rng(7)
sprites = {}          # 이름 -> (RGBA uint8 배열, 기준점 x, 기준점 y)


# ------------------------------------------------------------ 사람
def shrink(big):
    h, w = big.shape[0] // SS, big.shape[1] // SS
    b = big.reshape(h, SS, w, SS, 4).astype(np.float32)
    a = b[..., 3:] / 255.0
    cover = a.mean((1, 3))
    rgb = (b[..., :3] * a).sum((1, 3)) / np.maximum(a.sum((1, 3)), 1e-4)
    return rgb, cover[..., 0] > 0.5


people = {}
for path in sorted(glob.glob(RAW + "/*.png")):
    who, anim, n = os.path.basename(path)[:-4].rsplit("_", 2)
    rgb, on = shrink(np.asarray(Image.open(path).convert("RGBA")))
    # 살짝 또렷하게 한 다음, 가장자리 픽셀을 어둡게 해서 땅과 구분되게 해요
    blur = nd.gaussian_filter(rgb * on[..., None], (0.9, 0.9, 0)) / np.maximum(nd.gaussian_filter(on.astype(np.float32), 0.9), 1e-3)[..., None]
    rgb = np.clip(rgb + (rgb - blur) * 0.55, 0, 255)
    inner = nd.binary_erosion(on, np.array([[0, 1, 0], [1, 1, 1], [0, 1, 0]]))
    rgb[on & ~inner] *= 0.62
    grey = rgb.mean(-1, keepdims=True)
    rgb = np.clip((grey + (rgb - grey) * 0.86) * 1.3 + 5, 0, 255)
    rgb[~on] = 0
    for d in range(8):
        for i in range(int(n)):
            box = np.s_[d * CH:(d + 1) * CH, i * CW:(i + 1) * CW]
            people[f"{who}/{anim}/{d}/{i}"] = (rgb[box], on[box])
for who in sorted({k.split("/")[0] for k in people}):
    keys = [k for k in people if k.startswith(who + "/")]
    pix = np.concatenate([people[k][0][people[k][1]] for k in keys])
    # 몽둥이처럼 작은 것의 색도 잃지 않게, 채도가 높은 색을 더 많이 뽑아요
    vivid = pix[(pix.max(1) - pix.min(1)) > 34]
    pix = np.concatenate([pix] + [vivid[rng.choice(len(vivid), len(pix) // 3)]] * (len(vivid) > 0))
    pal, _ = kmeans2(pix[rng.choice(len(pix), min(16000, len(pix)), False)].astype(np.float64), 30, iter=16, seed=3, minit="++")
    for k in keys:
        rgb, on = people[k]
        ys, xs = np.nonzero(on)
        y0, y1, x0, x1 = ys.min(), ys.max() + 1, xs.min(), xs.max() + 1
        im = np.zeros((y1 - y0, x1 - x0, 4), np.uint8)
        part, m = rgb[y0:y1, x0:x1], on[y0:y1, x0:x1]
        im[m, :3] = np.clip(pal[vq(part[m].astype(np.float64), pal)[0]], 0, 255)
        im[m, 3] = 255
        sprites[k] = (im, FX - x0, FY - y0)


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
ck = cracks(N, 4, 0.8, 130)
asphalt = paint(base * 1.1 - 0.12, (62, 61, 60), (118, 115, 108))
asphalt *= (1 - 0.5 * ck)[..., None]
asphalt *= (1 - 0.35 * np.clip(fbm(N, N, 40) * 3.2 - 1.95, 0, 1))[..., None]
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


W4 = 128
for kind in ["siding", "plaster", "brick", "metal"]:
    for hp in [72, 150]:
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
            else:
                v = 0.6 + 0.16 * np.sin(x / 16 * 6.283) + (n1 - 0.5) * 0.12 - 0.3 * (y % 288 < 4)
                rust = np.clip(tnoise(H4, W4, 60, 9, seed + 5) * 3 - 1.9, 0, 1)
                v = v * (1 - 0.45 * rust)
            v = v * grime(H4, W4, seed + 9)
            v = np.where(y < 14, v * 0.55, v)                      # 처마 그늘
            v = np.where((y >= H4 - 12), v * 0.62, v)              # 바닥 닿는 곳
            for right in [False, True]:
                lay_face(f"wall_{kind}_{hp}_{var}_{'r' if right else 'l'}", rgba(paint(v, (12, 12, 16), (255, 251, 243))), right, 11)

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
for st in range(5):
    im, d = face_draw(18, 30)
    d.rectangle((0, 0, 71, 119), fill=(118, 108, 92))
    d.rectangle((0, 0, 71, 5), fill=(146, 135, 116))
    d.rectangle((-1, 110, 72, 119), fill=(150, 140, 122))
    glass = {0: (24, 29, 34), 1: (196, 142, 66), 2: (15, 14, 14), 3: (8, 8, 10), 4: (22, 25, 29)}[st]
    d.rectangle((7, 8, 64, 109), fill=glass)
    if st in (0, 4):
        d.polygon([(7, 70), (52, 8), (64, 8), (64, 16), (12, 90), (7, 90)], fill=(43, 52, 58))
    if st == 4:
        d.polygon([(7, 8), (30, 8), (18, 60), (22, 109), (7, 109)], fill=(92, 80, 66))
        d.polygon([(64, 8), (46, 8), (56, 60), (50, 109), (64, 109)], fill=(80, 69, 58))
        for sx in (12, 19, 53, 59):
            d.line((sx, 10, sx - 2, 108), fill=(62, 53, 45), width=2)
    if st in (0, 1, 4):
        d.rectangle((33, 8, 38, 109), fill=(104, 95, 80))
        d.rectangle((7, 54, 64, 59), fill=(104, 95, 80))
    d.rectangle((7, 8, 64, 13), fill=tuple(int(c * 0.5) for c in glass))
    if st == 3:
        # 틀에 남은 날카로운 유리 조각
        for tri in [[(7, 14), (7, 60), (17, 30)], [(7, 109), (30, 109), (13, 80)], [(64, 109), (64, 58), (55, 96), (44, 109)], [(64, 14), (44, 14), (60, 40)], [(24, 14), (34, 14), (28, 34)]]:
            d.polygon(tri, fill=(86, 101, 106))
            d.line((tri[0], tri[-1]), fill=(128, 144, 148), width=2)
    if st == 2:
        for i, (y0, dy) in enumerate([(14, 7), (40, -9), (64, 5), (88, -4)]):
            c = [(104, 80, 54), (88, 67, 46), (112, 88, 62), (82, 62, 43)][i]
            d.polygon([(-1, y0), (72, y0 + dy), (72, y0 + dy + 17), (-1, y0 + 17)], fill=c)
            d.line((0, y0 + 17, 72, y0 + dy + 17), fill=(34, 26, 19), width=4)
            for nx in (6, 64):
                d.ellipse((nx, y0 + 6 + dy * nx / 72, nx + 5, y0 + 11 + dy * nx / 72), fill=(30, 28, 26))
    finish_face(f"window{st}", im)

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
SIZE = 2048
sheet = np.zeros((SIZE, SIZE, 4), np.uint8)
sheet[:4, :4] = 255                     # 왼쪽 위 흰 점: 무늬 없는 도형이 쓰는 자리
info = {}
x = y = 6
tall = 0
for name in sorted(sprites, key=lambda k: (-sprites[k][0].shape[0], k)):
    im, ax, ay = sprites[name]
    h, w = im.shape[:2]
    if x + w + 2 > SIZE:
        x, y, tall = 6 if y < 6 else 2, y + tall + 2, 0
    assert y + h + 2 <= SIZE, "한 장에 다 안 들어가요"
    sheet[y:y + h, x:x + w] = im
    info[name] = [x, y, w, h, int(ax), int(ay)]
    x, tall = x + w + 2, max(tall, h)
os.makedirs(OUT, exist_ok=True)
Image.fromarray(sheet).save(OUT + "/atlas.png", optimize="--small" in sys.argv, compress_level=9 if "--small" in sys.argv else 1)
json.dump(info, open(OUT + "/atlas.json", "w"), separators=(",", ":"))
print(len(info), "장, 쓴 높이", y + tall)
