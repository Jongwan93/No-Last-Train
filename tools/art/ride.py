"""움직이는 놀이기구의 층과 조각들(ride_parts.gd)을 한 장(assets/art/ride.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> ride
  godot --path . -s res://tools/art/bake_props.gd -- <폴더2> venue
  python tools/art/ride.py <폴더> assets/art <폴더2>      폴더2 = 경기장과 볼링장의 큰 물건들 (venue_props.gd)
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


def words():
    """경기장 간판의 글씨. 팀 이름은 venue.gd의 TEAMS에서 읽어요. 게임에서 색을 곱하니까 흰색으로 써요"""
    import re
    from PIL import ImageDraw, ImageFont
    from facades import FONT
    src = open("scripts/venue.gd", encoding="utf-8").read()
    src = src[src.index("const TEAMS"):]
    made = {}
    for i, (town, ball, hoop) in enumerate(re.findall(r'"([^"]+)": \["([^"]*)", "([^"]*)"', src[:src.index("\n}")])):
        for kind, team in (("ball", ball), ("minor", ball), ("hoop", hoop)):
            if (kind == "minor") != (hoop == "") or not team:
                continue
            if kind == "ball":
                rows, wide = [(town, 40), (team + " 야구장", 84)], 920
            else:
                rows, wide = [(f"{town} {team} " + ("농구장" if kind == "hoop" else "야구장"), 66)], 820
            im = Image.new("L", (wide, sum(round(s * 1.25) for _, s in rows)), 0)
            d, y = ImageDraw.Draw(im), 0
            for text, size in rows:
                f = ImageFont.truetype(FONT, size)
                d.text((wide / 2, y + size * 0.62), text, font=f, fill=255, anchor="mm")
                y += round(size * 1.25)
            im = im.crop(im.getbbox())
            a = np.asarray(im)
            made[f"vn_{kind}_{i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    return made


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    things = {"bulb": (soft(48, 0.16, 0.42), 24, 24, 2), "pool": (soft(128, 0.0, 0.9), 64, 64, 1)}
    with Pool(6) as pool:
        for one in pool.map(prop, sorted(glob.glob(raw + "/m_R*.png")), 1):
            things.update({k[2:].replace("_0/", "/") if k.count("/") else k: v for k, v in one.items() if not k.endswith("s")})
        for one in pool.map(prop, sorted(glob.glob(sys.argv[3] + "/m_*.png")), 1):
            things.update(one)
    things.update(words())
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
    assert sheet.shape[0] <= 16384, "움직이는 놀이기구와 경기장 그림이 너무 커요"
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/ride.png", optimize=True)
    json.dump(book, open(out + "/ride.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/ride.png") / 1e6, 1), "MB")
