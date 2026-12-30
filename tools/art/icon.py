"""게임 아이콘: 불 꺼진 터널에 멈춰 선 막차의 앞모습. 한쪽 전조등만 살아 있어요.
쓰는 법: python tools/art/icon.py  →  assets/icon.png (256), assets/icon.ico"""
import os
from PIL import Image, ImageDraw, ImageFilter

N = 1024
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "..", "assets")


def layer():
    im = Image.new("RGBA", (N, N), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def main():
    back = Image.new("RGBA", (N, N))
    d = ImageDraw.Draw(back)
    for y in range(N):                                   # 터널 벽
        t = y / N
        d.line([(0, y), (N, y)], fill=(int(26 - 12 * t), int(33 - 15 * t), int(44 - 20 * t), 255))
    d.ellipse([70, 40, 954, 1100], fill=(7, 9, 13, 255))
    for x0, x1 in ((330, 180), (694, 844)):              # 선로
        d.line([(x0, 820), (x1, N)], fill=(92, 98, 108, 255), width=26)

    im, d = layer()                                      # 차체
    d.rounded_rectangle([222, 170, 802, 880], 120, fill=(176, 184, 190, 255))
    d.rounded_rectangle([222, 560, 802, 880], 70, fill=(150, 158, 165, 255))
    d.rectangle([222, 600, 802, 668], fill=(186, 52, 44, 255))
    d.rounded_rectangle([272, 300, 752, 556], 46, fill=(17, 22, 30, 255))
    d.rectangle([500, 300, 524, 556], fill=(150, 158, 165, 255))
    d.rounded_rectangle([352, 208, 672, 272], 18, fill=(12, 14, 18, 255))
    for i in range(6):                                   # 꺼져 가는 행선판
        if i != 3:
            d.rounded_rectangle([376 + i * 46, 226, 406 + i * 46, 254], 6, fill=(240, 150, 50, 255))
    d.line([(560, 330), (610, 410), (590, 450), (650, 530)], fill=(120, 134, 148, 255), width=7)   # 금 간 유리
    d.line([(610, 410), (700, 380)], fill=(120, 134, 148, 255), width=6)
    for x in (314, 330, 352):                            # 안쪽에서 짚은 손자국
        d.line([(x, 505), (x - 6, 420)], fill=(120, 30, 28, 255), width=13)
    d.ellipse([302, 470, 368, 540], fill=(120, 30, 28, 255))
    d.ellipse([276, 706, 396, 826], fill=(255, 238, 190, 255))
    d.ellipse([628, 706, 748, 826], fill=(46, 50, 56, 255))
    d.rounded_rectangle([262, 866, 762, 916], 20, fill=(40, 44, 50, 255))
    shade = Image.new("RGBA", (N, N))                    # 오른쪽은 어둠에 잠겨요
    sd = ImageDraw.Draw(shade)
    for x in range(N):
        sd.line([(x, 0), (x, N)], fill=(4, 6, 10, int(max(0.0, (x - 330) / 694) * 205)))
    back = Image.alpha_composite(back, im)
    dark = back.copy()
    dark.alpha_composite(shade)
    back = Image.composite(dark, back, im.getchannel("A"))

    glow, d = layer()                                    # 살아 있는 전조등
    d.ellipse([146, 576, 526, 956], fill=(255, 214, 130, 150))
    back = Image.alpha_composite(back, glow.filter(ImageFilter.GaussianBlur(70)))
    d = ImageDraw.Draw(back)
    d.ellipse([288, 718, 384, 814], fill=(255, 248, 224, 255))

    mask = Image.new("L", (N, N), 0)
    ImageDraw.Draw(mask).rounded_rectangle([8, 8, N - 8, N - 8], 190, fill=255)
    back.putalpha(mask)
    small = back.resize((256, 256), Image.LANCZOS)
    small.save(os.path.join(OUT, "icon.png"))
    small.save(os.path.join(OUT, "icon.ico"), sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])


main()
