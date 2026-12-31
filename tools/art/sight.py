"""역의 시계탑과 광장, 절, 학교, 공사판의 큰 물건들(sight_props.gd)을 한 장(assets/art/sight.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> sight
  python tools/art/sight.py <폴더> assets/art        있던 그림에 폴더의 것(물건 m_, 차 v_)을 새로 넣거나 바꿔요
셋째 자리에 civil을 적으면 civil.png에 (amenity_props.gd의 도시 시설), mark를 적으면 mark.png에 모아요 (mark_props.gd의 랜드마크. 밤에 켜지는 빛은 따로 …g)
sight.json: 이름 -> town.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 20을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)"""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
import shrink
import street

if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    page = sys.argv[3] if len(sys.argv) > 3 else "sight"
    things = {}
    if os.path.exists(out + "/" + page + ".json"):
        sheet = np.asarray(Image.open(out + "/" + page + ".png"))
        things = {name: (sheet[y:y + h, x:x + w], ax, ay, k) for name, (x, y, w, h, ax, ay, k) in json.load(open(out + "/" + page + ".json")).items()}
    with Pool(6) as pool:
        for one in pool.map(street.thing if page == "mark" else shrink.prop, sorted(glob.glob(raw + "/m_*.png") + glob.glob(raw + "/v_*.png") + glob.glob(raw + "/f_*.png")), 1):
            for name, (im, ax, ay, k) in one.items():
                if name.startswith(("m_", "v_hauler", "v_bigtrailer")) and name.endswith("s") and max(im.shape) > 120:      # 그림자는 흐릿하니까 4분의 1로
                    h, w = im.shape[:2]
                    im, ax, ay, k = np.asarray(Image.fromarray(im).resize((max(1, w // 4), max(1, h // 4)), Image.BOX)), ax / 4, ay / 4, k / 4
                if name.startswith("m_hwpier") and not name.endswith("s"):      # 고가의 기둥은 윗면을 비워 둬요. 상판이 늘 덮는데 줄 차례로는 기둥이 나중이에요
                    im = im.copy()
                    y, x = np.mgrid[:im.shape[0], :im.shape[1]]
                    im[np.abs(x + 0.5 - ax) / (64 * k) + np.abs(y + 0.5 - ay + 59 * k) / (32 * k) < 1.0] = 0
                things[name] = (im, ax, ay, k)
        if page == "civil":              # 세탁소와 이발소의 앞면과 간판
            import facades
            for made in pool.map(facades.one_style, facades.CIVIL_STYLES) + [facades.signs(facades.CIVIL_SIGNS)]:
                things.update({name: (im, 0, 0, 2) for name, im in made.items()})
            import sewers
            import labs
            things.update(sewers.all_of())
            things.update(labs.all_of())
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
    assert sheet.shape[0] <= 16384, "명소 그림이 너무 커요"
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/" + page + ".png", compress_level=6)
    json.dump(book, open(out + "/" + page + ".json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/" + page + ".png") / 1e6, 1), "MB")
