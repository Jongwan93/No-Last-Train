"""나중에 더한 옷만 구워서 assets/art/figure.png의 밑에 덧붙여요 (figure.py처럼 처음부터 다 굽지 않아도 돼요).
  godot --path . -s res://tools/art/bake_figure.gd -- 구운폴더 hoodie,i_hoodie,...
  python tools/art/figure_add.py 구운폴더
"@foot" = 덧붙이기 전의 높이. 다시 돌리면 지난번에 덧붙인 것도 함께 새로 담아요."""
import json, os, sys
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "art", "figure")
WIDE, W, H, ICON = 2048, 500, 960, 128


def small(a, w, h):
    a = a.astype(np.float32) / 255.0
    a[..., :3] *= a[..., 3:]
    out = np.stack([np.asarray(Image.fromarray(a[..., k]).resize((w, h), Image.LANCZOS)) for k in range(4)], -1)
    out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))


def crop(im):
    box = im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox()
    return im.crop(box), box


src = sys.argv[1]
at = json.load(open(OUT + ".json")); old = Image.open(OUT + ".png").convert("RGBA")
foot = at.setdefault("@foot", old.height)
pics, boxes = {}, {}
for kind in ("layers", "icons"):                       # 지난번에 덧붙인 것들
    for k, e in at[kind].items():
        if e[1] >= foot:
            pics[kind, k] = old.crop((e[0], e[1], e[0] + e[2], e[1] + e[3])); boxes[kind, k] = e[4:]
for f in sorted(os.listdir(src)):
    if not f.endswith(".png"): continue
    name = f[:-4]; im = Image.open(os.path.join(src, f)).convert("RGBA")
    if name.startswith("i_"):
        raw, _ = crop(im); k = (ICON - 4) / max(raw.size)
        pics["icons", "a:" + name[2:]] = small(np.asarray(raw), max(1, round(raw.width * k)), max(1, round(raw.height * k))); boxes["icons", "a:" + name[2:]] = []
    else:
        one, box = crop(small(np.asarray(im), W, H)); pics["layers", name] = one; boxes["layers", name] = list(box[:2])
x, y, tall, spots = 0, foot, 0, []
for key, im in sorted(pics.items(), key=lambda e: (-e[1].height, e[0])):
    w, h = [(v + 8 + 3) // 4 * 4 for v in im.size]
    if x + w > WIDE: x, y, tall = 0, y + tall, 0
    spots.append((im, x + 4, y + 4)); at[key[0]][key[1]] = [x + 4, y + 4, im.width, im.height, *boxes[key]]
    x += w; tall = max(tall, h)
out = Image.new("RGBA", (WIDE, (y + tall + 3) // 4 * 4)); out.paste(old.crop((0, 0, WIDE, foot)), (0, 0))
for im, x, y in spots: out.paste(im, (x, y))
out.save(OUT + ".png"); json.dump(at, open(OUT + ".json", "w"), separators=(",", ":")); print(out.size, len(pics))
