"""구운 그림을 줄이고, 땅과 벽 무늬를 만들어 한 장(assets/art/atlas.png)에 모아요.
  python finish.py <bake_people이 저장한 폴더> <bake_props가 저장한 폴더> <assets/art 폴더> [--small]
이름과 자리는 atlas.json에 적어요: 이름 -> [x, y, 너비, 높이, 기준점까지 x, 기준점까지 y, 배율]
배율 2 = 게임의 1픽셀을 그림의 2픽셀로 저장했다는 뜻이에요.
사람은 people.json에 적어요: 누구 -> 동작 -> [방향 * 장수 + 장] -> [재질, 위와 같은 일곱 숫자]들"""
import json, os, pickle, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage as nd

RAW, PROPS, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
rng = np.random.default_rng(7)
sprites = {}          # 이름 -> (RGBA uint8 배열, 기준점 x, 기준점 y, 배율)
solid = set()         # 가장자리까지 꽉 찬 무늬: 둘레를 늘여서 옆 그림이 새어 들지 않게 해요
os.makedirs(OUT, exist_ok=True)
HERE = os.path.dirname(os.path.abspath(__file__))


def fresh(cache, sources):
    return os.path.exists(cache) and os.path.getmtime(cache) > max(map(os.path.getmtime, sources))


# 사람과 물건은 따로 도는 프로그램에서 줄이고, 그동안 여기서는 땅과 벽을 만들어요
packed = OUT + "/.shrunk.pickle"
work = subprocess.Popen([sys.executable, os.path.join(HERE, "shrink.py"), RAW, PROPS, packed])

# ------------------------------------------------------------ 건물 바깥벽, 문, 간판 (facades.py), 방 안쪽 벽과 승강기 (interiors.py)
for tool, needs in {"facades": ["facades"], "interiors": ["interiors", "facades"]}.items():
    cache = PROPS + f"/{tool}.pickle"
    if not fresh(cache, [f"{HERE}/{n}.py" for n in needs]):
        subprocess.run([sys.executable, f"{HERE}/{tool}.py", "--pack", cache], check=True)
    for name, im in pickle.load(open(cache, "rb")).items():
        sprites[name] = (im, 0, 0, 2)
        solid.add(name)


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
    """가늘게 갈라진 금 (이어 붙일 수 있게 둘러서 그려요)"""
    im = np.zeros((n, n), np.float32)
    for _ in range(count):
        p, a = rng.random(2) * n, rng.random() * 6.28
        for _ in range(int(length * (0.4 + rng.random()))):
            a += rng.normal(0, 0.16)
            p += (np.cos(a), np.sin(a))
            im[int(p[1]) % n, int(p[0]) % n] = 1
            if rng.random() < 0.02:
                a += rng.choice([-1, 1]) * 0.9
    return np.clip(nd.gaussian_filter(im, 0.55 * width, mode="wrap") * 2.0, 0, 1)


def paint(v, dark, light):
    v = np.clip(v, 0, 1)[..., None]
    return np.array(dark, np.float32) * (1 - v) + np.array(light, np.float32) * v


# ------------------------------------------------------------ 땅: 8x8칸짜리 무늬를 마름모로 눕혀요 (바닥과 지붕은 4x4칸)
T = 128                                  # 한 칸을 그리는 점의 수


