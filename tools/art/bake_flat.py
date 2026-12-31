"""근접 무기, 병, 화살, 부착물처럼 옆모습으로 알아보는 물건의 아이콘을 구워요 (tools/art/side의 melee.py와 things.py).
  python tools/art/bake_flat.py <폴더> [이름,이름]     그다음  python tools/art/more.py items <폴더> assets/art
bake_items.gd가 굽는 것과 같은 모양(items.png, items.json)으로 내놓아요. 이름은 게임의 것 그대로예요 (w:axe+wire, soju)."""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "side"))
PX = 512                      # more.py가 128로 줄여요


def names():
    import melee, things
    return ["w:" + k for k in melee.ALL] + ["w:%s+%s" % (k, m) for k in melee.MODS for m in melee.MODS[k].split()] + list(things.ALL)


def one(name):
    import melee, things
    if name in things.ALL: g, turn, fill = things.ALL[name]()
    else: g, turn, fill = melee.make(name[2:]), 45, .97
    im = g.bake(turn=turn)[0]; a = np.asarray(im).astype(np.float32); a[..., :3] *= a[..., 3:] / 255; im = [Image.fromarray(a[..., k]) for k in range(4)]
    if turn: im = [q.rotate(turn, Image.BICUBIC, expand=True) for q in im]
    box = Image.fromarray(np.asarray(im[3]) > 8).getbbox(); im = [q.crop(box) for q in im]; k = PX * fill / max(im[0].size); size = [max(1, round(v * k)) for v in im[0].size]
    a = np.stack([np.asarray(q.resize(size, Image.LANCZOS)) for q in im], -1).clip(0, 255); a[..., :3] = (a[..., :3] / np.maximum(a[..., 3:], 1) * 255 * (1.35 if name.startswith("mod:") else 1)).clip(0, 255)
    out = Image.new("RGBA", (PX, PX)); out.paste(Image.fromarray(a.astype(np.uint8)), ((PX - size[0]) // 2, (PX - size[1]) // 2)); return out


if __name__ == "__main__":
    out = sys.argv[1]; ids = sys.argv[2].split(",") if len(sys.argv) > 2 else names(); per = 8; os.makedirs(out, exist_ok=True)
    with ProcessPoolExecutor(6) as ex: pics = list(ex.map(one, ids))
    sheet = Image.new("RGBA", (per * PX, -(-len(ids) // per) * PX))
    for i, p in enumerate(pics): sheet.paste(p, (i % per * PX, i // per * PX))
    sheet.save(out + "/items.png", compress_level=1); json.dump({"ids": ids, "per": per, "px": PX}, open(out + "/items.json", "w")); print(len(ids))
