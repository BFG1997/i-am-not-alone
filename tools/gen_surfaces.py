"""Tileable surface textures (walls, floors, wood, tiles, fabrics)."""
from __future__ import annotations

import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from tex_common import OUT, add_grain, fbm, grime, normal_from_height, periodic_noise, save_rgb, to_img

RNG = np.random.default_rng(404)


def make_wall_living():
    w = h = 512
    x = np.arange(w)[None, :] / w
    y = np.arange(h)[:, None] / h
    # period 1/4 of the texture: broad warm band, thin olive lines, hairline
    ph = (x * 4.0) % 1.0
    band = 0.5 + 0.5 * np.cos((ph - 0.5) * 2 * np.pi)
    stripe = 0.10 * np.cos(ph * 2 * np.pi) + 0.06 * np.cos(ph * 2 * np.pi * 3)
    line1 = np.exp(-((ph - 0.08) ** 2) / 0.00035) + np.exp(-((ph - 0.92) ** 2) / 0.00035)
    line2 = np.exp(-((ph - 0.5) ** 2) / 0.00018)
    base = np.array([0.59, 0.53, 0.40])
    img = np.zeros((h, w, 3))
    img[:] = base
    img *= (1.0 + stripe * 0.55)[:, :, None]
    img -= line1[:, :, None] * np.array([0.16, 0.15, 0.11])
    img -= line2[:, :, None] * np.array([0.07, 0.06, 0.045])
    # faint ornamental diamonds
    motif = np.zeros((h, w))
    for cy in range(0, h, 128):
        for cx in range(0, w, 128):
            yy, xx = np.mgrid[0:128, 0:128]
            d = np.abs(xx - 64) / 34 + np.abs(yy - 64) / 50
            m = np.clip(1.15 - np.abs(d - 0.72) * 5.0, 0, 1) + np.clip(1.0 - np.abs(np.abs(xx - 64) + np.abs(yy - 64) - 16) * 0.35, 0, 1) * 0.5
            motif[cy:cy + 128, cx:cx + 128] += m
    img += motif[:, :, None] * np.array([0.055, 0.05, 0.035])
    # paper texture
    paper = periodic_noise(w, h, 11, 0.35, 0.06)
    img *= (0.94 + 0.10 * paper)[:, :, None]
    # horizontal seam every half
    dy = y % 0.5
    seam = np.exp(-(np.minimum(dy, 0.5 - dy) ** 2) / 0.00001)
    img -= seam[:, :, None] * 0.06
    img *= grime(w, h, 21, 0.55, brown=True)
    save_rgb(add_grain(img, 31, 0.022), "wall_living.png")
    save_rgb(0.5 + 0.5 * np.clip(np.cos(ph * 2 * np.pi) * 0.5 + 0.5 + line1 * 0.8, 0, 1), "wall_living_n.png")


def make_wall_hall():
    w = h = 512
    x = np.arange(w)[None, :] / w
    ph = (x * 6.0) % 1.0
    stripe = 0.08 * np.cos(ph * 2 * np.pi)
    seam = np.exp(-((((x * 6.0) % 1.0) - 0.5) ** 2) / 0.0007)
    base = np.array([0.42, 0.46, 0.37])
    img = np.zeros((h, w, 3))
    img[:] = base
    img *= (1.0 + stripe)[:, :, None]
    img -= seam[:, :, None] * np.array([0.065, 0.065, 0.055])
    # small faded floral dots
    dots = np.zeros((h, w))
    for cy in range(0, h, 64):
        for cx in range(0, w, 64):
            yy, xx = np.mgrid[0:64, 0:64]
            r = np.sqrt((xx - 32) ** 2 + (yy - 32) ** 2)
            dots[cy:cy + 64, cx:cx + 64] += np.clip(1 - np.abs(r - 7) / 2.5, 0, 1) + np.clip(1 - r / 3.0, 0, 1)
    img += dots[:, :, None] * np.array([0.045, 0.045, 0.03])
    paper = periodic_noise(w, h, 41, 0.35, 0.08)
    img *= (0.93 + 0.12 * paper)[:, :, None]
    img *= grime(w, h, 51, 0.65, brown=True)
    save_rgb(add_grain(img, 61, 0.024), "wall_hall.png")


