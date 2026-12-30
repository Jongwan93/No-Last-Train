"""움직이는 놀이기구의 층과 조각들(ride_parts.gd)을 한 장(assets/art/ride.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> ride
  godot --path . -s res://tools/art/bake_props.gd -- <폴더2> venue
  python tools/art/ride.py <폴더> assets/art <폴더2>      폴더2 = 경기장과 볼링장의 큰 물건들 (venue_props.gd)
  python tools/art/ride.py + assets/art [<폴더3>]         있던 그림은 그대로 두고 간판 글씨와 폴더3의 것(물건 m_, 경주차 v_)만 새로 넣어요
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
    # 축구장과 하키장은 bowls.gd의 표에서
    towns = list(made and re.findall(r'"([^"]+)": \["', src[:src.index("\n}")]))
    src = open("scripts/bowls.gd", encoding="utf-8").read()
    src = src[src.index("const HOME"):]
    town = ""
    for line in src[:src.index("\n}")].split("\n"):
        if m := re.match(r'\t"([^"]+)": \{$', line):
            town = m[1]
        elif m := re.match(r'\t\t"(\w+)": \{"team": "([^"]+)"', line):
            im = Image.new("L", (1000, 90), 0)
            ImageDraw.Draw(im).text((500, 41), f"{town} {m[2]} " + ("축구장" if m[1] == "kick" else "하키장"), font=ImageFont.truetype(FONT, 66), fill=255, anchor="mm")
            a = np.asarray(im.crop(im.getbbox()))
            made[f"vn_{m[1]}_{towns.index(town)}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    # 중앙역의 이름 (stations.gd)
    src = open("scripts/stations.gd", encoding="utf-8").read()
    for i, town in enumerate(re.findall(r'"([^"]+)": \["(?:end|through)"', src)):
        im = Image.new("L", (1000, 90), 0)
        ImageDraw.Draw(im).text((500, 41), f"{town} 중앙역", font=ImageFont.truetype(FONT, 66), fill=255, anchor="mm")
        a = np.asarray(im.crop(im.getbbox()))
        made[f"rs_{i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    # 본부, 감옥, 교회와 절, 쇼핑몰의 간판: 저마다의 SIGNS에 그림 이름과 글씨가 있어요
    for file in ("civic", "bigjail", "temple", "faith", "malls", "schools", "campus", "shells", "fuel", "offices", "utility", "leisure", "commons", "roadside", "icons"):
        if not os.path.exists(f"scripts/{file}.gd"):
            continue
        src = open(f"scripts/{file}.gd", encoding="utf-8").read()
        src = src[src.index("const SIGNS"):]
        for name, text in re.findall(r'"(\w+)": "([^"]+)"', src[:src.index("}")]):
            im = Image.new("L", (1300, 90), 0)
            brush = ImageFont.truetype("C:/Windows/Fonts/batang.ttc", 66, index=2) if file == "temple" else ImageFont.truetype(FONT, 58)      # 절의 현판은 붓글씨
            ImageDraw.Draw(im).text((650, 41), text, font=brush, fill=255, anchor="mm", stroke_width=2 if file == "temple" else 0)
            a = np.asarray(im.crop(im.getbbox()))
            made[name] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    # 고속도로 표지판의 도시 이름 (highway.gd). 번호는 region.gd의 TOWN_NAMES 차례
    src = open("scripts/region.gd", encoding="utf-8").read()
    for i, town in enumerate(re.findall(r'"([^"]+)"', re.search(r"const TOWN_NAMES.*?= \[(.*?)\]", src, re.S)[1])):
        im = Image.new("L", (1000, 90), 0)
        ImageDraw.Draw(im).text((500, 41), town, font=ImageFont.truetype(FONT, 62), fill=255, anchor="mm")
        a = np.asarray(im.crop(im.getbbox()))
        made[f"hwy_{i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    # 도시마다의 초중고 이름과 대학 이름 (schools.gd, campus.gd). 도시의 차례는 civic.gd의 LOOK
    src = open("scripts/civic.gd", encoding="utf-8").read()
    towns = re.findall(r'^\t"([^"]+)": \["', src[src.index("const LOOK"):src.index("const SIGNS")], re.M)
    for i, town in enumerate(towns):
        for kind, word in (("elem", "초등학교"), ("mid", "중학교"), ("high", "고등학교")):
            im = Image.new("L", (1000, 90), 0)
            ImageDraw.Draw(im).text((500, 41), f"{town} {word}", font=ImageFont.truetype(FONT, 58), fill=255, anchor="mm")
            a = np.asarray(im.crop(im.getbbox()))
            made[f"sc_{kind}_{i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    # 작은 마을의 초등학교: 도시들 다음 번호부터 (villages.gd의 LIST 차례)
    src = open("scripts/villages.gd", encoding="utf-8").read()
    for i, town in enumerate(re.findall(r'^\t"([^"]+)": \{"how"', src, re.M)):
        im = Image.new("L", (1000, 90), 0)
        ImageDraw.Draw(im).text((500, 41), f"{town} 초등학교", font=ImageFont.truetype(FONT, 58), fill=255, anchor="mm")
        a = np.asarray(im.crop(im.getbbox()))
        made[f"sc_elem_{len(towns) + i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    # 경주장은 speedway.gd에서
    src = open("scripts/speedway.gd", encoding="utf-8").read()
    names = re.findall(r'"([^"]+)"', re.search(r"const TEAMS: Array\[String\] = \[(.*?)\]", src)[1])
    for i, (town, name) in enumerate(zip(re.findall(r'\{"town": "([^"]+)"', src), names)):
        im = Image.new("L", (1000, 90), 0)
        ImageDraw.Draw(im).text((500, 41), f"{town} {name}", font=ImageFont.truetype(FONT, 66), fill=255, anchor="mm")
        a = np.asarray(im.crop(im.getbbox()))
        made[f"vn_race_{i}"] = (np.dstack([np.full((*a.shape, 3), 255, np.uint8), a]), 0, 0, 2)
    return made


def kept(out):
    """이미 모아 둔 그림들"""
    sheet = np.asarray(Image.open(out + "/ride.png"))
    return {name: (sheet[y:y + h, x:x + w], ax, ay, k) for name, (x, y, w, h, ax, ay, k) in json.load(open(out + "/ride.json")).items()}


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    things = kept(out) if raw == "+" else {"bulb": (soft(48, 0.16, 0.42), 24, 24, 2), "pool": (soft(128, 0.0, 0.9), 64, 64, 1)}
    with Pool(6) as pool:
        for one in pool.map(prop, sorted(glob.glob(raw + "/m_R*.png")), 1):
            things.update({k[2:].replace("_0/", "/") if k.count("/") else k: v for k, v in one.items() if not k.endswith("s")})
        for one in pool.map(prop, sorted(glob.glob(sys.argv[3] + "/m_*.png") + glob.glob(sys.argv[3] + "/v_*.png")) if len(sys.argv) > 3 else [], 1):
            things.update({k: v for k, v in one.items() if not (k.startswith("v_railbus/") and int(k[10:].rstrip("ps")) > 15)})      # 기동차는 앞뒤가 같아서 절반만
    things.update(words())
    WIDE, GAP, UNIT = 8192, 4, 4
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