def lay_ground(name, tex, alpha=None):
    n = tex.shape[0]
    cells = n // T
    w, h, s = cells * 128, cells * 64, 2
    py, px = np.mgrid[0:h * s, 0:w * s].astype(np.float32)
    sx, sy = (px + 0.5) / s - w / 2, (py + 0.5) / s
    tx, ty = ((sx / 64 + sy / 32) / 2 * T).astype(int) % n, ((sy / 32 - sx / 64) / 2 * T).astype(int) % n
    im = np.full((h, w, 4), 255, np.uint8)
    im[..., :3] = np.clip(tex[ty, tx].reshape(h, s, w, s, 3).mean((1, 3)), 0, 255)
    if alpha is not None:
        im[..., 3] = np.clip(alpha[ty, tx].reshape(h, s, w, s).mean((1, 3)), 0, 255)
    sprites[name] = (im, w // 2, 0, 2)
    solid.add(name)


N = T * 8
yy, xx = np.mgrid[0:N, 0:N]
speck = rng.random((N, N))
fine = nd.gaussian_filter(speck, 0.9, mode="wrap") - 0.5
wide = fbm(N, N, 340) - 0.5
mid = fbm(N, N, 70) - 0.5

# 차도: 고르고 짙은 아스팔트. 자갈 알갱이가 곱고, 새로 메운 자리가 가끔 있어요
v = 0.5 + wide * 0.45 + mid * 0.2 + fine * 1.5
asphalt = paint(v, (84, 87, 92), (120, 123, 127))
patch = np.ones((N, N), np.float32)
for x0, y0, w0, h0 in [(150, 610, 230, 96), (690, 180, 110, 260)]:
    patch[y0:y0 + h0, x0:x0 + w0] = 0.86
    patch[y0:y0 + 3, x0:x0 + w0] = patch[y0:y0 + h0, x0:x0 + 3] = 0.72
asphalt *= patch[..., None] * (1 - 0.3 * cracks(N, 3, 1.1, 190))[..., None]
lay_ground("asphalt", asphalt)

# 인도: 밝은 회색 보도블록을 엇갈려 깔아요
bh, bw = 32, 64
row = yy // bh
bx = (xx + (row % 2) * (bw // 2)) % N
tone = rng.random(4096)[(row * 37 + bx // bw * 5) % 4096]
jy, jx = yy % bh, bx % bw
v = 0.55 + (tone - 0.5) * 0.3 + wide * 0.35 + fine * 0.7
walk = paint(v, (158, 158, 156), (204, 203, 198))
walk = np.where((tone > 0.93)[..., None], walk * np.array((0.86, 0.87, 0.9)), walk)
walk *= (1 - 0.3 * ((jy < 2) | (jx < 2)) + 0.05 * ((jy == 2) | (jx == 2)))[..., None]
walk *= (1 - 0.14 * np.clip(fbm(N, N, 90) * 3 - 1.7, 0, 1))[..., None]
lay_ground("walk", walk)

# 풀밭: 잔디 결이 보이는 초록. 드문드문 흙이 드러나요
blade = nd.gaussian_filter(rng.random((N, N)), (2.4, 0.7), mode="wrap") + nd.gaussian_filter(rng.random((N, N)), (0.7, 2.4), mode="wrap") - 1
v = 0.5 + wide * 0.7 + mid * 0.6 + blade * 2.6
grass = paint(v, (50, 72, 34), (120, 142, 70))
dirt = paint(0.5 + mid * 0.8 + fine * 1.4, (92, 78, 58), (138, 120, 92))
k = np.clip(fbm(N, N, 150) * 7 - 4.6, 0, 1)[..., None]
lay_ground("grass", grass * (1 - k) + dirt * k)
lay_ground("sand", paint(0.5 + wide * 0.5 + mid * 0.5 + fine * 0.9 + 0.06 * np.sin((yy + 60 * wide) / N * 6.283 * 18), (176, 158, 118), (222, 206, 166)))
deep = fbm(N, N, 200) * 0.7 + fbm(N, N, 36) * 0.3
snow = paint(deep * 1.2 + fine * 0.3, (186, 198, 214), (243, 247, 251))
lay_ground("snow", snow, np.clip(deep * 5 - 0.9, 0, 1) * 238)
lay_ground("slush", snow * 0.95, np.clip(deep * 5 - 2.2, 0, 1) * 165)

# 바닥과 지붕은 무채색으로 만들고, 건물마다 다른 색은 게임에서 곱해요
N = T * 4
yy, xx = np.mgrid[0:N, 0:N]
fine = nd.gaussian_filter(rng.random((N, N)), 0.9, mode="wrap") - 0.5
plank = yy // 16
off = (rng.random(64) * 256).astype(int)[plank]
pid = plank * 4 + (xx + off) // 180 % 3
wood = 0.76 + (rng.random(400)[pid] - 0.5) * 0.18 + (tnoise(N, N, 3, 90) - 0.5) * 0.14 + (fbm(N, N, 160) - 0.5) * 0.12
wood *= 1 - 0.24 * (yy % 16 == 0) - 0.2 * ((xx + off) % 180 == 0)
lay_ground("floor_wood", paint(wood, (40, 36, 34), (255, 250, 240)))
tile = 0.85 + (rng.random(300)[(yy // 64) * 8 + xx // 64] - 0.5) * 0.06 + (fbm(N, N, 120) - 0.5) * 0.1 + fine * 0.12
tile *= 1 - 0.2 * ((yy % 64 < 2) | (xx % 64 < 2))
lay_ground("floor_tile", paint(tile, (24, 24, 26), (255, 253, 249)))
bare = 0.78 + (fbm(N, N, 150) - 0.5) * 0.24 + fine * 0.2
bare *= 1 - 0.22 * ((yy % 256 < 2) | (xx % 256 < 2)) - 0.2 * cracks(N, 2, 1.0, 130)
lay_ground("floor_bare", paint(bare, (24, 24, 26), (255, 253, 249)))
# 업종마다 다른 바닥 (scripts/interiors.gd의 LOOKS): 융단, 호텔 무늬 융단, 대리석, 병원 장판, 바둑판, 작은 타일, 노래방 네온, 피씨방의 번들거리는 검은 타일
r3 = np.random.default_rng(303)
pile = nd.gaussian_filter(r3.random((N, N)), 0.7, mode="wrap") - 0.5
carpet = 0.8 + pile * 0.7 + (fbm(N, N, 130) - 0.5) * 0.1 + 0.03 * ((xx // 64 + yy // 64) % 2)
lay_ground("floor_carpet", paint(carpet, (20, 20, 22), (255, 252, 248)))
u, v = xx % 64 - 31.5, yy % 64 - 31.5
dia = np.abs(u) + np.abs(v)
ring = np.hypot(u, v)
motif = 0.62 + pile * 0.4 + 0.3 * ((dia > 27) & (dia < 31)) + 0.26 * (ring < 6) + 0.2 * ((ring > 11) & (ring < 14)) - 0.1 * (dia > 34)
lay_ground("floor_pattern", paint(motif, (14, 10, 12), (255, 244, 220)))
vein = np.abs(fbm(N, N, 210) - 0.5)
vein2 = np.abs(fbm(N, N, 120) - 0.5)
marble = 0.94 - 0.2 * np.exp(-vein * 60) - 0.09 * np.exp(-vein2 * 70) + (r3.random(64)[(yy // 128) * 4 + xx // 128] - 0.5) * 0.05
marble *= 1 - 0.16 * ((yy % 128 < 2) | (xx % 128 < 2))
lay_ground("floor_marble", paint(marble, (30, 28, 28), (255, 253, 249)))
vinyl = 0.9 + (fbm(N, N, 170) - 0.5) * 0.05 + (r3.random((N, N)) > 0.985) * -0.1 - 0.06 * (xx % 256 < 2)
lay_ground("floor_vinyl", paint(nd.gaussian_filter(vinyl, 0.6, mode="wrap"), (24, 26, 28), (255, 255, 252)))
check = np.where((xx // 64 + yy // 64) % 2 == 0, 0.95, 0.42) + fine * 0.08 + (fbm(N, N, 120) - 0.5) * 0.08
check *= 1 - 0.14 * ((yy % 64 < 2) | (xx % 64 < 2))
lay_ground("floor_checker", paint(check, (20, 18, 18), (255, 250, 242)))
little = 0.86 + (r3.random(1024)[(yy // 32) % 16 * 16 + (xx // 32) % 16] - 0.5) * 0.1 + fine * 0.08 + (fbm(N, N, 130) - 0.5) * 0.08
little *= 1 - 0.3 * ((yy % 32 < 2) | (xx % 32 < 2))
lay_ground("floor_small", paint(little, (26, 26, 28), (255, 253, 249)))
hues = np.array([(58, 26, 104), (30, 34, 112), (104, 24, 92), (24, 62, 116), (72, 22, 110)], np.float32)
neon = hues[r3.integers(0, 5, 64)][(yy // 64) * 8 + xx // 64]
shine = np.clip(1 - np.maximum(np.abs(u), np.abs(v)) / 40, 0, 1)[..., None]
neon = neon * (0.75 + 0.7 * shine) + 14 * (fbm(N, N, 90)[..., None] - 0.5)
seam = np.maximum(np.abs(u), np.abs(v)) > 30.2
neon = np.where(seam[..., None], np.where(((xx // 64 * 3 + yy // 64) % 4 < 2)[..., None], np.array((255, 74, 190)), np.array((64, 190, 255))) * 0.8, neon)
spark = r3.random((N, N)) > 0.9985
neon = neon + nd.gaussian_filter(spark.astype(np.float32), 1.0, mode="wrap")[..., None] * 700
lay_ground("floor_neon", neon)
gloss = 0.66 + (fbm(N, N, 200) - 0.5) * 0.5 + fine * 0.05
gloss *= 1 - 0.3 * ((yy % 128 < 2) | (xx % 128 < 2))
lay_ground("floor_gloss", paint(gloss, (22, 22, 26), (255, 255, 255)))

roof = 0.8 + (fbm(N, N, 150) - 0.5) * 0.18 + fine * 0.3
roof *= 1 - 0.12 * (xx % 128 < 3) + 0.05 * (xx % 128 == 3)
roof *= 1 - 0.1 * np.clip(fbm(N, N, 70) * 4 - 2.4, 0, 1)
lay_ground("roof", paint(roof, (28, 28, 30), (255, 253, 249)))


# ------------------------------------------------------------ 반듯한 벽 그림들. 게임이 기울여서 입혀요
def flat(name, a, k):
    """k배로 크게 만든 무늬를 2배 크기로 줄여서 넣어요"""
    h, w = a.shape[0] // k, a.shape[1] // k
    a = a.astype(np.float32).reshape(h, k, w, k, -1)
    if a.shape[-1] == 3:
        c, al = a.mean((1, 3)), np.full((h, w, 1), 255, np.float32)
        solid.add(name)
    else:
        al = a[..., 3:].mean((1, 3))
        c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
    sprites[name] = (np.dstack([np.clip(c, 0, 255), al]).astype(np.uint8), 0, 0, 2)


# 방 안쪽 벽: 깨끗하게 칠한 벽과 굽도리
for var in range(4):
    H4, W4 = 72 * 4, 128
    y = np.mgrid[0:H4, 0:W4][0]
    v = 0.86 + (tnoise(H4, W4, 60, 60, var) - 0.5) * 0.06 + (rng.random((H4, W4)) - 0.5) * 0.03
    v *= 1 - 0.16 * np.clip(1 - y / 40.0, 0, 1)
    v = np.where(y > H4 - 22, 0.97, v)
    v = np.where((y > H4 - 24) & (y <= H4 - 22), 0.6, v)
    v = np.where(y > H4 - 4, 0.6, v)
    flat(f"inner_{var}", paint(v, (14, 13, 16), (255, 252, 246)), 2)


def board(w, h, q=8):
    im = Image.new("RGBA", (w * q, h * q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    return im, lambda x0, y0, x1, y1, c: d.rectangle((x0 * q, y0 * q, x1 * q - 1, y1 * q - 1), fill=c), d


# 가게의 차양 (색은 게임에서 곱해요), 바깥 비상계단, 에어컨 실외기
im, box, d = board(32, 13)
for i in range(8):
    box(i * 4, 0, i * 4 + 4, 11.4 + (i % 2) * 0.6, (244, 242, 238) if i % 2 else (168, 166, 162))
box(0, 0, 32, 1, (120, 118, 116)); box(0, 9.2, 32, 9.5, (110, 108, 106))
flat("awning", np.asarray(im), 4)
im, box, d = board(32, 50)
iron, lit = (48, 50, 54), (92, 96, 100)
box(0, 44.5, 32, 47, iron); box(0, 44.5, 32, 45.1, lit); box(0, 28, 32, 28.9, lit)
for x in np.arange(0.5, 32, 2.6):
    box(x, 28, x + 0.6, 44.5, iron)
for x in (4.5, 9.5):
    d.line((x * 8, 0, (x + 15) * 8, 44.5 * 8), fill=iron, width=9)
for i in range(12):
    d.line(((5 + i * 1.25) * 8, i * 3.7 * 8, (10.5 + i * 1.25) * 8, i * 3.7 * 8), fill=lit, width=6)
flat("escape", np.asarray(im), 4)
im, box, d = board(13, 11)
box(0, 0, 13, 9.8, (222, 224, 224)); box(0, 0, 13, 0.6, (244, 245, 245)); box(0, 9.2, 13, 9.8, (170, 173, 174))
d.ellipse((10, 9, 68, 67), fill=(84, 90, 94))
for r in (26, 19, 12):
    d.ellipse((39 - r, 38 - r, 39 + r, 38 + r), outline=(130, 136, 140), width=2)
d.ellipse((34, 33, 44, 43), fill=(190, 194, 196))
box(9.6, 1.6, 12, 8, (196, 199, 200)); box(1, 9.8, 2.6, 11, (70, 72, 74)); box(10, 9.8, 11.6, 11, (70, 72, 74))
flat("aircon", np.asarray(im), 4)

# 울타리: 세로 널을 댄 나무 담, 흰 말뚝 담, 철망
for var in range(3):
    im, box, d = board(32, 34)
    if var == 1:
        for y0 in (12, 25):
            box(0, y0, 32, y0 + 2, (214, 214, 208))
        for i in range(8):
            x0 = i * 4 + 0.5
            d.polygon([(x0 * 8, 8 * 8), ((x0 + 1.4) * 8, 5.6 * 8), ((x0 + 2.8) * 8, 8 * 8), ((x0 + 2.8) * 8, 34 * 8), (x0 * 8, 34 * 8)], fill=(240, 240, 235))
            box(x0 + 2.3, 8, x0 + 2.8, 34, (196, 196, 190))
    else:
        for i in range(8):
            c = np.array((168, 128, 88) if var == 0 else (128, 104, 84)) * (0.9 + rng.random() * 0.2)
            box(i * 4, 5 + rng.random() * 0.8, i * 4 + 3.7, 34, tuple(int(q) for q in c))
            box(i * 4 + 3.2, 5.8, i * 4 + 3.7, 34, tuple(int(q * 0.76) for q in c))
            box(i * 4 + 3.7, 6, i * 4 + 4, 34, (58, 45, 34))
        box(0, 4, 32, 5.6, (136, 102, 70) if var == 0 else (100, 82, 66))
        box(0, 4, 32, 4.4, (196, 156, 112) if var == 0 else (150, 126, 104))
    a = np.asarray(im).copy()
    a[-40:, :, :3] = a[-40:, :, :3] * np.linspace(1, 0.72, 40)[:, None, None]
    flat(f"fence{var}", a, 4)

# ------------------------------------------------------------ 상자, 가구, 차에 입히는 결 (무채색)
gh, gw = 128, 384
g = 0.88 + (tnoise(gh, gw, 2.4, 60, 1) - 0.5) * 0.14 + (tnoise(gh, gw, 24, 60, 2) - 0.5) * 0.12 + (rng.random((gh, gw)) - 0.5) * 0.03
flat("grain", paint(g, (0, 0, 0), (255, 252, 246)), 1)
g = 0.94 + (tnoise(gh, gw, 30, 40, 3) - 0.5) * 0.08 + (rng.random((gh, gw)) - 0.5) * 0.03
flat("rust", paint(g, (18, 12, 8), (255, 254, 252)), 1)

# 뾰족지붕의 기와와 박공벽의 판자: 기울어진 면에 게임이 직접 펴서 입혀요
y, x = np.mgrid[0:256, 0:256]
r2 = y // 16
sx = (x + (r2 % 2) * 12) % 256
v = 0.74 + (np.random.default_rng(5).random(900)[(r2 * 13 + sx // 24) % 900] - 0.5) * 0.22 + (rng.random((256, 256)) - 0.5) * 0.08
v *= 1 - 0.36 * (y % 16 < 2) - 0.2 * (sx % 24 < 1.5) + 0.05 * (y % 16 > 13)
flat("shingle", paint(v, (24, 24, 26), (255, 252, 248)), 2)
v = 0.9 - 0.24 * (y % 12 < 2) - 0.05 * (y % 12) / 12 + (rng.random((256, 256)) - 0.5) * 0.02
flat("boards", paint(v, (12, 12, 16), (255, 253, 249)), 2)


# ------------------------------------------------------------ 땅에 놓이는 것
def melt(im, q):
    """q배로 크게 그린 것을 2배 크기로"""
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[0] // q, a.shape[1] // q
    a = a.reshape(h, q, w, q, 4)
    al = a[..., 3:].mean((1, 3))
    c = (a[..., :3] * a[..., 3:]).sum((1, 3)) / np.maximum(a[..., 3:].sum((1, 3)), 1e-3)
    return np.dstack([np.clip(c, 0, 255), al]).astype(np.uint8)


def leafy(size, foot, blobs, dark, light, seed, count, leaf):
    """둥근 덩어리들 겉에 잎을 뿌려서 나무를 만들어요"""
    r = np.random.default_rng(seed)
    q = 6
    im = Image.new("RGBA", (size[0] * q, size[1] * q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    fx, fy = foot
    bark, shade = (108, 88, 70), (70, 56, 45)
    d.polygon([((fx - 2.6) * q, fy * q), ((fx + 2.8) * q, fy * q), ((fx + 1.5) * q, (fy - 44) * q), ((fx - 1.3) * q, (fy - 44) * q)], fill=bark)
    d.polygon([((fx + 0.6) * q, fy * q), ((fx + 2.8) * q, fy * q), ((fx + 1.5) * q, (fy - 44) * q), ((fx + 0.4) * q, (fy - 44) * q)], fill=shade)
    for bx, by, br in blobs:
        d.line((fx * q, (fy - 30) * q, (fx + bx) * q, (fy + by) * q), fill=shade, width=q * 2)
        d.ellipse(((fx + bx - br * 0.8) * q, (fy + by - br * 0.7) * q, (fx + bx + br * 0.8) * q, (fy + by + br * 0.7) * q), fill=dark)
    items = []
    for _ in range(count):
        bx, by, br = blobs[r.integers(len(blobs))]
        v = r.normal(size=3)
        v /= np.linalg.norm(v)
        v *= r.random() ** 0.25
        lit = np.clip(0.42 + 0.46 * (-0.55 * v[0] - 0.75 * v[1] + 0.3 * v[2]) + r.normal(0, 0.09) + (-by - 45) * 0.007, 0.05, 1)
        items.append((v[2] * br - by * 0.3, fx + bx + v[0] * br, fy + by + v[1] * br * 0.85, lit))
    items.sort()
    for _, x, y, lit in items:
        c = np.array(dark) * (1 - lit) + np.array(light) * lit
        a, l = r.random() * 6.28, leaf * (0.7 + r.random() * 0.6)
        dx, dy = np.cos(a) * l, np.sin(a) * l * 0.7
        nx, ny = -np.sin(a) * l * 0.55, np.cos(a) * l * 0.4
        d.polygon([((x - dx) * q, (y - dy) * q), ((x + nx) * q, (y + ny) * q), ((x + dx) * q, (y + dy) * q), ((x - nx) * q, (y - ny) * q)], fill=tuple(int(k) for k in c))
    return melt(im, q // 2)


for var in range(4):
    r = np.random.default_rng(40 + var)
    blobs = [(0, -62, 16)] + [(float(np.cos(a) * 16), float(-47 + np.sin(a) * 9 - r.random() * 6), float(10 + r.random() * 4)) for a in np.linspace(0, 6.28, 8)[:-1] + r.random()]
    sprites[f"tree{var}"] = (leafy((88, 96), (44, 90), blobs, (38, 60, 30), (150, 176, 88), var, 4200, 1.7), 88, 180, 2)
    sprites[f"fall{var}"] = (leafy((88, 96), (44, 90), blobs, *[((110, 52, 20), (240, 164, 60)), ((112, 72, 22), (244, 200, 82)), ((96, 34, 22), (214, 96, 56)), ((84, 76, 30), (206, 188, 84))][var], var, 4200, 1.7), 88, 180, 2)
# 겨울 나무: 앙상한 가지에 눈이 조금 얹혀요
for var in range(4):
    r = np.random.default_rng(140 + var)
    q = 8
    im = Image.new("RGBA", (84 * q, 92 * q), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def branch(px, py, a, l, w):
        ex, ey = px + np.cos(a) * l, py + np.sin(a) * l * 0.9
        d.line((px * q, py * q, ex * q, ey * q), fill=(74, 62, 53), width=max(3, round(w * q)))
        d.line((px * q + 1, py * q - w * q * 0.3, ex * q + 1, ey * q - w * q * 0.3), fill=(112, 96, 82), width=max(1, round(w * q * 0.35)))
        if w < 2.2 and r.random() < 0.55 and abs(np.cos(a)) > 0.45:
            d.line((px * q, (py - w * 0.5) * q, ex * q, (ey - w * 0.5) * q), fill=(226, 233, 240), width=max(2, round(w * q * 0.6)))
        if w > 0.6:
            for _ in range(2 + (r.random() < 0.6)):
                k = 0.55 + 0.45 * r.random()
                branch(px + (ex - px) * k, py + (ey - py) * k, a + r.normal(0, 0.62), l * (0.55 + 0.25 * r.random()), w * 0.6)

    branch(42, 87, -1.57 + r.normal(0, 0.06), 30, 4.2)
    sprites[f"bare{var}"] = (melt(im, 4), 84, 172, 2)
for var in range(3):
    im = Image.new("RGBA", (18 * 8, 14 * 8), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for _ in range(16):
        x, l = 72 + rng.normal(0, 17), 24 + rng.random() * 56
        c = np.array((124, 146, 72)) * (0.65 + rng.random() * 0.55)
        tip = x + rng.normal(0, 24)
        d.polygon([(x - 3, 108), (x + 3, 108), (tip, 108 - l)], fill=tuple(int(k) for k in c))
    sprites[f"weed{var}"] = (melt(im, 4), 18, 27, 2)
for var in range(4):
    w, h = 96, 52
    y, x = np.mgrid[0:h, 0:w] / 2
    r = np.random.default_rng(80 + var)
    f = np.zeros((h, w))
    for i in range(17):
        a, far = r.random() * 6.28, (r.random() ** 1.4) * 17
        s = 7.5 if i == 0 else 0.6 + r.random() * 3.2
        cx, cy = 24 + (0 if i == 0 else np.cos(a) * far), 13 + (0 if i == 0 else np.sin(a) * far * 0.5)
        f += np.exp(-(((x - cx) / s) ** 2 + ((y - cy) / (s * 0.55)) ** 2))
    f += (nd.gaussian_filter(r.random((h, w)), 1.0) - 0.5) * 0.5
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = paint(np.clip(1.4 - f, 0, 1), (62, 10, 10), (112, 22, 18))
    im[..., 3] = np.clip((f - 0.42) * 6, 0, 1) * 205
    sprites[f"blood{var}"] = (im, 48, 26, 2)

# ------------------------------------------------------------ 한 장에 모으기
assert work.wait() == 0
sprites.update(pickle.load(open(packed, "rb")))
os.remove(packed)
WIDE, TALLEST, GAP = 8192, 16384, 4
info, people, same, spots = {}, {}, {}, []
x, y, tall = 16, 0, 0                   # 왼쪽 위 흰 점: 무늬 없는 도형이 쓰는 자리
for name in sorted(sprites, key=lambda k: (-sprites[k][0].shape[0], k)):
    im, ax, ay, r = sprites[name]
    h, w = im.shape[:2]
    key = (h, w, im.tobytes())
    if key not in same:                 # 똑같은 그림은 한 번만 넣어요
        if x + w + GAP * 2 > WIDE:
            x, y, tall = 0, y + tall, 0
        same[key] = (x + GAP, y + GAP)
        spots.append((x + GAP, y + GAP, im, name in solid))
        x, tall = x + w + GAP * 2, max(tall, h + GAP * 2)
    spot = [*same[key], w, h, round(float(ax), 2), round(float(ay), 2), r]
    if name[0] != "@":
        info[name] = spot
        continue
    one, anim, d, i, k = name[1:].split("/")
    people.setdefault(one, {}).setdefault(anim, {}).setdefault((int(d), int(i)), []).append([int(k), *spot])
high = -(-(y + tall) // 64) * 64
assert high <= TALLEST, "한 장에 다 안 들어가요"
sheet = np.zeros((high, WIDE, 4), np.uint8)
sheet[:12, :12] = 255
for x, y, im, full in spots:
    h, w = im.shape[:2]
    if full:
        sheet[y - GAP:y + h + GAP, x - GAP:x + w + GAP] = np.pad(im, ((GAP, GAP), (GAP, GAP), (0, 0)), "edge")
    else:
        sheet[y:y + h, x:x + w] = im
for one in people.values():
    for anim, f in one.items():
        n = max(i for _, i in f) + 1
        # 조각은 재질 번호 순서로 덧그려야 이음매가 안 보여요
        one[anim] = [sorted(f.get((d, i), [])) for d in range(8) for i in range(n)]
small = "--small" in sys.argv
Image.fromarray(sheet).save(OUT + "/atlas.png", optimize=small, compress_level=9 if small else 1)
json.dump(info, open(OUT + "/atlas.json", "w"), separators=(",", ":"))
json.dump(people, open(OUT + "/people.json", "w"), separators=(",", ":"))
print(len(sprites), "장, 크기", sheet.shape[1], sheet.shape[0], round(os.path.getsize(OUT + "/atlas.png") / 1e6, 1), "MB")
