"""도시마다 다른 바깥벽(town_walls.py)과 구운 명물들(town_props.gd)을 한 장(assets/art/town.png)에 모아요.
  godot --path . -s res://tools/art/bake_props.gd -- <폴더> town
  python tools/art/town.py <폴더> assets/art
town.json: 이름 -> atlas.json과 같은 일곱 숫자. 게임에서는 무늬 자리의 x에 8을 더해서 구분해요 (iso_view.gd의 BOTH 셰이더).
glow.json: 벽 이름 -> 불 켜진 유리의 자리 (lit.json과 같은 모양)"""
import glob, json, os, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from shrink import prop

# 도시의 색이 드러나는 간판: 원래 간판 대신 달아요 (themes.gd의 SIGNS)
SIGNS = {
    "chinatown": [("龍鳳酒家 용봉주가", "a8140e", "ffe08a"), ("福滿樓 복만루", "1f5a48", "ffe08a"), ("同仁藥房 약재", "f0e4c8", "a8140e"), ("茶莊 차 파는 집", "3a2a1c", "f0d070"), ("金玉 금은방", "c8281c", "fff0b0"), ("點心 만두 딤섬", "ffd860", "a8140e"), ("海鮮 해물시장", "14406e", "ffe08a"), ("燒臘 오리구이", "8a1410", "ffffff")],
    "surf": [("파도타기 교실", "f4f0e4", "2f86a8"), ("부두 게살집", "c8382a", "ffffff"), ("안개 커피", "4a6a78", "f4f0e4"), ("언덕 위 빵집", "f0c8b8", "5a3a3a"), ("전차 기념품", "7a2420", "ffe08a")],
    "souvenir": [("요술 모자", "3a1a6a", "ffe060"), ("기념품 천국", "e8427a", "ffffff"), ("팬케이크 궁전", "f0c040", "8a2a3a"), ("미니 골프", "2f8a4a", "ffffff"), ("티켓 반값", "e8641c", "ffffff"), ("공룡 식당", "3a7a3a", "ffe060")],
    "casino": [("황금 돛 카지노", "3a0a14", "ffd860"), ("LUCKY 7", "14101c", "ff4a7a"), ("잭팟", "5e1420", "ffe08a"), ("로얄 다이스", "1a1430", "5ad8ff"), ("전당포 24시", "f0c040", "5e1420")],
    "jazz": [("블루문 재즈클럽", "14203a", "7ac8ff"), ("굴 요리 전문", "f0e8d8", "2f5a4a"), ("트럼펫 수리", "3a2a1c", "e8b84c"), ("검보 식당", "7a2a1c", "ffe8c0"), ("자정의 색소폰", "2a1430", "e88ad0")],
    "campus": [("헌책방 골목", "3a4a34", "f0e6cf"), ("복사 제본", "ffffff", "1b4fa0"), ("학생식당", "8a2a24", "ffffff"), ("고시원", "f0e8d8", "3a2c20"), ("밤샘 카페", "2a2420", "f0c878")],
    "hanok": [("전통 찻집", "4a3222", "f0e0c0"), ("비빔밥 명가", "6a2a1c", "ffe8b0"), ("한복 대여", "f0dce0", "8a2a4a"), ("한지 공방", "e8dcc0", "4a3222"), ("막걸리 골목", "3a4a3a", "f0e8d0")],
    "canal": [("치즈 가게", "f0c040", "4a3222"), ("꽃시장", "f4f0e8", "c83a5a"), ("운하 유람선", "1f4a6a", "ffffff"), ("자전거 대여", "e8742a", "ffffff"), ("나막신", "f4e8c8", "2f5a8a")],
    "rust": [("광부의 술집", "2a2420", "e8944a"), ("고철 삽니다", "f0c81e", "1a1c1e"), ("용접 재료", "3a4a54", "ffb04a"), ("노조 사무실", "8a1c18", "ffffff"), ("작업화 전문", "5a4632", "f0e0c0")],
    "garden": [("초록 식탁", "2f6a3a", "f0f4e0"), ("옥상 농장", "f2f4ec", "3a7a3a"), ("물빛 요가", "d8ecea", "2a6a70"), ("씨앗 도서관", "4a5a34", "f4e8b8")],
    "western": [("SALOON 술집", "4a2e1c", "f0d8a0"), ("보안관", "e8d8b8", "5a2a1c"), ("잡화점", "6a4428", "f4e4c0"), ("말굽 대장간", "2a2420", "e8944a")],
    "alpine": [("산골 빵집", "4e3324", "f0dcb0"), ("뻐꾸기 시계", "f0e6d2", "3f6a4a"), ("소시지와 맥주", "3f5a3a", "ffe8b0"), ("스키 빌림", "f4f4f0", "2a5a9a")],
    "fishing": [("어구 전문", "1f4a6a", "ffffff"), ("오늘 잡은 회", "f4f4f0", "c8382a"), ("선원 식당", "2f6a78", "f4e8c0"), ("얼음 공장", "d8ecf4", "1f4a7a")],
    "spa": [("온천 여관", "4a3222", "f0e0c0"), ("노천탕", "f0ece0", "2a6a70"), ("약수터 국밥", "7a2a1c", "ffe8c0")],
}
# 도시 어귀의 큰 간판: 이름 -> (한 줄, 바탕, 글씨). 여기 없는 마을은 평범한 말이 적혀요
WELCOME = {
    "그레이하버": ("잠들지 않는 도시", "14181c", "f4f4f0"), "애쉬포드": ("꿈나라 랜드의 고장", "e8427a", "fff4c8"), "밀브룩": ("물길을 따라 걷는 도시", "2f6a8a", "ffffff"), "아이언턴": ("쇠로 일어선 도시", "5a3a2a", "f4d8a8"),
    "파인릿지": ("하늘에 숲을 심은 도시", "2f6a3a", "f4f8e0"), "레드필드": ("행운은 당신 편!", "5e1420", "ffd860"), "노스게이트": ("오백 년 성곽 도시", "3a4046", "f0e6cf"), "스톤크릭": ("재즈가 태어난 곳", "3a1a4a", "f0c860"),
    "메이플턴": ("배움의 도시", "7a2a24", "f4ecd8"), "샌디코브": ("세상에서 제일 큰 도넛", "f0b8c8", "7a2a3a"), "웨스트엔드": ("말은 묶어 두고 들어오시오", "6a4428", "f4e4c0"), "레이크뷰": ("온 집이 알록달록", "b8d0d8", "2a4a5a"),
    "올드밀": ("산바람이 빵을 굽는 마을", "4e3324", "f4e0b8"), "브라이어": ("소가 사람보다 많습니다", "4a6a34", "f4f0d8"), "콜드워터": ("온천의 고장", "2a6a70", "f0f4ec"), "하츠빌": ("마음씨 좋은 동네", "f0e8d8", "a83a3a"),
    "던모어": ("대학 도시", "4a2a2a", "f0e0c0"), "엘름허스트": ("기와가 고운 마을", "4a4a44", "f0e6cf"), "폭스런": ("서부의 끝, 여기부터", "8a5a34", "f8ecd0"), "글렌데일": ("뻐꾸기가 시각을 알립니다", "3f5a3a", "f4ecd0"),
    "헤이즐턴": ("광부의 도시", "3a3632", "e8a04a"), "포그헤이븐": ("안개와 언덕의 도시", "f4f0e4", "b8402a"),
}