def make_wood_panel():
    w = h = 512
    img = np.zeros((h, w, 3))
    yy, xx = np.mgrid[0:h, 0:w]
    board_w = 128
    for b in range(4):
        m = (xx >= b * board_w) & (xx < (b + 1) * board_w)
        tone = [0.88, 0.96, 1.04, 0.91][b]
        col = np.array([0.29, 0.19, 0.12]) * tone
        region = np.zeros((h, w))
        region[m] = 1.0
        grain = periodic_noise(w, h, 70 + b, 0.05, 0.35)
        wavy = 0.5 + 0.5 * np.sin((xx * 0.11 + yy * 0.006 + np.sin(yy * 0.02 + b) * 1.2) % (2 * np.pi))
        g = 0.80 + 0.26 * grain + 0.08 * wavy
        img += region[:, :, None] * col[None, None, :] * g[:, :, None]
        # bevels at board edges
        local = ((xx - b * board_w) % board_w)
        img *= (1.0 - region * (np.exp(-local ** 2 / 5.0) * 0.45 + np.exp(-(board_w - local) ** 2 / 5.0) * 0.3))[:, :, None]
        img += (region * np.exp(-(local - 3.5) ** 2 / 3.0) * 0.055)[:, :, None]
    img *= grime(w, h, 81, 0.35, True)
    save_rgb(add_grain(np.clip(img, 0, 1), 91, 0.02), "wood_panel.png")


def make_floor_wood():
    w = h = 512
    rows = 5
    rh = h / rows
    yy, xx = np.mgrid[0:h, 0:w]
    img = np.zeros((h, w, 3))
    height = np.zeros((h, w))
    rng = np.random.default_rng(5)
    palette = [(0.30, 0.20, 0.125), (0.36, 0.245, 0.155), (0.27, 0.18, 0.115), (0.33, 0.225, 0.145), (0.25, 0.165, 0.105)]
    for r in range(rows):
        y0, y1 = int(r * rh), int((r + 1) * rh)
        row_y = yy[y0:y1, :]
        seams_x = [int((r * 173 + 60) % 512), int((r * 173 + 60 + 256) % 512)]
        # boundaries of the two planks in this row
        xs = sorted(seams_x)
        edges = [0] + xs + [512]
        for p in range(len(edges) - 1):
            a, b = edges[p], edges[p + 1]
            if b - a < 8:
                continue
            base = np.array(palette[int(rng.integers(0, len(palette)))])
            n = periodic_noise(w, y1 - y0, 100 + r * 7 + p, 0.22, 0.028)
            grain = periodic_noise(w, y1 - y0, 200 + r * 5 + p, 0.08, 0.012)
            wave = 0.5 + 0.5 * np.sin((row_y * 0.35 + 0.6 * np.sin(xx[y0:y1, :] * 0.035 + r) + p) * 2 * np.pi)
            shade = 0.74 + 0.30 * n + 0.15 * grain + 0.08 * wave
            tile = base[None, None, :] * shade[:, :, None]
            img[y0:y1, a:b] = tile[:, a:b]
            height[y0:y1, a:b] = 0.55 + 0.25 * n[:, a:b] + 0.2 * grain[:, a:b]
        # horizontal seams
        edge_y = np.minimum(row_y - y0, (y1 - 1) - row_y)
        dark = np.exp(-edge_y / 1.8)
        img[y0:y1] *= (1.0 - 0.55 * dark)[:, :, None]
        height[y0:y1] *= (1.0 - 0.5 * dark)
        # vertical joints
        for sx in xs:
            dist = np.minimum(np.abs(xx[y0:y1] - sx), 512 - np.abs(xx[y0:y1] - sx))
            dj = np.exp(-dist / 1.6)
            img[y0:y1] *= (1.0 - 0.55 * dj)[:, :, None]
            height[y0:y1] *= (1.0 - 0.5 * dj)
    img *= grime(w, h, 301, 0.25, True)
    img = add_grain(np.clip(img * 1.25, 0, 1), 311, 0.018)
    save_rgb(img, "floor_wood.png")
    save_rgb(np.asarray(normal_from_height(height, 2.2)) / 255.0, "floor_wood_n.png")


