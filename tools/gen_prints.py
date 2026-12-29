"""Posters, notes, calendar, rug and other printed / hand-written props."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from tex_common import (
    FONT_CAVEAT, FONT_OSWALD, FONT_PIXEL, OUT, add_grain, draw_spaced, fbm, film_photo,
    font, grime, paper_base, periodic_noise, save_rgb, text_center, text_width, to_img, wrap_text,
)

INK = (28, 27, 34)
RED_MARK = (150, 34, 28)
BLUE_INK = (32, 40, 82)


def tape(dr: ImageDraw.ImageDraw, xy, angle=0, w=90, h=28, col=(226, 207, 148, 150)):
    tile = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    td = ImageDraw.Draw(tile)
    td.rectangle([0, 0, w - 1, h - 1], fill=col)
    td.line([2, 2, w - 3, 2], fill=(255, 250, 220, 90), width=1)
    tile = tile.rotate(angle, expand=True, resample=Image.BICUBIC)
    cx, cy = xy
    return tile, (cx - tile.width // 2, cy - tile.height // 2)


def make_rug():
    w, h = 1024, 640
    img = Image.new("RGB", (w, h), (116, 40, 34))
    dr = ImageDraw.Draw(img)
    # borders
    dr.rectangle([0, 0, w, h], fill=(52, 27, 24))
    dr.rectangle([14, 14, w - 14, h - 14], fill=(142, 58, 42))
    dr.rectangle([24, 24, w - 24, h - 24], fill=(52, 27, 24))
    dr.rectangle([32, 32, w - 32, h - 32], outline=(204, 168, 104), width=4)
    dr.rectangle([44, 44, w - 44, h - 44], fill=(123, 43, 35))
    dr.rectangle([54, 54, w - 54, h - 54], outline=(44, 66, 68), width=7)
    # border motifs: small diamonds
    for x in range(80, w - 70, 56):
        for y in (38, h - 38):
            dr.polygon([(x, y - 7), (x + 18, y), (x, y + 7), (x - 18, y)], fill=(210, 168, 94))
            dr.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(60, 70, 64))
    for y in range(90, h - 80, 56):
        for x in (38, w - 38):
            dr.polygon([(x, y - 7), (x + 18, y), (x, y + 7), (x - 18, y)], fill=(210, 168, 94))
            dr.ellipse([x - 4, y - 4, x + 4, y + 4], fill=(60, 70, 64))
    # field lattice
    for gy in range(110, h - 90, 84):
        for gx in range(110, w - 90, 84):
            cx, cy = gx + (42 if (gy // 84) % 2 else 0), gy
            dr.polygon([(cx, cy - 20), (cx + 26, cy), (cx, cy + 20), (cx - 26, cy)], outline=(211, 154, 88), width=3)
            dr.polygon([(cx, cy - 8), (cx + 11, cy), (cx, cy + 8), (cx - 11, cy)], fill=(52, 84, 86))
            dr.ellipse([cx - 3, cy - 3, cx + 3, cy + 3], fill=(226, 200, 150))
    # central medallion
    cx, cy = w // 2, h // 2
    for rx, ry, col in [(300, 178, (47, 31, 32)), (284, 166, (201, 160, 96)), (258, 150, (44, 69, 72)),
                        (242, 140, (143, 54, 39)), (175, 104, (206, 167, 100)), (150, 89, (46, 68, 72)),
                        (112, 66, (134, 47, 39)), (66, 40, (210, 170, 100)), (46, 28, (47, 30, 30))]:
        dr.polygon([(cx - rx, cy), (cx, cy - ry), (cx + rx, cy), (cx, cy + ry)], fill=col)
    # medallion ornaments
    for dx in (-330, 330):
        for dy in (-120, 120):
            dr.ellipse([cx + dx - 24, cy + dy - 24, cx + dx + 24, cy + dy + 24], fill=(196, 156, 94))
            dr.ellipse([cx + dx - 10, cy + dy - 10, cx + dx + 10, cy + dy + 10], fill=(44, 69, 72))
    # corner motifs
    for sx, sy in [(54, 54), (w - 54, 54), (54, h - 54), (w - 54, h - 54)]:
        dx, dy = (1 if sx < w / 2 else -1), (1 if sy < h / 2 else -1)
        dr.polygon([(sx, sy), (sx + 120 * dx, sy), (sx + 70 * dx, sy + 70 * dy), (sx, sy + 120 * dy)], fill=(198, 158, 96))
        dr.polygon([(sx + 18 * dx, sy + 18 * dy), (sx + 72 * dx, sy + 18 * dy), (sx + 46 * dx, sy + 46 * dy), (sx + 18 * dx, sy + 72 * dy)], fill=(46, 68, 72))
    # central star
    pts = []
    for i in range(16):
        ang = i * math.pi / 8
        r = 42 if i % 2 == 0 else 17
        pts.append((cx + math.cos(ang) * r, cy + math.sin(ang) * r * 0.7))
    dr.polygon(pts, fill=(214, 176, 110))
    dr.ellipse([cx - 8, cy - 8, cx + 8, cy + 8], fill=(60, 30, 30))
    # weave + wear
    arr = np.asarray(img.filter(ImageFilter.GaussianBlur(0.55))).astype(np.float32) / 255.0
    yy, xx = np.mgrid[0:h, 0:w]
    weave = 0.05 * np.sin(xx * 2.2) * np.sin(yy * 2.2) + 0.03 * np.sin(xx * 0.45)
    arr += weave[:, :, None]
    wear = fbm(w, h, 31, 0.018, 4, stretch=1.6)
    arr *= (0.74 + 0.36 * wear)[:, :, None]
    arr = add_grain(np.clip(arr, 0, 1), 32, 0.025)
    save_rgb(arr, "rug.png")


def draw_portrait(size=(320, 340), seed=4):
    """A naive photo-booth portrait, later degraded to look photocopied."""
    w, h = size
    img = Image.new("RGB", size, (86, 92, 96))
    dr = ImageDraw.Draw(img)
    # soft backdrop gradient
    for y in range(h):
        c = int(70 + 35 * (y / h))
        dr.line([(0, y), (w, y)], fill=(c, c + 4, c + 8))
    # shoulders / coat
    dr.polygon([(28, h), (58, 250), (122, 222), (198, 222), (262, 250), (292, h)], fill=(48, 50, 56))
    dr.polygon([(122, 222), (160, 258), (198, 222), (182, 214), (138, 214)], fill=(188, 178, 168))
    # neck
    dr.rectangle([136, 188, 184, 236], fill=(186, 164, 142))
    dr.ellipse([130, 214, 190, 244], fill=(160, 138, 120))
    # hair back
    dr.ellipse([78, 36, 242, 228], fill=(34, 28, 27))
    dr.polygon([(78, 128), (68, 250), (98, 285), (108, 190), (212, 190), (222, 286), (252, 250), (242, 126)], fill=(31, 26, 25))
    # face
    dr.ellipse([102, 70, 218, 226], fill=(190, 164, 140))
    # ears
    dr.ellipse([92, 130, 110, 168], fill=(178, 150, 128))
    dr.ellipse([210, 130, 228, 168], fill=(178, 150, 128))
    # bangs
    dr.polygon([(98, 104), (112, 56), (160, 40), (206, 56), (222, 104), (206, 124), (188, 92), (162, 112), (132, 90), (112, 124)], fill=(34, 28, 27))
    # brows, eyes, nose, mouth
    dr.arc([118, 98, 156, 122], 200, 340, fill=(42, 32, 30), width=4)
    dr.arc([164, 98, 202, 122], 200, 340, fill=(42, 32, 30), width=4)
    dr.ellipse([124, 122, 152, 134], fill=(236, 230, 220))
    dr.ellipse([168, 122, 196, 134], fill=(236, 230, 220))
    dr.ellipse([134, 122, 145, 136], fill=(42, 32, 28))
    dr.ellipse([178, 122, 189, 136], fill=(42, 32, 28))
    dr.arc([122, 114, 154, 132], 190, 350, fill=(30, 24, 22), width=3)
    dr.arc([166, 114, 198, 132], 190, 350, fill=(30, 24, 22), width=3)
    dr.line([(160, 134), (155, 170), (164, 174)], fill=(140, 112, 96), width=3)
    dr.arc([140, 172, 180, 194], 20, 160, fill=(126, 66, 62), width=4)
    dr.arc([146, 184, 174, 198], 15, 165, fill=(150, 84, 78), width=3)
    img = img.filter(ImageFilter.GaussianBlur(1.1))
    arr = np.asarray(img).astype(np.float32) / 255.0
    # high contrast photocopy feel
    lum = arr.mean(axis=2)
    lum = np.clip((lum - 0.12) * 1.35, 0, 1)
    arr = np.stack([lum, lum, lum], axis=2)
    # halftone dots
    yy, xx = np.mgrid[0:h, 0:w]
    dots = (np.sin(xx * 1.3) * np.sin(yy * 1.3))
    arr += (dots[:, :, None] * 0.035)
    return to_img(np.clip(arr, 0, 1))


def make_missing_poster():
    w, h = 520, 740
    pil = paper_base(w, h, 101, (224, 215, 194))
    dr = ImageDraw.Draw(pil)
    dr.rectangle([18, 18, w - 18, 96], fill=(24, 24, 26))
    f_title = font(FONT_OSWALD, 52, 800)
    draw_spaced(dr, (w // 2, 58), "ПРОПАЛ ЧЕЛОВЕК", f_title, (235, 230, 215), spacing=2, anchor="mm")
    portrait = draw_portrait((300, 318)).resize((300, 318), Image.LANCZOS)
    pil.paste(portrait, (110, 116))
    dr = ImageDraw.Draw(pil)
    dr.rectangle([108, 114, 412, 436], outline=(30, 30, 32), width=2)
    dr.text((w // 2, 468), "ЛЕНА СОКОЛОВА", font=font(FONT_OSWALD, 44, 700), fill=(28, 26, 28), anchor="mm")
    dr.text((w // 2, 508), "24 года", font=font(FONT_OSWALD, 25, 500), fill=(55, 50, 50), anchor="mm")
    body_f = font(FONT_OSWALD, 21, 400)
    lines = [
        "Пропала 8 декабря около 23:00.",
        "Последний раз её видели у станции.",
        "Была одета: тёмное пальто, серый шарф.",
        "Особые приметы: шрам над левой бровью.",
    ]
    y = 538
    for line in lines:
        dr.text((w // 2, y), line, font=body_f, fill=(38, 35, 36), anchor="mm")
        y += 27
    dr.line([(58, 650), (w - 58, 650)], fill=(45, 42, 42), width=2)
    dr.text((w // 2, 673), "ЕСЛИ ВЫ ЧТО-ТО ЗНАЕТЕ, ПОЗВОНИТЕ:", font=font(FONT_OSWALD, 17, 600), fill=(110, 30, 26), anchor="mm")
    dr.text((w // 2, 702), "02-404", font=font(FONT_OSWALD, 34, 700), fill=(28, 26, 28), anchor="mm")
    # vertical tear lines for pull tabs at the bottom
    for x in range(60, w - 50, 80):
        dr.line([(x, 650), (x, h - 8)], fill=(150, 142, 126), width=1)
    for x in range(100, w - 40, 80):
        dr.text((x, 716), "02-404", font=font(FONT_OSWALD, 12, 600), fill=(50, 46, 44), anchor="mm")
    # creases and tape
    pil = pil.rotate(-0.8, expand=True, resample=Image.BICUBIC, fillcolor=(0, 0, 0))
    pil = pil.crop((10, 10, 10 + w, 10 + h))
    rgba = pil.convert("RGBA")
    for xy, ang in [((70, 14), -20), ((w - 78, 16), 18)]:
        t, pos = tape(dr, xy, ang)
        rgba.alpha_composite(t, pos)
    rgba = rgba.convert("RGB")
    arr = np.asarray(rgba).astype(np.float32) / 255.0
    arr *= grime(w, h, 102, 0.5, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 103, 0.02), "poster_missing.png")


def make_calendar():
    w, h = 600, 760
    pil = Image.new("RGB", (w, h), (232, 226, 209))
    dr = ImageDraw.Draw(pil)
    # wall art top
    dr.rectangle([0, 0, w, 190], fill=(48, 76, 82))
    for i in range(190):
        c = int(30 + 50 * i / 190)
        dr.line([(0, i), (w, i)], fill=(c, c + 24, c + 30))
    dr.ellipse([w - 190, 22, w - 52, 160], fill=(214, 190, 136))
    dr.rectangle([0, 190, w, 760], fill=(231, 224, 206))
    # mount Fuji-ish silhouette
    dr.polygon([(40, 190), (190, 92), (235, 124), (290, 86), (410, 190)], fill=(24, 40, 48))
    dr.polygon([(172, 108), (190, 92), (208, 107), (196, 117), (186, 110), (178, 120)], fill=(220, 216, 206))
    dr.text((58, 176), "ДЕКАБРЬ 1998", font=font(FONT_OSWALD, 46, 700), fill=(148, 42, 34), anchor="lm")
    f_wd = font(FONT_OSWALD, 21, 600)
    f_day = font(FONT_OSWALD, 31, 600)
    f_small = font(FONT_OSWALD, 14, 500)
    days = ["ПН", "ВТ", "СР", "ЧТ", "ПТ", "СБ", "ВС"]
    x0, y0, cw, ch = 32, 222, 76, 78
    for i, d in enumerate(days):
        dr.text((x0 + i * cw + cw // 2, y0 + 12), d, font=f_wd, fill=(150, 40, 34) if i >= 5 else (48, 46, 44), anchor="mm")
    dr.line([(x0, y0 + 30), (x0 + 7 * cw, y0 + 30)], fill=(80, 74, 68), width=2)
    # December 1998 starts on Tuesday (index 1)
    for day in range(1, 32):
        idx = day + 0  # 1st -> Tuesday
        col = (idx + 0) % 7  # 0=Mon; day1 -> index1 Tue => (day)%7: 1->1
        col = day % 7
        row = (day + 0) // 7
        if col == 0:
            row = day // 7
        cx = x0 + col * cw + cw // 2
        cy = y0 + 34 + row * ch + 28
        color = (150, 44, 38) if col >= 5 else (42, 40, 42)
        # cross out elapsed days
        if day <= 28:
            dr.text((cx, cy), str(day), font=f_day, fill=(112, 106, 98), anchor="mm")
            dr.line([(cx - 18, cy - 14), (cx + 16, cy + 16)], fill=(120, 100, 96), width=2)
            dr.line([(cx + 18, cy - 14), (cx - 16, cy + 16)], fill=(120, 100, 96), width=2)
        else:
            dr.text((cx, cy), str(day), font=f_day, fill=color, anchor="mm")
    # handwritten markings
    f_hand = font(FONT_CAVEAT, 34, 650)
    f_hand_s = font(FONT_CAVEAT, 27, 600)
    dr.ellipse([x0 + 1 * cw + 8, y0 + 34 + 4 * ch + 4, x0 + 1 * cw + cw - 8, y0 + 34 + 4 * ch + ch - 4], outline=RED_MARK, width=5)
    dr.text((x0 + 1 * cw + 40, y0 + 34 + 4 * ch + 38), "29", font=font(FONT_CAVEAT, 58, 700), fill=RED_MARK, anchor="mm")
    dr.text((x0 + 38, 672), "смена до 2:00", font=f_hand, fill=BLUE_INK, anchor="lm")
    dr.line([(x0 + 172, 676), (x0 + 390, 676)], fill=BLUE_INK, width=3)
    dr.text((x0 + 300, 638), "Лена — 8 дек.", font=f_hand_s, fill=BLUE_INK, anchor="lm")
    dr.ellipse([x0 + 6 * cw - 8, y0 + 34 + 1 * ch + 4, x0 + 6 * cw + cw + 2, y0 + 34 + 1 * ch + ch - 2], outline=BLUE_INK, width=3)
    dr.text((x0 + 7 * cw + 0, 712), "не смотреть в зеркало", font=font(FONT_CAVEAT, 29, 650), fill=RED_MARK, anchor="rm")
    pil = pil.filter(ImageFilter.GaussianBlur(0.35))
    arr = np.asarray(pil).astype(np.float32) / 255.0
    arr *= grime(w, h, 111, 0.35, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 112, 0.02), "calendar.png")


def make_note_fridge():
    w, h = 420, 520
    pil = paper_base(w, h, 121, (226, 211, 150))
    dr = ImageDraw.Draw(pil)
    for y in range(70, h - 20, 38):
        dr.line([(18, y), (w - 18, y)], fill=(140, 156, 174), width=1)
    dr.line([(54, 0), (54, h)], fill=(196, 90, 84), width=2)
    f = font(FONT_CAVEAT, 43, 620)
    y = 42
    for line, col in [("купить:", INK), ("— молоко", INK), ("— лапша", INK), ("— батарейки", INK),
                      ("позвонить маме", INK), ("вынести мусор", INK), ("протереть зеркало", BLUE_INK)]:
        dr.text((66, y), line, font=f, fill=col, anchor="la")
        y += 43
    f2 = font(FONT_CAVEAT, 36, 700)
    dr.text((62, 376), "ОНА ОПЯТЬ СТОЯЛА", font=f2, fill=RED_MARK, anchor="la")
    dr.text((62, 418), "ЗА СПИНОЙ, КОГДА Я", font=f2, fill=RED_MARK, anchor="la")
    dr.text((62, 460), "МЫЛА РУКИ", font=f2, fill=RED_MARK, anchor="la")
    dr.line([(60, 444), (340, 438)], fill=RED_MARK, width=3)
    # coffee ring
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    od.ellipse([286, 64, 396, 174], outline=(110, 72, 40, 75), width=7)
    ov = ov.filter(ImageFilter.GaussianBlur(2.5))
    pil = Image.alpha_composite(pil.convert("RGBA"), ov).convert("RGB")
    arr = np.asarray(pil).astype(np.float32) / 255.0
    arr *= grime(w, h, 122, 0.35, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 123, 0.018), "note_fridge.png")


def make_note_table():
    w = h = 520
    pil = paper_base(w, h, 131, (230, 224, 206))
    dr = ImageDraw.Draw(pil)
    f = font(FONT_CAVEAT, 56, 640)
    f_r = font(FONT_CAVEAT, 62, 700)
    dr.text((58, 54), "Теперь таблетка.", font=f, fill=INK)
    dr.text((58, 118), "Аптечка в ванной.", font=f, fill=INK)
    dr.text((58, 204), "И пожалуйста,", font=f, fill=INK)
    dr.text((48, 276), "НЕ СМОТРИ", font=f_r, fill=RED_MARK)
    dr.text((48, 340), "В ЗЕРКАЛО.", font=f_r, fill=RED_MARK)
    dr.line([(44, 326), (450, 320)], fill=RED_MARK, width=5)
    dr.line([(44, 394), (460, 388)], fill=RED_MARK, width=4)
    dr.text((414, 438), "— Л.", font=font(FONT_CAVEAT, 54, 650), fill=INK)
    dr.line([(120, 472), (190, 468)], fill=(170, 160, 145), width=1)
    ov = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    od = ImageDraw.Draw(ov)
    od.ellipse([372, 26, 470, 124], outline=(122, 86, 50, 55), width=6)
    ov = ov.filter(ImageFilter.GaussianBlur(2.0))
    pil = Image.alpha_composite(pil.convert("RGBA"), ov).convert("RGB")
    arr = np.asarray(pil).astype(np.float32) / 255.0
    arr *= grime(w, h, 132, 0.3, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 133, 0.018), "note_table.png")


def draw_idol(size=(300, 380)):
    w, h = size
    img = Image.new("RGBA", size, (0, 0, 0, 0))
    dr = ImageDraw.Draw(img)
    # hair back
    dr.ellipse([74, 24, 232, 210], fill=(38, 25, 24, 255))
    dr.polygon([(76, 120), (48, 280), (96, 330), (114, 200), (120, 300), (204, 330), (238, 270), (220, 150)], fill=(38, 25, 24, 255))
    # shoulders / dress
    dr.polygon([(38, 380), (76, 286), (130, 262), (170, 262), (228, 286), (270, 380)], fill=(238, 228, 214, 255))
    dr.polygon([(126, 264), (160, 300), (196, 264), (180, 252), (142, 252)], fill=(214, 164, 140, 255))
    # neck & face
    dr.rectangle([134, 220, 176, 270], fill=(232, 190, 164, 255))
    dr.ellipse([96, 76, 208, 242], fill=(244, 208, 182, 255))
    # bangs
    dr.polygon([(92, 130), (106, 62), (158, 38), (206, 64), (214, 132), (196, 94), (172, 118), (148, 88), (124, 118), (108, 94)], fill=(44, 28, 26, 255))
    # eyes (closed, singing)
    dr.arc([112, 132, 148, 154], 200, 340, fill=(50, 34, 32, 255), width=5)
    dr.arc([164, 132, 200, 154], 200, 340, fill=(50, 34, 32, 255), width=5)
    dr.line([(108, 128), (124, 122)], fill=(50, 34, 32, 255), width=4)
    dr.line([(204, 128), (188, 122)], fill=(50, 34, 32, 255), width=4)
    # cheeks, mouth
    dr.ellipse([104, 162, 130, 180], fill=(238, 150, 144, 255))
    dr.ellipse([184, 162, 210, 180], fill=(238, 150, 144, 255))
    dr.ellipse([146, 184, 176, 210], fill=(160, 54, 62, 255))
    dr.arc([148, 182, 176, 200], 190, 350, fill=(246, 220, 212, 255), width=3)
    # hand holding microphone
    dr.line([(214, 300), (240, 236)], fill=(60, 60, 66, 255), width=9)
    dr.ellipse([228, 206, 264, 240], fill=(64, 64, 70, 255))
    dr.ellipse([92, 300, 130, 344], fill=(244, 208, 182, 255))
    return img.filter(ImageFilter.GaussianBlur(0.7))


def make_poster_idol():
    w, h = 520, 740
    img = Image.new("RGB", (w, h), (212, 76, 112))
    # vertical gradient orange -> pink -> purple
    arr = np.zeros((h, w, 3))
    top = np.array([0.95, 0.78, 0.40])
    mid = np.array([0.85, 0.34, 0.46])
    bot = np.array([0.30, 0.20, 0.45])
    t = np.linspace(0, 1, h)[:, None, None]
    arr[:] = np.where(t < 0.5, top + (mid - top) * (t * 2), mid + (bot - mid) * ((t - 0.5) * 2))
    img = to_img(arr)
    dr = ImageDraw.Draw(img, "RGBA")
    # sunburst
    cx, cy = w // 2, 330
    for i in range(24):
        a0 = i * math.pi / 12 + 0.05
        a1 = a0 + math.pi / 24
        p1 = (cx + math.cos(a0) * 900, cy + math.sin(a0) * 900)
        p2 = (cx + math.cos(a1) * 900, cy + math.sin(a1) * 900)
        if i % 2 == 0:
            dr.polygon([(cx, cy), p1, p2], fill=(255, 236, 170, 34))
    # halftone dots
    for y in range(0, h, 14):
        for x in range(0, w, 14):
            if (x // 14 + y // 14) % 2 == 0 and y > 470:
                dr.ellipse([x, y, x + 4, y + 4], fill=(255, 220, 210, 45))
    # big circle behind idol
    dr.ellipse([cx - 226, 38, cx + 226, 490], fill=(246, 228, 190, 70))
    dr.ellipse([cx - 214, 50, cx + 214, 478], outline=(255, 248, 230, 200), width=5)
    idol = draw_idol().resize((420, 532), Image.LANCZOS)
    img.paste(idol, (50, 30), idol)
    dr = ImageDraw.Draw(img, "RGBA")
    # name
    f_big = font(FONT_OSWALD, 148, 800)
    draw_spaced(dr, (w // 2, 600), "МИКА", f_big, (252, 244, 226), spacing=14, anchor="mm")
    draw_spaced(dr, (w // 2 + 5, 605), "МИКА", f_big, (62, 26, 50), spacing=14, anchor="mm")
    # redraw cream on top offset slightly for drop shadow
    dr2 = ImageDraw.Draw(img.convert("RGBA"), "RGBA")
    img2 = img.convert("RGBA")
    d2 = ImageDraw.Draw(img2, "RGBA")
    draw_spaced(d2, (w // 2, 592), "МИКА", f_big, (252, 244, 226), spacing=14, anchor="mm")
    img = img2.convert("RGB")
    dr = ImageDraw.Draw(img)
    draw_spaced(dr, (w // 2, 676), "ПЕРВЫЙ АЛЬБОМ", font(FONT_OSWALD, 27, 600), (40, 24, 42), spacing=3, anchor="mm")
    draw_spaced(dr, (w // 2, 708), "«ПОСЛЕДНИЙ ПОЕЗД»", font(FONT_OSWALD, 31, 700), (252, 240, 220), spacing=1, anchor="mm")
    # little stars
    for sx, sy in [(50, 80), (470, 120), (64, 520), (456, 500)]:
        pts = []
        for i in range(8):
            ang = i * math.pi / 4
            r = 16 if i % 2 == 0 else 6
            pts.append((sx + math.cos(ang) * r, sy + math.sin(ang) * r))
        dr.polygon(pts, fill=(255, 244, 206))
    pil = img.filter(ImageFilter.GaussianBlur(0.4)).rotate(-1.2, expand=True, fillcolor=(20, 20, 20))
    pil = pil.crop((10, 10, 10 + w, 10 + h))
    arr = np.asarray(pil).astype(np.float32) / 255.0
    arr *= grime(w, h, 141, 0.35, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 142, 0.022), "poster_idol.png")


def make_poster_coffee():
    w, h = 520, 740
    img = Image.new("RGB", (w, h), (16, 46, 48))
    dr = ImageDraw.Draw(img)
    # background rays
    for i in range(18):
        a = i * 2 * math.pi / 18
        dr.polygon([(w // 2, 300), (w // 2 + math.cos(a) * 800, 300 + math.sin(a) * 800),
                    (w // 2 + math.cos(a + 0.12) * 800, 300 + math.sin(a + 0.12) * 800)], fill=(20, 62, 62))
    dr.ellipse([w // 2 - 168, 132, w // 2 + 168, 468], fill=(222, 104, 42))
    dr.ellipse([w // 2 - 150, 150, w // 2 + 150, 450], fill=(238, 174, 76))
    # can
    can_w, can_h = 112, 220
    cx, top = w // 2, 190
    dr.rounded_rectangle([cx - can_w // 2, top, cx + can_w // 2, top + can_h], radius=18, fill=(196, 204, 206))
    dr.rounded_rectangle([cx - can_w // 2, top, cx + can_w // 2, top + 26], radius=10, fill=(128, 136, 140))
    dr.ellipse([cx - can_w // 2 + 8, top - 8, cx + can_w // 2 - 8, top + 18], fill=(210, 216, 216), outline=(100, 108, 112), width=3)
    dr.rectangle([cx - can_w // 2, top + 54, cx + can_w // 2, top + 172], fill=(128, 32, 32))
    # crescent moon + stars on can
    dr.ellipse([cx - 20, top + 72, cx + 30, top + 122], fill=(240, 198, 112))
    dr.ellipse([cx - 8, top + 62, cx + 40, top + 112], fill=(128, 32, 32))
    dr.text((cx, top + 144), "ПОЛНОЧЬ", font=font(FONT_OSWALD, 21, 700), fill=(244, 228, 190), anchor="mm")
    # steam
    for sx in (-22, 0, 22):
        pts = [(cx + sx + math.sin(k * 0.7) * 6, top - 12 - k * 9) for k in range(8)]
        dr.line(pts, fill=(230, 220, 196), width=3)
    dr.ellipse([30, 568, 90, 628], fill=(222, 104, 42))
    # typography
    f_big = font(FONT_OSWALD, 104, 800)
    draw_spaced(dr, (w // 2, 548), "ПОЛНОЧЬ", f_big, (242, 226, 184), spacing=4, anchor="mm")
    draw_spaced(dr, (w // 2, 632), "КОФЕ, КОТОРЫЙ НЕ ДАЁТ УСНУТЬ", font(FONT_OSWALD, 25, 600), (226, 142, 80), spacing=2, anchor="mm")
    dr.rectangle([0, 670, w, 740], fill=(222, 104, 42))
    draw_spaced(dr, (w // 2, 704), "НОЧНАЯ СМЕНА — ЭТО ТЫ", font(FONT_OSWALD, 29, 700), (20, 42, 44), spacing=2, anchor="mm")
    pil = img.filter(ImageFilter.GaussianBlur(0.45))
    arr = np.asarray(pil).astype(np.float32) / 255.0
    arr *= grime(w, h, 151, 0.4, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 152, 0.022), "poster_coffee.png")


def make_photo_frame():
    w, h = 480, 500
    pil = Image.new("RGB", (w, h), (232, 226, 212))
    dr = ImageDraw.Draw(pil)
    photo = Image.new("RGB", (440, 380), (112, 132, 146))
    pd = ImageDraw.Draw(photo)
    for y in range(380):
        c = int(140 - 50 * (y / 380))
        pd.line([(0, y), (440, y)], fill=(c - 8, c + 2, c + 20))
    # ground
    pd.rectangle([0, 300, 440, 380], fill=(78, 86, 72))
    # two girls, stylised
    def girl(cx, base, coat, hair, long_hair):
        pd.ellipse([cx - 46, base - 242, cx + 46, base - 142], fill=hair)
        if long_hair:
            pd.polygon([(cx - 46, base - 200), (cx - 58, base - 96), (cx - 26, base - 90), (cx - 22, base - 170),
                        (cx + 22, base - 170), (cx + 26, base - 90), (cx + 58, base - 96), (cx + 46, base - 200)], fill=hair)
        pd.polygon([(cx - 76, base), (cx - 52, base - 132), (cx, base - 158), (cx + 52, base - 132), (cx + 76, base)], fill=coat)
        pd.ellipse([cx - 35, base - 226, cx + 35, base - 128], fill=(228, 192, 164))
        pd.polygon([(cx - 34, base - 198), (cx - 24, base - 244), (cx + 8, base - 256), (cx + 36, base - 226), (cx + 34, base - 188), (cx + 20, base - 212), (cx - 4, base - 194), (cx - 22, base - 212)], fill=hair)
        pd.ellipse([cx - 18, base - 184, cx - 8, base - 174], fill=(44, 34, 30))
        pd.ellipse([cx + 8, base - 184, cx + 18, base - 174], fill=(44, 34, 30))
        pd.arc([cx - 14, base - 162, cx + 14, base - 146], 15, 165, fill=(130, 62, 60), width=3)
        pd.ellipse([cx - 28, base - 172, cx - 15, base - 160], fill=(226, 142, 130))
        pd.ellipse([cx + 15, base - 172, cx + 28, base - 160], fill=(226, 142, 130))
    girl(130, 350, (88, 74, 68), (48, 34, 28), False)
    girl(310, 352, (142, 92, 70), (36, 26, 24), True)
    photo = photo.filter(ImageFilter.GaussianBlur(1.3))
    photo = film_photo(photo, 161, sepia=0.55, grain=0.06)
    pil.paste(photo, (20, 20))
    dr = ImageDraw.Draw(pil)
    # black marker scribble over the right girl's face
    rng = np.random.default_rng(162)
    for i in range(16):
        y0 = 160 + i * 9 + rng.integers(-3, 4)
        dr.line([(286 + rng.integers(-8, 8), y0), (356 + rng.integers(-8, 8), y0 + rng.integers(-12, 12))], fill=(18, 17, 18), width=4)
    dr.text((w // 2, 450), "Лена и ты, 1994", font=font(FONT_CAVEAT, 46, 620), fill=(46, 40, 46), anchor="mm")
    arr = np.asarray(pil).astype(np.float32) / 255.0
    arr *= grime(w, h, 163, 0.3, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 164, 0.02), "photo_frame.png")


def make_vhs_label():
    w, h = 420, 180
    pil = paper_base(w, h, 171, (226, 220, 204))
    dr = ImageDraw.Draw(pil)
    dr.rectangle([6, 6, w - 7, h - 7], outline=(80, 76, 70), width=2)
    dr.line([(12, 76), (w - 12, 76)], fill=(156, 48, 40), width=3)
    dr.text((22, 30), "VHS · 180", font=font(FONT_PIXEL, 15), fill=(42, 38, 38), anchor="lm")
    dr.text((22, 54), "КВАРТИРА 404 · 29.12", font=font(FONT_PIXEL, 12), fill=(50, 46, 46), anchor="lm")
    dr.text((24, 96), "НЕ СМОТРИ ДО КОНЦА", font=font(FONT_CAVEAT, 46, 700), fill=RED_MARK, anchor="lm")
    dr.text((24, 142), "она уже внутри", font=font(FONT_CAVEAT, 42, 620), fill=BLUE_INK, anchor="lm")
    arr = np.asarray(pil).astype(np.float32) / 255.0
    arr *= grime(w, h, 172, 0.4, True)
    save_rgb(add_grain(np.clip(arr, 0, 1), 173, 0.02), "vhs_label.png")


def main():
    make_rug()
    make_missing_poster()
    make_calendar()
    make_note_fridge()
    make_note_table()
    make_poster_idol()
    make_poster_coffee()
    make_photo_frame()
    make_vhs_label()
    print("print textures done")


if __name__ == "__main__":
    main()
