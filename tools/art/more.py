"""구운 조각을 있던 그림의 맨 아래에 덧붙여요. 전체를 다시 굽지 않고 무기나 아이콘 몇 가지만 더할 때 써요.
  python tools/art/more.py hand <폴더> assets/art          (bake_people.gd로 구운 <폴더>/whole과 <폴더>/half → armed.png)
  python tools/art/more.py items <폴더> assets/art         (bake_items.gd로 구운 폴더 → figure.png의 아이콘)
같은 이름이 이미 있으면 새것으로 바꿔 가리켜요. 전체를 다시 구우면(armed.py, figure.py) 여기서 더한 것도 함께 구워져요."""
import glob, json, os, sys
import numpy as np
from PIL import Image

Image.MAX_IMAGE_PIXELS = None


def below(sheet, pics, gap):
    """pics = [그림들]을 줄 맞춰 담아 sheet 아래에 붙이고, 자리들을 돌려줘요"""
    wide, x, y, tall, spots = sheet.shape[1], 0, 0, 0, {}
    for i in sorted(range(len(pics)), key=lambda i: -pics[i].shape[0]):
        h, w = pics[i].shape[:2]
        if x + w + gap * 2 > wide:
            x, y, tall = 0, y + tall, 0
        spots[i] = (x + gap, y + gap)
        x += (w + gap * 2 + 3) // 4 * 4
        tall = max(tall, (h + gap * 2 + 3) // 4 * 4)
    extra = np.zeros((-(-(y + tall) // 64) * 64, wide, 4), np.uint8)
    for i, (px, py) in spots.items():
        extra[py:py + pics[i].shape[0], px:px + pics[i].shape[1]] = pics[i]
    base = sheet.shape[0]
    assert base + extra.shape[0] <= 16384, "그림이 너무 커요: %d" % (base + extra.shape[0])
    return np.vstack([sheet, extra]), [(spots[i][0], spots[i][1] + base) for i in range(len(pics))]


def hand(src, out):
    from shrink import person
    things = {}
    for k in ("whole", "half"):
        for who in sorted({os.path.basename(p).split("-")[0] for p in glob.glob(f"{src}/{k}/*.png")}):
            for key, one in person(f"{src}/{k}", who).items():
                name, anim, d, i, m = key[1:].split("/")
                things[k, name, anim, int(d), int(i), int(m)] = one
    names = list(things)
    sheet, at = below(np.asarray(Image.open(out + "/armed.png").convert("RGBA")), [things[n][0] for n in names], 3)
    book = json.load(open(out + "/armed.json"))
    count = {}
    for k, who, anim, d, i, m in names:
        count[k, who, anim] = max(count.get((k, who, anim), 0), i + 1)
    for (k, who, anim), n in count.items():
        book["@" + k].setdefault(who, {})[anim] = [[] for _ in range(8 * n)]
    for (k, who, anim, d, i, m), (x, y) in zip(names, at):
        im, ax, ay, r = things[k, who, anim, d, i, m]
        book["@" + k][who][anim][d * count[k, who, anim] + i].append([m, x, y, im.shape[1], im.shape[0], round(float(ax), 2), round(float(ay), 2), r])
    Image.fromarray(sheet).save(out + "/armed.png", compress_level=6)
    json.dump(book, open(out + "/armed.json", "w"), separators=(",", ":"))
    print(len(names), "조각", sheet.shape)


def items(src, out):
    d = json.load(open(src + "/items.json"))
    raw = Image.open(src + "/items.png").convert("RGBA")
    pics = []
    for i in range(len(d["ids"])):
        x, y, px = i % d["per"] * d["px"], i // d["per"] * d["px"], d["px"]
        a = np.asarray(raw.crop((x, y, x + px, y + px))).astype(np.float32) / 255.0
        a[..., :3] *= a[..., 3:]
        a = np.stack([np.asarray(Image.fromarray(a[..., k]).resize((128, 128), Image.BOX)) for k in range(4)], -1)
        a[..., :3] /= np.maximum(a[..., 3:], 1e-4)
        im = Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8))
        pics.append(np.asarray(im.crop(im.getchannel("A").point(lambda v: 255 if v > 3 else 0).getbbox())))
    sheet, at = below(np.asarray(Image.open(out + "/figure.png").convert("RGBA")), pics, 4)
    book = json.load(open(out + "/figure.json"))
    for name, im, (x, y) in zip(d["ids"], pics, at):
        book["icons"][name] = [x, y, im.shape[1], im.shape[0]]
    Image.fromarray(sheet).save(out + "/figure.png")
    json.dump(book, open(out + "/figure.json", "w"), separators=(",", ":"))
    print(len(pics), "아이콘", sheet.shape)


if __name__ == "__main__":
    {"hand": hand, "items": items}[sys.argv[1]](sys.argv[2], sys.argv[3])
