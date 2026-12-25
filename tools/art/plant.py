"""bake_props.gd가 구운 공장 기계(plant)를 줄여서 한 장(assets/art/plant.png)에 모아요. 공장 간판도 여기에 넣어요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> plant
  python tools/art/plant.py <폴더> assets/art
plant.json: 이름 -> atlas.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 6을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더)."""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import prop

SIGNS = {
    "ramenworks": [("별빛라면", "c4161c", "ffe14d")], "drinkworks": [("푸른샘 음료", "1f7fc0", "ffffff")], "canworks": [("바다참치 통조림", "14406e", "ffd84d")],
    "carworks": [("새벽자동차", "16181c", "e8ecef")], "clothworks": [("고운어패럴", "f3ece2", "8a2f4a")], "woodworks": [("나무결 가구", "4a3322", "f0dcb0")],
    "tvworks": [("한빛전자", "ffffff", "1b4fa0")], "steelworks": [("동해제철", "2a3038", "ff9a3c")], "pillworks": [("새봄제약", "ffffff", "1f8f6a")], "partworks": [("한성정밀", "2f5a7a", "ffffff")],
    "chipworks": [("누리반도체", "ffffff", "2a4ab8")], "chipoffice": [("누리반도체 연구동", "ffffff", "2a4ab8")],
    "refinery": [("서해정유 관리동", "f2f2ec", "b8382c")], "powerhall": [("새벽화력발전소", "e9ecec", "2a3a4a")],
}

if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    things = {}
    with Pool(6) as pool:
        for one in pool.map(prop, sorted(p for p in glob.glob(raw + "/*.png") if os.path.basename(p)[:2] in ("m_", "f_")), 1):
            things.update(one)
    import facades
    things.update({k: (im, 0, 0, 2) for k, im in facades.signs(SIGNS).items()})
    WIDE, GAP = 4096, 3
    x = y = tall = 0
    spots = {}
    for name in sorted(things, key=lambda k: -things[k][0].shape[0]):
        h, w = things[name][0].shape[:2]
        if x + w + GAP * 2 > WIDE:
            x, y, tall = 0, y + tall, 0
        spots[name] = (x + GAP, y + GAP)
        x, tall = x + w + GAP * 2, max(tall, h + GAP * 2)
    sheet = np.zeros((-(-(y + tall) // 64) * 64, WIDE, 4), np.uint8)
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/plant.png", optimize=True)
    json.dump(book, open(out + "/plant.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/plant.png") / 1e6, 1), "MB")
