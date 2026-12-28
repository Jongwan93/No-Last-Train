"""새로 더한 물건 그림만 assets/art/figure.png의 맨 밑에 덧붙여요. 사람과 옷까지 다시 굽지 않아도 돼요.
  bake_items.gd -- <폴더> <이름,이름>  그다음  python tools/art/add_items.py <폴더>
벌써 있는 이름은 건드리지 않아요."""
import json, os, sys
import numpy as np
from PIL import Image

SRC = sys.argv[1]
ICON = 128
OUT = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "art", "figure")


def small(im, w, h):
    a = np.asarray(im).astype(np.float32) / 255.0
    a = a.copy()
    a[..., :3] *= a[..., 3:]
    out = np.stack([np.asarray(Image.fromarray(a[..., k]).resize((w, h), Image.BOX)) for k in range(4)], -1)
    out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))


at = json.load(open(OUT + ".json"))
big = Image.open(OUT + ".png").convert("RGBA")
d = json.load(open(SRC + "/items.json"))
sheet = Image.open(SRC + "/items.png").convert("RGBA")
new = []
for i, name in enumerate(d["ids"]):
    if name in at["icons"]:
        continue
    x, y = i % d["per"] * d["px"], i // d["per"] * d["px"]
    im = small(sheet.crop((x, y, x + d["px"], y + d["px"])), ICON, ICON)
    new.append((name, im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox())))
if new:
    x, y, tall, spots = 0, big.height, 0, []
    for name, im in new:
        w, h = [(v + 8 + 3) // 4 * 4 for v in im.size]
        if x + w > big.width:
            x, y, tall = 0, y + tall, 0
        spots.append((name, im, x + 4, y + 4))
        x += w
        tall = max(tall, h)
    out = Image.new("RGBA", (big.width, (y + tall + 3) // 4 * 4))
    out.paste(big, (0, 0))
    for name, im, x, y in spots:
        out.paste(im, (x, y))
        at["icons"][name] = [x, y, im.width, im.height]
    out.save(OUT + ".png")
    json.dump(at, open(OUT + ".json", "w"), separators=(",", ":"))
print(len(new), "added", [n[0] for n in new])
