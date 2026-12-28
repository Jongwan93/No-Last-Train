"""항구와 해군기지의 큰 물건들(harbor_props.gd)과 작은 마을의 상징물(village_props.gd)을 한 장(assets/art/harbor.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> harbor
  godot --path . -s res://tools/art/bake_props.gd -- <폴더2> village
  python tools/art/harbor.py <폴더>,<폴더2> assets/art
harbor.json: 이름 -> town.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 18을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)"""
import glob, json, os, re, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import shrink
from facades import FONT


def words():
    """지붕의 이름들. 차례는 harbor.gd의 NAMES와 같아요. 게임에서 색을 곱하니까 흰색으로 써요"""
    src = open("scripts/harbor.gd", encoding="utf-8").read()
    src = src[src.index("const NAMES"):]
    made = {}
    for i, name in enumerate(re.findall(r'"([^"]+)"', src[src.index("= [") : src.index("]\n")])):
        im = Image.new("L", (1400, 160), 0)
        ImageDraw.Draw(im).text((700, 80), name, font=ImageFont.truetype(FONT, 80), fill=255, anchor="mm")
        a = np.asarray(im.crop(im.getbbox()))
        made[f"hb_{i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 1)
    return made


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    things = {}
    with Pool(6) as pool:
        for one in pool.map(shrink.prop, sorted(f for r in raw.split(",") for f in glob.glob(r + "/m_*.png")), 1):
            things.update(one)
    for name in [k for k in things if k.endswith("s") and max(things[k][0].shape) > 120]:
        # 그림자는 흐릿하니까 4분의 1로 줄여 담아요
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        small = Image.fromarray(im).resize((max(1, w // 4), max(1, h // 4)), Image.BOX)
        things[name] = (np.asarray(small), ax / 4, ay / 4, k / 4)
    things.update(words())
    WIDE, GAP, UNIT = 8192, 4, 4
    top = np.zeros(WIDE // UNIT, np.int64)
    spots = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], k)):
        h, w = (-(-(n + GAP * 2) // UNIT) for n in things[name][0].shape[:2])
        high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
        x = int(high.argmin())
        spots[name] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
        top[x:x + w] = high[x] + h
    sheet = np.zeros((-(-int(top.max()) * UNIT // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 16384, "항구 그림이 너무 커요"
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/harbor.png", compress_level=6)
    json.dump(book, open(out + "/harbor.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/harbor.png") / 1e6, 1), "MB")