def welcome():
    from PIL import ImageDraw, ImageFont
    from facades import FONT, Face, Q
    out = {}
    import re
    src = open("scripts/region.gd", encoding="utf-8").read()
    names = re.findall(r'"([^"]+)"', src[src.index("const TOWN_NAMES"):].split("]", 2)[1])
    plain = ["어서 오세요", "천천히 달려 주세요", "살기 좋은 마을", "맑은 물, 맑은 공기", "다시 들러 주세요"]
    looks = [("2f5a3c", "f4f0e0"), ("2a4a6a", "f4f0e0"), ("6a4a30", "f4e8c8"), ("f0ece0", "2f4a3a")]
    for key, name in enumerate(names):
        line, back, ink = WELCOME.get(name, (plain[key % 5], *looks[key % 4]))
        w, h = 96, 34
        im = Image.new("RGB", (w * Q, h * Q), "#" + back)
        d = ImageDraw.Draw(im)
        d.rounded_rectangle([2 * Q, 2 * Q, (w - 2) * Q, (h - 2) * Q], 3 * Q, outline="#" + ink, width=Q // 2)
        for s, y, size in ((name, 13.5, 13), (line, 25.5, 6.6)):
            f = ImageFont.truetype(FONT, round(size * Q))
            while d.textlength(s, font=f) > (w - 10) * Q:
                size -= 0.4; f = ImageFont.truetype(FONT, round(size * Q))
            d.text((w * Q / 2, y * Q), s, font=f, fill="#" + ink, anchor="mm")
        f = Face(w, h, clear=True)
        f.a[..., :3] = np.asarray(im, np.float32); f.a[..., 3] = 255
        f.speckle(0.1, 0.7); f.speckle(0.16, 8, 3)
        f.rect(0, 0, w, 0.8, "3a3c3e"); f.rect(0, h - 0.8, w, h, "2a2c2e"); f.rect(0, 0, 0.8, h, "3a3c3e"); f.rect(w - 0.8, 0, w, h, "3a3c3e")
        out[f"welcome_{key}"] = f.out()
    return out


def tiles():
    """기와: 세로 골이 난 줄에 가로로 겹친 이음매"""
    n = 128
    y, x = np.mgrid[0:n, 0:n].astype(np.float32)
    u, v = (x % 16) / 16, (y % 32) / 32
    round_ = np.where(u < 0.5, np.sin(u * 2 * np.pi), -0.55 * np.sin((u - 0.5) * 2 * np.pi))      # 수키와와 암키와
    k = 0.62 + 0.3 * round_ - 0.16 * np.clip(u - 0.3, 0, 0.2) * 5
    k = k * (0.86 + 0.18 * v)
    k[(y % 32) < 3] *= 0.6
    k *= np.random.default_rng(7).normal(1, 0.035, (n, n)) * np.repeat(np.repeat(np.random.default_rng(9).uniform(0.9, 1.08, (4, 8)), 32, 0), 16, 1)
    a = np.clip(k * 235, 0, 255).astype(np.uint8)
    return np.dstack([a, a, a, np.full_like(a, 255)])


def glow(walls):
    """불 켜진 그림과 꺼진 그림을 견줘 유리 자리를 찾아요 (lit_windows.py와 같은 셈)"""
    def runs(line):
        got, start = [], None
        for i, on in enumerate(list(line) + [False]):
            if on and start is None: start = i
            elif not on and start is not None: got.append((start, i)); start = None
        return got
    out = {}
    for k in walls:
        if not k.endswith("_3_0"):
            continue
        a, b = walls[k][..., :3].astype(int), walls[k[:-3] + "0_0"][..., :3].astype(int)
        diff = np.abs(a - b).sum(axis=2) > 40
        h, w = diff.shape
        rects = []
        for y0, y1 in runs(diff.mean(axis=1) > 0.1):
            if y1 - y0 < 5: continue
            for x0, x1 in runs(diff[y0:y1].mean(axis=0) > 0.25):
                if x1 - x0 >= 5 and (y1 - y0) / h >= 0.09 and (x1 - x0) * (y1 - y0) >= 0.02 * w * h:
                    rects.append([round(x0 / w, 3), round(y0 / h, 3), round(x1 / w, 3), round(y1 / h, 3)])
        if rects:
            out[k[4:-4]] = rects
    return out


if __name__ == "__main__":
    raw, out = sys.argv[1:3]
    import facades, town_walls
    things, walls = {}, {}
    with Pool(6) as pool:
        for one in pool.map(prop, sorted(glob.glob(raw + "/m_*.png")), 1):
            things.update(one)
        for one in pool.map(town_walls.one_style, list(town_walls.STYLES), 1):
            walls.update(one)
    # 벽은 테두리의 점을 한 줄 더 둘러서, 줄여 그릴 때 옆 그림의 색이 안 묻어나요
    import metro
    plate = {"plate_56": metro.plate("포그헤이븐", True), "tiles": tiles()}
    for k, im in {**walls, **plate, **town_walls.crowns(), **town_walls.screens(), **facades.signs(SIGNS), **welcome()}.items():
        things[k] = (im, 0, 0, 2)
    WIDE, GAP = 4096, 4
    # 큰 것부터 가장 낮게 놓이는 자리에 채워요. top = 네 점마다 지금까지 찬 높이
    UNIT = 4
    top = np.zeros(WIDE // UNIT, np.int64)
    spots = {}
    for name in sorted(things, key=lambda k: (-things[k][0].shape[0], -things[k][0].shape[1], k)):
        h, w = (-(-(n + GAP * 2) // UNIT) for n in things[name][0].shape[:2])
        high = np.lib.stride_tricks.sliding_window_view(top, w).max(axis=1)
        x = int(high.argmin())
        spots[name] = (x * UNIT + GAP, int(high[x]) * UNIT + GAP)
        top[x:x + w] = high[x] + h
    sheet = np.zeros((-(-int(top.max()) * UNIT // 64) * 64, WIDE, 4), np.uint8)
    assert sheet.shape[0] <= 16384, "그래픽카드가 읽을 수 있는 크기를 넘었어요"
    book = {}
    for name, (px, py) in spots.items():
        im, ax, ay, k = things[name]
        h, w = im.shape[:2]
        if name.startswith("fac_"):
            sheet[py - GAP:py + h + GAP, px - GAP:px + w + GAP] = np.pad(im, ((GAP, GAP), (GAP, GAP), (0, 0)), "edge")
        sheet[py:py + h, px:px + w] = im
        book[name] = [px, py, w, h, round(float(ax), 2), round(float(ay), 2), k]
    Image.fromarray(sheet).save(out + "/town.png", optimize=True)
    json.dump(book, open(out + "/town.json", "w"), separators=(",", ":"))
    json.dump(glow(walls), open(out + "/glow.json", "w"), separators=(",", ":"))
    print(len(book), "조각", sheet.shape[1], sheet.shape[0], round(os.path.getsize(out + "/town.png") / 1e6, 1), "MB")
