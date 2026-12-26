"""움직이는 놀이기구의 층과 조각들(ride_parts.gd)을 한 장(assets/art/ride.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> ride
  python tools/art/ride.py <폴더> assets/art
ride.json: 이름 -> town.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 10을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)"""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import prop


def soft(n, core, halo):
    """둥근 빛. core = 하얗게 타는 가운데의 크기(0~1), halo = 둘레로 번지는 세기"""
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    r = np.hypot(x - (n - 1) / 2, y - (n - 1) / 2) / (n / 2)
    a = np.clip(np.clip((core - r) / 0.12 + 1, 0, 1) + halo * np.clip(1 - r, 0, 1) ** 2, 0, 1)
    return np.dstack([np.full((n, n, 3), 255, np.uint8), np.round(a * 255).astype(np.uint8)])


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    things = {"bulb": (soft(48, 0.16, 0.42), 24, 24, 2), "pool": (soft(128, 0.0, 0.9), 64, 64, 1)}
    with Pool(6) as pool:
        for one in pool.map(prop, sorted(glob.glob(raw + "/m_R*.png")), 1):
            things.update({k[2:].replace("_0/", "/") if k.count("/") else k: v for k, v in one.items() if not k.endswith("s")})
    WIDE, GAP, UNIT = 4096, 4, 4
    top = np.zeros(WIDE // UNIT, np.int64)      # 네 점마다 지금까지 찬 높이
    spots = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], k)):
        h, w = (-(-(n + GAP * 2) // UNIT) for n in things[name][0].shape[:2])
        high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
        x = int(high.argmin())
        spots[name] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
        top[x:x + w] = high[x] + h
    sheet = np.zeros((-(-int(top.max()) * UNIT // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 8192, "움직이는 놀이기구 그림이 너무 커요"
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/ride.png", optimize=True)
    json.dump(book, open(out + "/ride.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/ride.png") / 1e6, 1), "MB")
