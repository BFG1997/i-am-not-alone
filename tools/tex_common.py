"""Shared helpers for the procedural texture generators."""
from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parent.parent
OUT = ROOT / "assets" / "textures"
OUT.mkdir(parents=True, exist_ok=True)

FONT_OSWALD = str(ROOT / "assets" / "fonts" / "Oswald.ttf")
FONT_CAVEAT = str(ROOT / "assets" / "fonts" / "Caveat.ttf")
FONT_PIXEL = str(ROOT / "assets" / "fonts" / "PressStart2P.ttf")


def font(path: str, size: int, weight: int | None = None) -> ImageFont.FreeTypeFont:
    f = ImageFont.truetype(path, size)
    if weight is not None:
        try:
            f.set_variation_by_axes([weight])
        except Exception:
            pass
    return f


def periodic_noise(w: int, h: int, seed: int, sigma_x: float, sigma_y: float | None = None) -> np.ndarray:
    """Tileable smooth noise, 0..1."""
    if sigma_y is None:
        sigma_y = sigma_x
    rng = np.random.default_rng(seed)
    white = rng.normal(size=(h, w))
    spec = np.fft.fft2(white)
    fy = np.fft.fftfreq(h)[:, None]
    fx = np.fft.fftfreq(w)[None, :]
    filt = np.exp(-((fx / max(sigma_x, 1e-5)) ** 2 + (fy / max(sigma_y, 1e-5)) ** 2) * 0.5)
    out = np.real(np.fft.ifft2(spec * filt))
    out -= out.min()
    mx = out.max()
    return out / mx if mx > 0 else out


def fbm(w: int, h: int, seed: int, base_sigma: float, octaves: int = 4, stretch: float = 1.0) -> np.ndarray:
    total = np.zeros((h, w))
    amp, norm = 1.0, 0.0
    for o in range(octaves):
        s = base_sigma * (2 ** o)
        total += amp * periodic_noise(w, h, seed + o * 101, s / stretch, s)
        norm += amp
        amp *= 0.5
    return total / norm


def to_img(arr: np.ndarray) -> Image.Image:
    a = np.clip(arr, 0.0, 1.0)
    if a.ndim == 2:
        a = np.repeat(a[:, :, None], 3, axis=2)
    return Image.fromarray((a * 255.0 + 0.5).astype(np.uint8), "RGB")


def normal_from_height(height: np.ndarray, strength: float = 2.0) -> Image.Image:
    """Tileable tangent-space normal map from a 0..1 height field."""
    dx = (np.roll(height, -1, axis=1) - np.roll(height, 1, axis=1)) * strength
    dy = (np.roll(height, -1, axis=0) - np.roll(height, 1, axis=0)) * strength
    nx, ny, nz = -dx, dy, np.ones_like(height)
    ln = np.sqrt(nx * nx + ny * ny + nz * nz)
    out = np.stack([(nx / ln) * 0.5 + 0.5, (ny / ln) * 0.5 + 0.5, (nz / ln) * 0.5 + 0.5], axis=2)
    return to_img(out)


def save_rgb(arr: np.ndarray, name: str) -> None:
    to_img(arr).save(OUT / name)


def grime(w: int, h: int, seed: int, amount: float = 0.35, brown: bool = True) -> np.ndarray:
    """RGB multiplier array with damp stains and yellowing."""
    n = fbm(w, h, seed, 0.012, 4)
    n2 = fbm(w, h, seed + 77, 0.05, 3)
    stain = np.clip((n - 0.52) * 3.0, 0.0, 1.0) * amount
    speck = (n2 - 0.5) * 0.10
    mult = np.ones((h, w, 3))
    mult[:, :, 0] -= stain * (0.20 if brown else 0.10)
    mult[:, :, 1] -= stain * (0.30 if brown else 0.12)
    mult[:, :, 2] -= stain * (0.42 if brown else 0.24)
    mult += speck[:, :, None]
    return mult


