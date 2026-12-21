#!/usr/bin/env python3
"""Draws the bundled wallpapers, one file per resolution because dithering cannot be scaled.

Each one is a brightness map from 0 to 1, drawn with the colors of a palette in two styles: pixels and dots.
"""
from pathlib import Path

import numpy as np
from PIL import Image

DOT = 2
SIZES = [(1920, 1080), (2560, 1440)]
OUTPUT = Path(__file__).parent.parent / "config/hypr/wallpapers"
NIGHT = ["#08090b", "#0b1a3a", "#0f3aa0", "#2b83ff", "#a8d0ff"]
NEBULA = ["#08090b", "#1a0f2e", "#4a1f8f", "#9b5cff", "#e4ccff"]
EMBER = ["#08090b", "#2a1406", "#8a3d0c", "#ff8a2b", "#ffe2bf"]
GOLD = ["#08090b", "#211a05", "#7a5c0a", "#ffd23b", "#fff1c2"]


def bayer(width, height):
    m = np.array([[0, 2], [3, 1]])
    for _ in range(2):
        m = np.block([[4 * m, 4 * m + 2], [4 * m + 3, 4 * m + 1]])
    return (np.tile(m, (height // 8 + 1, width // 8 + 1))[:height, :width] + 0.5) / 64


def smooth(low, high, v):
    v = np.clip((v - low) / (high - low), 0, 1)
    return v * v * (3 - 2 * v)


def horizon(x, y):
    """A planet at night, with the sun about to rise behind it."""
    distance = np.hypot(x, y - 2.62) - 2.0  # height above the ground
    sun = np.exp(-((x - 0.42) / 0.62) ** 2)
    sky = (0.22 + 0.62 * sun) * np.exp(-np.maximum(distance, 0) / (0.07 + 0.20 * sun))
    rim = (0.35 + 0.65 * sun) * np.exp(-np.maximum(distance, 0) / 0.012)
    ground = 0.30 * sun * np.exp(np.minimum(distance, 0) / 0.05)
    v = np.where(distance > 0, np.maximum(sky, rim), ground)
    return np.where(stars(x, y) & (distance > 0.25), 0.75, v)


def waves(x, y, seed, count=24):
    """Smooth noise from sine waves at random angles and scales, the same at any resolution."""
    rng = np.random.default_rng(seed)
    v = np.zeros_like(x)
    for _ in range(count):
        angle, phase, scale = rng.uniform(0, np.pi), rng.uniform(0, 2 * np.pi), rng.uniform(1.5, 9)
        v += np.sin(scale * (x * np.cos(angle) + y * np.sin(angle)) + phase) / scale
    return v / np.abs(v).max()


def nebula(x, y):
    """A cloud of gas across the sky, brighter at its heart."""
    band = np.exp(-((y + 0.35 * x - 0.1) / 0.75) ** 2)
    cloud = smooth(-0.15, 0.85, waves(x, y, 7) + 0.35 * waves(2.3 * x, 2.3 * y, 8))
    heart = np.exp(-((x + 0.35) ** 2 + (y + 0.05) ** 2) / 0.18)
    v = band * cloud * (0.6 + 0.4 * heart)
    return np.where(stars(x, y, 420) & (v < 0.25), 0.75, v)


def eclipse(x, y):
    """The sun behind the moon: only the corona shows, in streaks."""
    r, angle = np.hypot(x, y), np.arctan2(y, x)
    above = np.maximum(r - 0.42, 0)
    streaks = 1 + 0.45 * np.sin(9 * angle + 1.3) * np.sin(4 * angle + 0.4) + 0.2 * waves(np.cos(angle), np.sin(angle), 3, 8)
    corona = np.exp(-above / (0.16 * streaks)) * 0.85 + np.exp(-above / 0.015) * 0.6
    v = np.where(r > 0.42, np.minimum(corona, 1), 0.02)
    return np.where(stars(x, y) & (r > 0.9), 0.75, v)


def galaxy(x, y):
    """A spiral galaxy seen at an angle: a bulge, two tightly wound arms with dust lanes and clumps, a faint halo."""
    tilt = np.radians(28)
    u = (x - 0.15) * np.cos(tilt) + (y + 0.02) * np.sin(tilt)
    v = (-(x - 0.15) * np.sin(tilt) + (y + 0.02) * np.cos(tilt)) / 0.42
    r, angle = np.hypot(u, v) / 1.7, np.arctan2(v, u)
    phase = 2 * (angle - 4.2 * np.log(r + 0.04))
    arms = (np.cos(phase) * 0.5 + 0.5) ** 3
    lanes = 1 - 0.6 * (np.cos(phase - 0.7) * 0.5 + 0.5) ** 6 * smooth(0.04, 0.12, r)
    clumps = 0.7 + 0.3 * waves(9 * u, 9 * v, 11) + 0.35 * smooth(0.55, 0.9, waves(22 * u, 22 * v, 12)) * arms
    disk = np.exp(-r / 0.3) * (0.22 + 0.78 * arms) * clumps * lanes
    bulge = np.exp(-(r / 0.07) ** 2) + 0.35 * np.exp(-r / 0.06)
    halo = 0.08 * np.exp(-r / 0.7)
    v = np.minimum(0.9 * disk + bulge + halo, 1)
    return np.where(stars(x, y) & (v < 0.2), 0.75, v)


def stars(x, y, count=320):
    """The same stars at any resolution and in any style: each lights the sample nearest to it."""
    rng = np.random.default_rng(4)
    step = x[0, 1] - x[0, 0]
    column = np.rint((rng.uniform(x.min(), x.max(), count) - x[0, 0]) / step).astype(int)
    row = np.rint((rng.uniform(y.min(), y.max(), count) - y[0, 0]) / step).astype(int)
    lit = np.zeros(x.shape, bool)
    lit[np.clip(row, 0, x.shape[0] - 1), np.clip(column, 0, x.shape[1] - 1)] = True
    return lit


def colors_of(palette):
    return np.array([[int(c[i:i + 2], 16) for i in (1, 3, 5)] for c in palette], np.float32)


def pixels(name, brightness, palette):
    """Ordered dithering between the neighboring colors of the palette."""
    colors = colors_of(palette).astype(np.uint8)
    for size in SIZES:
        width, height = size[0] // DOT, size[1] // DOT
        y, x = np.mgrid[0:height, 0:width]
        x, y = (x - width / 2) / (height / 2), (y - height / 2) / (height / 2)
        level = np.clip(brightness(x, y), 0, 1) * (len(palette) - 1)
        index = np.minimum(np.floor(level) + (level % 1 > bayer(width, height)), len(palette) - 1).astype(np.uint8)
        image = Image.fromarray(index, "P")
        image.putpalette(colors.tobytes())
        image.resize(size, Image.Resampling.NEAREST).save(OUTPUT / f"{name}-{size[0]}x{size[1]}.png", optimize=True)


def dots(name, brightness, palette, cell=3, smallest=0.18, largest=1.0, glow=0.58):
    """Halftone: a dot per cell, bigger and lighter where the image is brighter."""
    colors = colors_of(palette)
    background = colors[0]
    for size in SIZES:
        scale = size[1] / 1080
        step = round(cell * scale)  # whole pixels, or the cells beat into lines
        rows, columns = int(size[1] / step) + 2, int(size[0] / step) + 2
        cy, cx = np.mgrid[0:rows, 0:columns].astype(np.float32)
        cy, cx = (cy + 0.5) * step, (cx + 0.5) * step
        level = np.clip(brightness((cx - size[0] / 2) / (size[1] / 2), (cy - size[1] / 2) / (size[1] / 2)), 0, 1)
        level = level ** glow  # a dot covers less than its cell, so it needs more light
        # The same palette and ordered dithering as the pixels, one dot at a time.
        position = level * (len(palette) - 1)
        color = colors[np.minimum(np.floor(position) + (position % 1 > bayer(columns, rows)), len(palette) - 1).astype(int)]
        radius = np.where(level > 0.02, step / 2 * (smallest + (largest - smallest) * np.sqrt(level)), 0)

        y, x = np.mgrid[0:size[1], 0:size[0]].astype(np.float32)
        row, column = np.minimum((y / step).astype(int), rows - 1), np.minimum((x / step).astype(int), columns - 1)
        distance = np.hypot(x + 0.5 - cx[row, column], y + 0.5 - cy[row, column])
        coverage = np.clip(radius[row, column] - distance + 0.5, 0, 1)[..., None]  # antialiased edge
        image = background + (color[row, column] - background) * coverage
        Image.fromarray(image.round().astype(np.uint8)).save(OUTPUT / f"{name}-dots-{size[0]}x{size[1]}.png", optimize=True)


for name, brightness, palette in [("horizon", horizon, NIGHT), ("nebula", nebula, NEBULA), ("eclipse", eclipse, EMBER), ("galaxy", galaxy, GOLD)]:
    pixels(name, brightness, palette)
    dots(name, brightness, palette)
