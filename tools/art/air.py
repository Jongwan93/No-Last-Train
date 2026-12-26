"""공항의 큰 물건들(air_props.gd)을 한 장(assets/art/air.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> air
  python tools/art/air.py <폴더> assets/art
air.json: 이름 -> town.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 12를 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)"""
import glob, json, os, re, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFont
import shrink
from facades import FONT


def words():
    """터미널 지붕의 큰 글씨. 차례는 venue.gd의 TEAMS와 같아요. 게임에서 색을 곱하니까 흰색으로 써요"""
    src = open("scripts/venue.gd", encoding="utf-8").read()
    src = src[src.index("const TEAMS"):]
    made = {}
    for i, (town, _, hoop) in enumerate(re.findall(r'"([^"]+)": \["([^"]*)", "([^"]*)"', src[:src.index("\n}")])):
        if not hoop:
            continue                  # 큰 도시에만 있어요
        im = Image.new("L", (1200, 160), 0)
        ImageDraw.Draw(im).text((600, 80), town + " 국제공항", font=ImageFont.truetype(FONT, 96), fill=255, anchor="mm")
        a = np.asarray(im.crop(im.getbbox()))
        made[f"ap_{i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 1)
    return made


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    things = {}
    with Pool(6) as pool:
        for one in pool.map(shrink.prop, sorted(glob.glob(raw + "/m_*.png")), 1):
            things.update(one)
    things.update(words())
    WIDE, GAP, UNIT = 4096, 4, 4
    top = np.zeros(WIDE // UNIT, np.int64)
    spots = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], k)):
        h, w = (-(-(n + GAP * 2) // UNIT) for n in things[name][0].shape[:2])
        high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
        x = int(high.argmin())
        spots[name] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
        top[x:x + w] = high[x] + h
    sheet = np.zeros((-(-int(top.max()) * UNIT // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 16384, "공항 그림이 너무 커요"
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/air.png", optimize=True)
    json.dump(book, open(out + "/air.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/air.png") / 1e6, 1), "MB")
