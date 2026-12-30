"""새로 더한 옷 그림만 assets/art/figure.png의 맨 밑에 덧붙여요.
  bake_figure.gd -- <폴더> <이름,i_이름>  그다음  python tools/art/add_layers.py <폴더> [이름,이름]
벌써 있는 이름은 건드리지 않아요."""
import glob, json, os, sys
import numpy as np
from PIL import Image

SRC = sys.argv[1]
W, H, ICON = 500, 960, 128
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "art", "figure")


def small(im, w, h):
    a = np.asarray(im).astype(np.float32) / 255.0
    a = a.copy()
    a[..., :3] *= a[..., 3:]
    out = np.stack([np.asarray(Image.fromarray(a[..., k]).resize((w, h), Image.BOX if im.width % w == 0 else Image.LANCZOS)) for k in range(4)], -1)
    out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))


def box(im):
    return im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()


at = json.load(open(OUT + ".json"))
big = Image.open(OUT + ".png").convert("RGBA")
new = []
for path in sorted(glob.glob(SRC + "/*.png")):
    name = os.path.basename(path)[:-4]
    kind, key = ("icons", "a:" + name[2:]) if name.startswith("i_") else ("layers", name)
    if key in at[kind]:
        continue
    im = Image.open(path).convert("RGBA")
    if kind == "icons":
        im = im.crop(box(im))
        k = (ICON - 4) / max(im.size)
        new.append((kind, key, small(im, max(1, round(im.width * k)), max(1, round(im.height * k))), []))
    else:
        im = small(im, W, H)
        b = box(im)
        new.append((kind, key, im.crop(b), list(b[:2])))
x, y, tall, spots = 0, big.height, 0, []
for kind, key, im, off in sorted(new, key=lambda e: -e[2].height):
    w, h = [(v + 8 + 3) // 4 * 4 for v in im.size]
    if x + w > big.width:
        x, y, tall = 0, y + tall, 0
    spots.append((im, x + 4, y + 4))
    at[kind][key] = [x + 4, y + 4, im.width, im.height, *off]
    x += w
    tall = max(tall, h)
if new:
    out = Image.new("RGBA", (big.width, (y + tall + 3) // 4 * 4))
    out.paste(big, (0, 0))
    for im, x, y in spots:
        out.paste(im, (x, y))
    out.save(OUT + ".png")
    json.dump(at, open(OUT + ".json", "w"), separators=(",", ":"))
print(len(new), "added", [n[1] for n in new], Image.open(OUT + ".png").size)