def add_grain(arr: np.ndarray, seed: int, amount: float = 0.025) -> np.ndarray:
    rng = np.random.default_rng(seed)
    return np.clip(arr + rng.normal(0.0, amount, arr.shape[:2])[:, :, None], 0, 1)


def paper_base(w: int, h: int, seed: int, color=(228, 219, 197)) -> Image.Image:
    n = fbm(w, h, seed, 0.018, 4, stretch=2.0)
    stain = np.clip((fbm(w, h, seed + 9, 0.03, 3) - 0.55) * 3.2, 0, 1)
    base = np.zeros((h, w, 3))
    for i, c in enumerate(color):
        base[:, :, i] = c / 255.0
    base *= (0.92 + 0.13 * n)[:, :, None]
    base[:, :, 0] -= stain * 0.10
    base[:, :, 1] -= stain * 0.16
    base[:, :, 2] -= stain * 0.24
    return to_img(base)


def text_center(draw: ImageDraw.ImageDraw, xy, text: str, fnt, fill, spacing: int = 4, stroke_width: int = 0, stroke_fill=None, anchor="mm"):
    """Draw letter-spaced text centred on xy."""
    total = sum(draw.textlength(ch, font=fnt) for ch in text) + spacing * max(0, len(text) - 1)
    x = xy[0] - total / 2
    for ch in text:
        draw.text((x, xy[1]), ch, font=fnt, fill=fill, anchor="lm", stroke_width=stroke_width, stroke_fill=stroke_fill)
        x += draw.textlength(ch, font=fnt) + spacing


def text_width(draw: ImageDraw.ImageDraw, text: str, fnt, spacing: int = 4) -> float:
    return sum(draw.textlength(ch, font=fnt) for ch in text) + spacing * max(0, len(text) - 1)


def wrap_text(draw, text, fnt, max_width, spacing=0):
    words = text.split()
    lines, cur = [], ""
    for w in words:
        test = (cur + " " + w).strip()
        width = sum(draw.textlength(ch, font=fnt) for ch in test) + spacing * max(0, len(test) - 1)
        if width > max_width and cur:
            lines.append(cur)
            cur = w
        else:
            cur = test
    if cur:
        lines.append(cur)
    return lines


def draw_spaced(draw, xy, text, fnt, fill, spacing=0, anchor="la"):
    """Draw spaced text; anchor supports l/m/r horizontally and a/m/b vertically."""
    widths = [draw.textlength(ch, font=fnt) for ch in text]
    total = sum(widths) + spacing * max(0, len(text) - 1)
    x = xy[0]
    if anchor[0] == "m":
        x -= total / 2
    elif anchor[0] == "r":
        x -= total
    y = xy[1]
    va = "l" + anchor[1] if len(anchor) > 1 and anchor[1] in "mbt" else "la"
    # vertical anchor handled per character using anchor param
    for ch, w in zip(text, widths):
        draw.text((x, y), ch, font=fnt, fill=fill, anchor=va)
        x += w + spacing
    return total


def film_photo(img: Image.Image, seed: int = 0, sepia: float = 0.65, grain: float = 0.07) -> Image.Image:
    """Make a drawn picture look like an old washed-out photograph."""
    arr = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    lum = arr[:, :, 0] * 0.3 + arr[:, :, 1] * 0.59 + arr[:, :, 2] * 0.11
    sep = np.stack([lum * 1.08 + 0.03, lum * 0.95 + 0.015, lum * 0.78], axis=2)
    arr = arr * (1 - sepia) + sep * sepia
    rng = np.random.default_rng(seed)
    arr += rng.normal(0, grain, arr.shape[:1] + arr.shape[1:2])[:, :, None]
    h, w = arr.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    vig = 1.0 - 0.38 * (((xx - w / 2) / (w / 2)) ** 2 + ((yy - h / 2) / (h / 2)) ** 2)
    arr *= np.clip(vig, 0, 1)[:, :, None]
    return to_img(arr)
