"""무기를 쥔 자세들을 줄여서 자세마다 한 장(assets/art/pose_<이름>.png)과 자리표 하나(poses.json)로 모아요.
  python tools/art/pose_pack.py 구운폴더 [무기폴더]      (bake_figure.gd가 자세를 저장한 폴더, bake_flat.py가 무기를 저장한 폴더)
자리표: 자세마다 layers = 옷마다 [자리 x, y, 너비, 높이, 큰 그림 안의 x, y] (_f = 무기보다 앞), r과 l = 무기를 얹는 자리와 두 축, spots = 부위의 자리와 기울기.
  held = 손에 쥔 근접 무기의 큰 그림 (pose_held.png)"""
import json, os, sys
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from PIL import Image

W, H, WIDE = 500, 960, 2048
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "art")


def small(a, w, h):
    a = a.astype(np.float32) / 255.0
    a[..., :3] *= a[..., 3:]
    out = np.stack([np.asarray(Image.fromarray(a[..., k]).resize((w, h), Image.BOX if a.shape[1] % w == 0 else Image.LANCZOS)) for k in range(4)], -1)
    out[..., :3] /= np.maximum(out[..., 3:], 1e-4)
    return Image.fromarray((np.clip(out, 0, 1) * 255 + 0.5).astype(np.uint8))


def crop(im):
    box = Image.fromarray(np.asarray(im)[..., 3] > 3).getbbox()
    return (im.crop(box), box) if box else (None, None)


def layer(path):
    return (os.path.basename(path)[:-4], *crop(small(np.asarray(Image.open(path).convert("RGBA")), W, H)))


def pack(pics, name):
    """큰 것부터 줄 맞춰. pics = {이름: 그림} → {이름: [x, y, w, h]}"""
    x = y = tall = 0; spots = {}
    for key, im in sorted(pics.items(), key=lambda e: (-e[1].height, e[0])):
        w, h = [(v + 8 + 3) // 4 * 4 for v in im.size]
        if x + w > WIDE: x, y, tall = 0, y + tall, 0
        spots[key] = [x + 4, y + 4, im.width, im.height]; x += w; tall = max(tall, h)
    out = Image.new("RGBA", (WIDE, (y + tall + 3) // 4 * 4))
    for key, s in spots.items(): out.paste(pics[key], (s[0], s[1]))
    out.save(os.path.join(OUT, name + ".png")); print(name, out.size, len(pics)); return spots


if __name__ == "__main__":
    src = sys.argv[1]; path = os.path.join(OUT, "poses.json")
    book = json.load(open(path)) if os.path.exists(path) else {}
    for id, e in json.load(open(src + "/poses.json")).items(): book[id] = {**e, "layers": book.get(id, {}).get("layers", {})}
    with ProcessPoolExecutor(8) as pool:
        for id in book:
            if not os.path.isdir(f"{src}/{id}"): continue
            pics, boxes = {}, {}
            for name, im, box in pool.map(layer, [f"{src}/{id}/{f}" for f in sorted(os.listdir(f"{src}/{id}"))]):
                if im: pics[name], boxes[name] = im, list(box[:2])
            book[id]["layers"] = {k: v + boxes[k] for k, v in pack(pics, "pose_" + id).items()}
    pics = {}
    for folder in sys.argv[2:]:
        d = json.load(open(folder + "/items.json")); sheet = Image.open(folder + "/items.png").convert("RGBA")
        for i, name in enumerate(d["ids"]):
            if not name.startswith("w:"): continue
            x, y = i % d["per"] * d["px"], i // d["per"] * d["px"]; im, _ = crop(sheet.crop((x, y, x + d["px"], y + d["px"]))); k = 400 / max(im.size)
            pics[name] = small(np.asarray(im), round(im.width * k), round(im.height * k))
            if name == "w:riotshield":       # 유리는 비쳐요
                a = np.asarray(pics[name]).astype(np.float32); c = a[..., :3]; v = np.linspace(0, 1, len(a))[:, None]; glass = np.clip((c.min(-1) - 150) / 40, 0, 1) * ((v < .455) | (v > .615))
                shine = np.clip(1 - (c[..., 2] - c[..., 0]) / 22, 0, 1); a[..., 3] *= 1 - glass * (.76 - .30 * shine); c *= 1 - .25 * (glass * (1 - shine))[..., None]; pics[name] = Image.fromarray(a.astype(np.uint8))
    if pics:
        book["held"] = {"icons": pack(pics, "pose_held")}
    json.dump(book, open(path, "w"), separators=(",", ":"))
