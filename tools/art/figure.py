"""큰 사람, 모형, 물건 그림을 줄여서 assets/art/figure.png 한 장과 자리표 figure.json에 모아요.
  python tools/art/figure.py 구운폴더      (bake_figure.gd와 bake_items.gd가 저장한 폴더)
자리표: layers = 옷마다 [자리 x, y, 너비, 높이, 큰 그림 안의 x, y], doll = 모형의 부위마다 같은 모양, icons = 물건마다 [x, y, 너비, 높이],
  map = 모형의 어디가 어느 부위인지 (10픽셀마다 한 글자)"""
import glob, json, os, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from PIL import Image

SRC = sys.argv[1]
W, H = 500, 960
ICON = 128
WIDE = 2048
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "art", "figure")
# 모형은 우리를 마주 보고 서 있어서, 화면 오른쪽이 왼팔이에요
NAMES = {0: "head", 1: "neck", 2: "chest", 3: "belly"}
for i, n in enumerate(["arm", "hand", "thigh", "shin", "foot"]):
    NAMES[4 + i] = "r_" + n
    NAMES[20 + i] = "l_" + n


def small(a, w, h):
    """투명도를 곱한 채로 줄여서 가장자리가 지저분해지지 않아요"""
    a = a.astype(np.float32) / 255.0
    a[..., :3] *= a[..., 3:]
    out = np.stack([np.asarray(Image.fromarray(a[..., k]).resize((w, h), Image.BOX if a.shape[1] % w == 0 else Image.LANCZOS)) for k in range(4)], -1)
    out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))


def load(name):
    return np.asarray(Image.open(os.path.join(SRC, name + ".png")).convert("RGBA"))


def crop(im):
    box = im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()
    return im.crop(box), box


def layer(name):
    im, box = crop(small(load(name), W, H))
    return name, im, box


def icon(name):
    raw, _ = crop(Image.fromarray(load(name)))
    if "glove" in name:      # 벌린 두 손을 가까이 모아요
        one, _ = crop(raw.crop((0, 0, raw.width // 2, raw.height)))
        raw = Image.new("RGBA", (one.width * 2 + 24, one.height))
        raw.paste(one, (0, 0))
        raw.paste(one.transpose(Image.FLIP_LEFT_RIGHT), (one.width + 24, 0))
    k = (ICON - 4) / max(raw.size)
    return name[2:], small(np.asarray(raw), max(1, round(raw.width * k)), max(1, round(raw.height * k)))


names = [os.path.basename(p)[:-4] for p in glob.glob(SRC + "/*.png")]
boxes, pics = {}, {}
with ThreadPoolExecutor() as pool:
    for name, im, box in pool.map(layer, [n for n in names if n not in ("doll", "parts", "items") and not n.startswith("i_")]):
        pics["layers", name] = im
        boxes["layers", name] = box[:2]
    for name, im in pool.map(icon, [n for n in names if n.startswith("i_")]):
        pics["icons", "a:" + name] = im

doll, parts = load("doll"), np.rint(load("parts")[..., 0] / 255.0 * 32.0).astype(int)
grid = np.full((H // 10, W // 10), ".")
for k, name in NAMES.items():
    one = doll.copy()
    one[..., 3] = np.where(parts == k, one[..., 3], 0)
    im, box = crop(small(one, W, H))
    pics["doll", name] = im
    boxes["doll", name] = box[:2]
    sel = (parts[15::30, 15::30] == k) & (doll[15::30, 15::30, 3] > 0)
    grid[sel] = chr(97 + list(NAMES).index(k))

d = json.load(open(SRC + "/items.json"))
sheet = load("items")
for i, name in enumerate(d["ids"]):
    x, y = i % d["per"] * d["px"], i // d["per"] * d["px"]
    im, _ = crop(small(sheet[y:y + d["px"], x:x + d["px"]], ICON, ICON))
    pics["icons", name] = im

# 큰 것부터 줄 맞춰 담아요. 4의 배수로 띄워서 압축해도 옆 그림이 번지지 않아요
at = {"size": [W, H], "layers": {}, "doll": {}, "icons": {}, "map": ["".join(r) for r in grid], "keys": list(NAMES.values())}
x = y = tall = 0
spots = []
for key, im in sorted(pics.items(), key=lambda e: (-e[1].height, e[0])):
    w, h = [(v + 8 + 3) // 4 * 4 for v in im.size]
    if x + w > WIDE:
        x, y, tall = 0, y + tall, 0
    spots.append((im, x + 4, y + 4))
    at[key[0]][key[1]] = [x + 4, y + 4, im.width, im.height, *boxes.get(key, ())]
    x += w
    tall = max(tall, h)
out = Image.new("RGBA", (WIDE, (y + tall + 3) // 4 * 4))
for im, x, y in spots:
    out.paste(im, (x, y))
out.save(OUT + ".png")
json.dump(at, open(OUT + ".json", "w"), separators=(",", ":"))
print(out.size, len(pics))