def make_tiles(name, n, grout_px, base, variation, seed, size=512):
    w = h = size
    t = w / n
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    lx = xx % t
    ly = yy % t
    dx = np.minimum(lx, t - lx)
    dy = np.minimum(ly, t - ly)
    edge = np.minimum(dx, dy)
    grout = np.clip(1.0 - (edge - grout_px) / 1.2, 0, 1)
    rng = np.random.default_rng(seed)
    tones = rng.uniform(-1, 1, (n, n))
    ti = (yy // t).astype(int) % n
    tj = (xx // t).astype(int) % n
    tone = tones[ti, tj]
    n1 = fbm(w, h, seed + 3, 0.06, 4)
    n2 = periodic_noise(w, h, seed + 4, 0.3)
    img = np.zeros((h, w, 3))
    for i in range(3):
        img[:, :, i] = base[i] * (1.0 + variation * tone + 0.08 * (n1 - 0.5) + 0.025 * (n2 - 0.5))
    # bevel highlight on the upper/left edges, shadow lower/right
    img += ((np.exp(-(ly - grout_px - 2) ** 2 / 2.5) - np.exp(-(ly - (t - 2.5)) ** 2 / 2.5)) * 0.06)[:, :, None]
    img += ((np.exp(-(lx - grout_px - 2) ** 2 / 2.5) - np.exp(-(lx - (t - 2.5)) ** 2 / 2.5)) * 0.05)[:, :, None]
    grout_col = np.array([0.20, 0.19, 0.16]) * (0.8 + 0.4 * n1[:, :, None])
    img = img * (1 - grout[:, :, None]) + grout_col * grout[:, :, None]
    # grime gathered around grout
    near = np.exp(-np.maximum(edge - grout_px, 0) / 16.0) * (0.25 + 0.75 * n1)
    img *= (1.0 - 0.34 * near)[:, :, None]
    img *= grime(w, h, seed + 10, 0.45, True)
    img = add_grain(np.clip(img, 0, 1), seed + 11, 0.02)
    save_rgb(img, name + ".png")
    height = (1.0 - grout) * (0.75 + 0.2 * n2) + 0.05
    save_rgb(np.asarray(normal_from_height(height, 3.0)) / 255.0, name + "_n.png")


def make_ceiling():
    w = h = 512
    n1 = fbm(w, h, 401, 0.02, 4)
    n2 = periodic_noise(w, h, 402, 0.3)
    base = np.array([0.66, 0.64, 0.575])
    img = np.zeros((h, w, 3))
    for i in range(3):
        img[:, :, i] = base[i] * (0.86 + 0.22 * n1 + 0.05 * (n2 - 0.5))
    img *= grime(w, h, 403, 0.65, True)
    # water rings
    pil = to_img(img)
    dr = ImageDraw.Draw(pil, "RGBA")
    rng = random_rng(404)
    for _ in range(3):
        cx, cy = rng.integers(60, 452), rng.integers(60, 452)
        r = int(rng.integers(26, 60))
        for k in range(3):
            dr.ellipse([cx - r - k * 8, cy - r * 0.8 - k * 6, cx + r + k * 8, cy + r * 0.8 + k * 6], outline=(70, 50, 28, 35), width=2)
    # hairline cracks
    for _ in range(3):
        x, y = rng.integers(0, w), rng.integers(0, h)
        pts = [(int(x), int(y))]
        for _ in range(rng.integers(5, 11)):
            x += rng.integers(-24, 25)
            y += rng.integers(-18, 25)
            pts.append((int(x), int(y)))
        dr.line(pts, fill=(40, 34, 26, 70), width=1)
    pil = pil.filter(ImageFilter.GaussianBlur(0.4))
    arr = np.asarray(pil).astype(np.float32) / 255.0
    save_rgb(add_grain(arr, 410, 0.022), "ceiling.png")


def random_rng(seed):
    return np.random.default_rng(seed)


def make_concrete():
    w = h = 512
    n1 = fbm(w, h, 501, 0.03, 4)
    n2 = periodic_noise(w, h, 502, 0.35)
    n3 = periodic_noise(w, h, 503, 0.03, 0.12)
    base = np.array([0.30, 0.31, 0.30])
    img = np.zeros((h, w, 3))
    for i in range(3):
        img[:, :, i] = base[i] * (0.78 + 0.40 * n1 + 0.12 * (n2 - 0.5) + 0.10 * (n3 - 0.5))
    # pores
    pores = periodic_noise(w, h, 504, 0.25)
    img -= np.clip((pores - 0.72) * 4.0, 0, 1)[:, :, None] * 0.22
    # formwork lines
    yy = np.arange(h)[:, None]
    img -= (np.exp(-((yy % 256) - 2) ** 2 / 3.0))[:, :, None] * 0.10
    img *= grime(w, h, 505, 0.65, True)
    arr = add_grain(np.clip(img, 0, 1), 506, 0.03)
    save_rgb(arr, "concrete.png")
    save_rgb(np.asarray(normal_from_height(arr.mean(axis=2), 3.0)) / 255.0, "concrete_n.png")


def make_fabric(name, color, seed, plaid=False, stripe_color=(0, 0, 0), scale=1.0):
    w = h = 256
    yy, xx = np.mgrid[0:h, 0:w]
    freq = 2 * np.pi / (8 * scale)
    weave = 0.5 + 0.25 * np.sin(xx * freq) * np.sin(yy * freq * 0.5) + 0.15 * np.sin(yy * freq * 0.5) * np.cos(xx * freq * 2)
    n = fbm(w, h, seed, 0.04, 3)
    img = np.zeros((h, w, 3))
    for i in range(3):
        img[:, :, i] = color[i] * (0.78 + 0.30 * n + 0.16 * weave)
    if plaid:
        sx = (np.abs(((xx / 64.0) % 1.0) - 0.5) < 0.07).astype(float)
        sy = (np.abs(((yy / 64.0) % 1.0) - 0.5) < 0.07).astype(float)
        band = np.clip(sx + sy, 0, 1)
        for i in range(3):
            img[:, :, i] = img[:, :, i] * (1 - 0.5 * band) + stripe_color[i] * 0.5 * band
        # thin accent lines
        thin = ((np.abs(((xx / 64.0) % 1.0) - 0.5) < 0.015) | (np.abs(((yy / 64.0) % 1.0) - 0.5) < 0.015)).astype(float)
        img = img * (1 - 0.35 * thin[:, :, None]) + np.array([0.72, 0.64, 0.48]) * 0.35 * thin[:, :, None]
    arr = add_grain(np.clip(img, 0, 1), seed + 2, 0.02)
    save_rgb(arr, name + ".png")
    save_rgb(np.asarray(normal_from_height(weave, 1.8)) / 255.0, name + "_n.png")


def make_wood_table():
    w = h = 512
    grain = periodic_noise(w, h, 601, 0.30, 0.03)
    grain2 = periodic_noise(w, h, 602, 0.07, 0.008)
    yy, xx = np.mgrid[0:h, 0:w]
    wave = 0.5 + 0.5 * np.sin((yy * 0.08 + 0.7 * np.sin(xx * 0.025)) * 2 * np.pi)
    base = np.array([0.42, 0.27, 0.16])
    shade = 0.72 + 0.35 * grain + 0.18 * grain2 + 0.06 * wave
    img = base[None, None, :] * shade[:, :, None]
    img *= grime(w, h, 603, 0.25, True)
    save_rgb(add_grain(np.clip(img, 0, 1), 604, 0.018), "wood_table.png")
    save_rgb(np.asarray(normal_from_height(grain * 0.6 + grain2 * 0.4, 1.6)) / 255.0, "wood_table_n.png")


def make_wood_cabinet():
    w = h = 512
    grain = periodic_noise(w, h, 611, 0.30, 0.02)
    grain2 = periodic_noise(w, h, 612, 0.05, 0.01)
    base = np.array([0.58, 0.57, 0.46])
    shade = 0.88 + 0.14 * grain + 0.08 * grain2
    img = base[None, None, :] * shade[:, :, None]
    img *= grime(w, h, 613, 0.25, True)
    save_rgb(add_grain(np.clip(img, 0, 1), 614, 0.015), "wood_cabinet.png")


def make_metal():
    w = h = 256
    yy, xx = np.mgrid[0:h, 0:w]
    streak = periodic_noise(w, h, 701, 0.25, 0.008)
    fine = periodic_noise(w, h, 702, 0.5, 0.04)
    val = 0.58 + 0.12 * streak + 0.05 * fine
    img = np.stack([val * 0.94, val * 0.95, val * 0.97], axis=2)
    save_rgb(add_grain(np.clip(img, 0, 1), 703, 0.015), "metal.png")
    save_rgb(np.asarray(normal_from_height(streak, 1.2)) / 255.0, "metal_n.png")


def main():
    make_wall_living()
    make_wall_hall()
    make_wood_panel()
    make_floor_wood()
    make_tiles("tile_floor", 4, 5, (0.62, 0.62, 0.55), 0.07, 801)
    make_tiles("tile_wall", 6, 4, (0.68, 0.67, 0.59), 0.06, 811)
    make_ceiling()
    make_concrete()
    make_fabric("fabric_cream", (0.64, 0.59, 0.48), 901)
    make_fabric("fabric_rust", (0.50, 0.25, 0.15), 911)
    make_fabric("fabric_plaid", (0.25, 0.29, 0.27), 921, plaid=True, stripe_color=(0.43, 0.17, 0.12), scale=1.3)
    make_wood_table()
    make_wood_cabinet()
    make_metal()
    print("surface textures done:", len(list(OUT.glob('*.png'))), "files")


if __name__ == "__main__":
    main()
