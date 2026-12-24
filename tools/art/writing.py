"""벽에 스프레이로 쓴 글씨, 화살표, 벽보, 창문을 막은 널빤지를 만들어요. animals.py가 부릅니다.
글씨는 흰색으로 만들고 색은 게임에서 곱해요. 게임의 1픽셀 = 그림의 2픽셀"""
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
from scipy import ndimage as nd

FONT = "C:/Windows/Fonts/malgunbd.ttf"
R = 2
# scripts/traces.gd의 WORDS와 이름이 같아야 해요
WORDS = {"alive": "살아 있음", "inside": "안에 사람 있음", "nowater": "물 없음", "nofood": "먹을 것 없음", "dead": "안에 죽은 자들", "keepout": "들어오지 마",
         "sorry": "엄마 미안해", "gone": "우리는 떠난다", "dontopen": "열지 마", "sick": "감염자 있음", "over": "여긴 끝났다", "wait": "기다릴게", "look": "뒤를 봐",
         "help": "살려주세요", "sos": "SOS", "safe": "여기는 안전", "liars": "거짓말쟁이들", "count": "남은 사람 3", "home": "집에 가자", "check": "검문소", "shelter": "대피소", "shoot": "넘어오면 쏜다"}


def spray(mask, rng, size):
    """글자 모양을 스프레이로 뿌린 것처럼: 가장자리가 번지고, 군데군데 옅고, 흘러내려요"""
    h, w = mask.shape
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    soft = lambda s, k: nd.zoom(rng.random((h // s + 3, w // s + 3)), s, order=1)[:h, :w] * k - k / 2
    m = nd.map_coordinates(mask, [y + soft(24, 7) + 2.2 * np.sin(x / 37.0 + rng.random() * 6), x + soft(20, 6)], order=1)
    thick = nd.gaussian_filter(m, size * 0.028)
    body = np.clip((thick - 0.3) * 3.4, 0, 1) * np.clip(0.72 + soft(14, 0.7), 0.3, 1)
    haze = nd.gaussian_filter(m, size * 0.11) * 0.55
    dots = (rng.random((h, w)) < haze * 0.32) * 0.75
    out = np.maximum(body, np.maximum(haze * 0.3, nd.gaussian_filter(dots, 0.5) * 1.3))
    for _ in range(max(2, w // 60)):      # 흘러내린 줄
        ys, xs = np.nonzero(body > 0.8)
        i = rng.integers(len(ys))
        long = int(rng.integers(size // 5, size))
        for k in range(long):
            yy = ys[i] + k
            if yy < h:
                out[yy, xs[i]:xs[i] + 2] = np.maximum(out[yy, xs[i]:xs[i] + 2], 0.8 * (1 - k / long))
    return np.clip(out, 0, 1)


def white(a):
    im = np.full((*a.shape, 4), 255, np.uint8)
    im[..., 3] = np.clip(a * 255, 0, 255)
    ys, xs = np.nonzero(im[..., 3] > 6)
    return im[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def word(text, size, rng):
    font = ImageFont.truetype(FONT, size)
    w = int(font.getlength(text)) + size
    im = Image.new("L", (w + size, size * 3))
    x = size // 2
    for ch in text:         # 한 글자씩 조금씩 삐뚤게
        one = Image.new("L", (size * 2, size * 2))
        ImageDraw.Draw(one).text((size // 3, size // 4), ch, font=font, fill=255)
        one = one.rotate(rng.normal(0, 4.5), Image.BICUBIC)
        im.paste(255, (x - size // 3, int(rng.normal(size * 0.5, size * 0.05))), one)
        x += int(font.getlength(ch) * rng.uniform(0.9, 1.0))
    return white(spray(np.asarray(im, np.float32) / 255, rng, size))


def shapes(rng):
    out = {}
    for name, lines in {"arrow": [((20, 70), (190, 64)), ((190, 64), (146, 28)), ((190, 64), (150, 106))], "cross": [((24, 22), (118, 116)), ((116, 20), (26, 118))],
                        "tally": [((20 + i * 15 + (i // 5) * 16, 24), (17 + i * 15 + (i // 5) * 16, 92)) for i in range(11) if i % 5 != 4] + [((12, 84), (80, 34)), ((100, 84), (168, 32))]}.items():
        im = Image.new("L", (230, 170))
        for a, b in lines:
            ImageDraw.Draw(im).line([a, b], fill=255, width=6 if name == "tally" else 13)
        out["t_" + name] = white(spray(np.asarray(im, np.float32) / 255, rng, 46))
    out["t_arrowback"] = out["t_arrow"][:, ::-1]
    return out


def paper(rng, kind):
    """벽보 한 장: 0~2 사람을 찾는 벽보, 3 손으로 쓴 종이, 4 대피 안내"""
    w, h = 44, 58
    tone = np.array([(236, 230, 214), (226, 222, 210), (240, 236, 222), (232, 224, 200), (222, 226, 226)][kind], np.float32)
    a = np.ones((h, w, 1), np.float32) * tone + rng.normal(0, 3, (h, w, 1))
    im = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(im)
    small = ImageFont.truetype(FONT, 8)
    if kind < 3:
        d.text((3, 1), "찾습니다", font=small, fill=(170, 30, 26))
        d.rectangle((9, 13, 34, 38), fill=[(120, 130, 142), (150, 138, 122), (112, 126, 110)][kind])
        d.ellipse((16, 16, 27, 28), fill=(214, 174, 148))
        d.pieslice((15, 14, 28, 27), 180, 360, fill=[(38, 30, 26), (74, 52, 36), (24, 24, 26)][kind])
        d.pieslice((11, 27, 32, 48), 180, 360, fill=[(84, 98, 130), (150, 70, 66), (210, 204, 190)][kind])
        d.rectangle((9, 38, 34, 50), fill=tuple(int(v) for v in tone))
        rows = range(42, 55, 4)
    elif kind == 3:
        rows = range(8, 52, 5)
    else:
        d.rectangle((0, 0, w, 12), fill=(38, 74, 120))
        d.text((6, 1), "대피 안내", font=small, fill=(240, 240, 240))
        rows = range(18, 52, 5)
    for y in rows:
        d.line([(6, y), (int(rng.integers(26, 40)), y)], fill=(86, 82, 80), width=1)
    im = im.convert("RGBA").rotate(rng.normal(0, 2.5), Image.BICUBIC, expand=True)
    a = np.asarray(im).copy()
    a[-9:, -9:, 3] = np.where(np.add.outer(np.arange(9), np.arange(9)) > 9, 0, a[-9:, -9:, 3])      # 접힌 모서리
    return a


def boards(rng, n):
    """창문이나 문에 엇갈려 박은 널빤지"""
    w, h = 64, 76
    im = Image.new("RGBA", (w, h))
    for i in range(n):
        y = 6 + i * (h - 20) / max(1, n - 1)
        col = np.array((148, 112, 72)) * rng.uniform(0.72, 1.05)
        one = np.zeros((14, w - 2, 4), np.uint8)
        grain = nd.gaussian_filter(rng.random((14, w - 2)), (0.6, 7)) - 0.5
        one[..., :3] = np.clip(col * (1 + grain[..., None] * 1.6), 0, 255)
        one[..., 3] = 255
        one[-2:, :, :3] = one[-2:, :, :3] * 0.6
        one[0, :, :3] = np.clip(one[0, :, :3] * 1.25, 0, 255)
        for x in (4, w - 8):
            one[5:8, x:x + 2, :3] = 40
        p = Image.fromarray(one).rotate(rng.normal(0, 5), Image.BICUBIC, expand=True)
        im.alpha_composite(p, (max(0, (w - p.width) // 2), int(max(0, min(h - p.height, y - 3)))))
    return np.asarray(im)


def shells(rng):
    """땅에 흩어진 탄피"""
    im = np.zeros((44, 84, 4), np.uint8)
    d = Image.fromarray(im)
    g = ImageDraw.Draw(d)
    for _ in range(15):
        x, y, a = rng.normal(42, 16), rng.normal(22, 8), rng.random() * 6.28
        e = (x + np.cos(a) * 4.4, y + np.sin(a) * 2.4)
        g.line([(x, y + 1), (e[0], e[1] + 1)], fill=(20, 18, 14, 130), width=3)
        g.line([(x, y), e], fill=(206, 164, 74, 255), width=2)
    return np.asarray(d)


def drag(rng):
    """피 묻은 채 끌려간 자국 (오른쪽 아래로)"""
    h, w = 110, 220
    y, x = np.mgrid[0:h, 0:w].astype(np.float32)
    t = x / w
    mid = 8 + t * (h - 24) + 5 * np.sin(t * 7)
    streak = nd.gaussian_filter(rng.random((h, w)), (0.8, 9)) * 9 - 4.0
    a = np.clip(1 - np.abs(y - mid) / (7 + 4 * np.sin(t * 5 + 1)), 0, 1) * np.clip(streak, 0, 1) * np.clip(t * 6, 0, 1) * (1 - t) ** 0.6
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = (74, 14, 12)
    im[..., 3] = np.clip(nd.gaussian_filter(a, 0.8) * 230, 0, 255)
    return im


def all_of():
    rng = np.random.default_rng(54)
    out = {"t_" + k: word(v, 44 if k not in ("help", "sos") else 60, rng) for k, v in WORDS.items()}
    out.update(shapes(rng))
    for i in range(5):
        out[f"paper{i}"] = paper(rng, i)
    for i in range(3):
        out[f"nailed{i}"] = boards(rng, 3 + i % 2)
    out["shells"] = shells(rng)
    out["drag"] = drag(rng)
    return {k: (v, v.shape[1] / 2, v.shape[0] / 2, R) for k, v in out.items()}


if __name__ == "__main__":
    import sys
    got = all_of()
    sheet, x, y, tall = Image.new("RGB", (1300, 900), (142, 132, 120)), 6, 6, 0
    for k, (im, _, _, _) in got.items():
        if x + im.shape[1] > 1290:
            x, y, tall = 6, y + tall + 8, 0
        p = Image.fromarray(im)
        if k[:2] == "t_":
            p = Image.merge("RGBA", (*Image.new("RGB", p.size, (150, 30, 24)).split(), p.getchannel("A")))
        sheet.paste(p, (x, y), p)
        x, tall = x + im.shape[1] + 8, max(tall, im.shape[0])
    sheet.save(sys.argv[1])
