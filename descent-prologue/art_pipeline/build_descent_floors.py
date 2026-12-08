"""Repaint the theatre apron, clinic floor and individual Descent ledges."""

from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageColor, ImageDraw

from build_descent_parallax import BLEED


ASSETS = Path(__file__).resolve().parents[1] / "assets/descent"
DETAILS = ASSETS / "details"


def tone(color, offset):
    return tuple(max(0, min(255, channel + offset)) for channel in color)


def theatre_floor():
    back = Image.open(ASSETS / "parallax/06/far.png").convert("RGB")
    width, height = back.size
    top = BLEED[1] + 270
    planks = Image.new("RGB", (width, height - top), "#3e2823")
    draw = ImageDraw.Draw(planks)
    rng = Random(101)
    section = back.crop((0, BLEED[1] + 205, width, BLEED[1] + 250))
    # Use the existing stage as the lighting reference for the floor in front of it.
    light = section.convert("L").resize((32, 1), Image.Resampling.LANCZOS)
    light = light.resize((width, 1), Image.Resampling.BILINEAR)
    center = width * 0.51
    depth = planks.height
    for x in range(-width, width * 2, 64):
        end = x + rng.randrange(-8, 9)
        start = round(center + (end - center) * 0.30)
        warmth = light.getpixel((max(0, min(width - 1, (start + end) // 2)), 0))
        color = tone((68, 44, 34), round((warmth - 65) * 0.42) + rng.randrange(-7, 8))
        draw.polygon([(start, 0), (start + 24, 0), (end + 75, depth - 1), (end, depth - 1)], fill=color)
        draw.line([(start, 0), (end, depth - 1)], fill=tone(color, -23), width=2)
        draw.line([(start + 2, 0), (end + 3, depth - 1)], fill=tone(color, 15))
        joint = rng.randrange(12, depth - 14)
        joint_x = start + (end - start) * joint // (depth - 1)
        draw.line([(joint_x, joint), (joint_x + 23 + joint * 40 // depth, joint)], fill=tone(color, -22))
        for _ in range(25):
            y = rng.randrange(depth - 4)
            grain_offset = rng.randrange(4, 21)
            gx = start + (end - start) * y // (depth - 1) + grain_offset
            gy = min(depth - 1, y + rng.randrange(2, 15))
            gx_end = gx + (end - start + grain_offset * 2) * (gy - y) // (depth - 1)
            draw.line([(gx, y), (gx_end, gy)], fill=tone(color, rng.randrange(-12, 15)))
    x = np.arange(width)[None, :]
    y = np.arange(depth)[:, None]
    spill = np.exp(-((x - width * 0.45 + y * 0.58) / (58 + y * 0.28)) ** 2 - y / 78)
    # Break the amber reflection at the same scale as the painted stage highlights.
    flicker = rng.choices((0.78, 0.88, 1.0, 1.12), k=width * depth)
    spill *= np.array(flicker).reshape(depth, width)
    pixels = np.asarray(planks, dtype=float) + spill[:, :, None] * np.array([59, 30, 9])
    planks = Image.fromarray(np.clip(pixels, 0, 255).astype(np.uint8))
    fade = Image.new("L", (1, depth))
    fade.putdata([round(255 * min(1, y / 13)) for y in range(depth)])
    back.paste(planks, (0, top), fade.resize(planks.size))
    back.save(DETAILS / "theatre_floor.png", optimize=True)


def clinic_floor():
    back = Image.open(DETAILS / "clinic.png").convert("RGB")
    start, skirting, pavement = [BLEED[1] + y for y in (225, 279, 309)]
    width, height = back.size
    wall = back.crop((0, start, width, pavement))
    tiles = back.crop((0, pavement, width, height))
    back.paste(wall.resize((width, skirting - start), Image.Resampling.LANCZOS), (0, start))
    back.paste(tiles.resize((width, height - skirting), Image.Resampling.LANCZOS), (0, skirting))
    back.save(DETAILS / "clinic_floor.png", optimize=True)


LEDGE_PALETTES = (
    ("#bec2b3", "#788e90", "#425860"),  # Carved marble.
    ("#9d937e", "#57666b", "#303d44"),  # Rain-worn street stone.
    ("#c28348", "#82532d", "#463025"),  # Theatre and workshop timber.
    ("#aa8068", "#654a49", "#332932"),  # Iron and worn underworld stone.
)


def ledges():
    width, height = 144, 16
    sheet = Image.new("RGBA", (width, height * len(LEDGE_PALETTES)))
    for material, palette in enumerate(LEDGE_PALETTES):
        light, face, shadow = map(ImageColor.getrgb, palette)
        rng = Random(301 + material)
        image = Image.new("RGBA", (width, height))
        draw = ImageDraw.Draw(image)
        draw.polygon([(0, 0), (143, 0), (143, 10), (140, 14), (6, 15), (0, 12)], fill=shadow)
        draw.polygon([(0, 1), (143, 1), (143, 5), (140, 8), (3, 8), (0, 6)], fill=face)
        for x in range(1, width - 2):
            shift = rng.randrange(-9, 10)
            draw.point((x, 0), fill=tone(light, shift - 8))
            draw.point((x, 1), fill=tone(light, shift))
            draw.point((x, 2), fill=tone(light, shift - 21))
            draw.point((x, 7), fill=tone(shadow, shift - 3))
            draw.point((x, 9), fill=tone(face, shift - 8))
            draw.point((x, 12), fill=tone(shadow, shift + 5))
        for x in (25, 59, 101, 129):
            if material == 2:
                draw.rectangle((x, 8, x + 2, 12), fill=tone(shadow, -8))
                draw.point((x + 1, 9), fill=light)
            else:
                draw.line([(x + 1, 0), (x, 5), (x + 1, 7)], fill=shadow)
                draw.line([(x + 2, 2), (x + 1, 5), (x + 2, 6)], fill=tone(face, 21))
        for _ in range(60):
            x, y = rng.randrange(5, width - 9), rng.randrange(3, 14)
            size = rng.randrange(1, 7 if material == 2 else 4)
            base = image.getpixel((x, y))[:3]
            draw.line([(x, y), (x + size, y)], fill=tone(base, rng.randrange(-14, 15)))
        for x in (2, width - 5):
            draw.rectangle((x, 5, x + 2, 11), fill=tone(face, -11))
            draw.point((x + 1, 6), fill=light)
        sheet.alpha_composite(image, (0, material * height))
    sheet.save(DETAILS / "ledge_faces.png", optimize=True)


def balcony_deck():
    width, height = 480, 32
    deck = Image.new("RGB", (width, height))
    draw = ImageDraw.Draw(deck)
    rng = Random(415)
    courses = [(0, 2, (176, 181, 171)), (3, 8, (117, 137, 146)), (9, 10, (62, 82, 99)),
               (11, 25, (84, 104, 121)), (26, 28, (65, 85, 102)), (29, 31, (41, 61, 80))]
    for top, bottom, color in courses:
        for x in range(width):
            warm = max(0, 1 - abs(x - 88) / 145)
            cool = max(0, 1 - abs(x - 365) / 170)
            grain = rng.randrange(-4, 5)
            glaze = (round(27 * warm - 15 * cool), round(17 * warm - 12 * cool), round(2 * warm - 4 * cool))
            pixel = tone(tuple(channel + amount for channel, amount in zip(color, glaze)), grain)
            draw.line((x, top, x, bottom), fill=pixel)
    x = 11
    while x < width - 8:
        color = deck.getpixel((x, 15))
        draw.line([(x + 1, 0), (x, 6), (x - 1, 24)], fill=tone(color, -29))
        draw.line([(x + 1, 12), (x, 23)], fill=tone(color, 17))
        x += rng.randrange(35, 61)
    for _ in range(235):
        x, y = rng.randrange(width - 6), rng.randrange(11, 25)
        color = deck.getpixel((x, y))
        length = rng.randrange(2, 7)
        draw.line([(x, y), (x + length, y + rng.randrange(0, 2))], fill=tone(color, rng.randrange(-11, 14)))
    deck.save(DETAILS / "balcony_deck.png", optimize=True)


if __name__ == "__main__":
    theatre_floor()
    clinic_floor()
    ledges()
    balcony_deck()
