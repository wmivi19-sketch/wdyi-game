"""Paint the playable ground strips from room lighting and hand-set material profiles."""

from pathlib import Path
from random import Random

import numpy as np
from PIL import Image, ImageColor, ImageDraw, ImageFilter


ASSETS = Path(__file__).resolve().parents[1] / "assets/descent"
OUTPUT = ASSETS / "ground"
WALK_Y = 288
STRIP_TOP = 224
BOTTOM = 360

# Material, base color, vanishing point, rear edge of the new surface.
ROOMS = {
    "01": ("marble", "#658691", 0.50, 252),
    "02": ("marble", "#7a7468", 0.50, ((0, 308), (0.09, 282), (0.20, 249), (0.80, 249), (0.91, 282), (1, 308))),
    "03": ("marble", "#75867c", 0.50, 268),
    "04": ("tile", "#909697", 0.47, ((0, 253), (0.20, 252), (0.46, 240), (0.75, 238), (1, 244))),
    "05": ("cobbles", "#304c51", 0.49, 244),
    "06": ("wood", "#523321", 0.52, 276),
    "07": ("wood", "#60402c", 0.60, 283),
    "08": ("tile", "#2b534c", 0.43, 278),
    "09": ("slate", "#54443e", 0.51, 247),
    "10": ("sand", "#986343", 0.50, 283),
    "11": ("slate", "#553646", 0.52, 245),
    "12": ("tile", "#644952", 0.50, ((0, 326), (0.12, 320), (0.23, 310), (0.34, 265),
                                       (0.66, 265), (0.77, 310), (0.88, 320), (1, 326))),
    "B1": ("bridge", "#c9bf9b", 0.50, 284),
    "B2": ("obsidian", "#2e232b", 0.50, 251),
    "E1": ("marble", "#559082", 0.50, 249),
    "E2": ("wood", "#4e3029", 0.49, 252),
    "01_02": ("marble", "#637682", 0.50, 258),
    "02_03": ("marble", "#66717b", 0.50, 258),
    "03_04": ("marble", "#6b7880", 0.50, 258),
    "05_06": ("cobbles", "#485450", 0.45, 252),
    "06_07": ("wood", "#583b2a", 0.50, 255),
    "07_08": ("tile", "#29454c", 0.50, 255),
    "09_10": ("slate", "#51343a", 0.50, 255),
    "10_11": ("slate", "#552e3d", 0.50, 255),
    "11_12": ("slate", "#483244", 0.50, 255),
}


def ramp(value):
    value = np.clip(value, 0, 1)
    return value * value * (3 - 2 * value)


def source_strip(key):
    if "_" in key:
        with Image.open(ASSETS / "passages" / f"{key}.png") as source:
            return source.convert("RGBA").crop((0, STRIP_TOP, source.width, BOTTOM)), 0, source.width
    detail = {"06": "theatre_floor.png", "08": "clinic_floor.png"}.get(key)
    filename = ASSETS / "details" / detail if detail else ASSETS / "parallax" / key / "far.png"
    with Image.open(filename) as source:
        width = 840 if key[0] in "BE" else 640
        offset = 80 - (30 if key == "B1" else 0)
        return source.convert("RGBA").crop((0, offset + STRIP_TOP, source.width, offset + BOTTOM)), 192, width


def masonry(draw, width, center, kind, rng):
    # Project staggered courses from the rear of the room toward the camera.
    joints = (0, 8, 18, 30, 45, 64, 87, 115, 149)
    span = {"marble": 78, "tile": 52, "cobbles": 32, "slate": 61, "obsidian": 110}[kind]
    contrast = {"marble": 19, "tile": 24, "cobbles": 34, "slate": 25, "obsidian": 18}[kind]
    for course, (y, end) in enumerate(zip(joints, joints[1:])):
        span_back = span * (0.43 + y * 0.0064)
        span_front = span * (0.43 + end * 0.0064)
        for index in range(-int(width / span_back) - 2, int(width / span_back) + 2):
            step = index + (course % 2) * 0.52
            a, b = (round(center + n * span_back) for n in (step, step + 1))
            c, d = (round(center + n * span_front) for n in (step, step + 1))
            if max(b, d) < 0 or min(a, c) > width:
                continue
            shade = rng.randrange(-11, 12)
            r = 2 if kind in ("cobbles", "slate") else 1
            draw.polygon([(a + r, y + 1), (b - r, y + 1), (d - r, end - 1),
                          (c + r, end - 1)], fill=128 + shade)
            draw.line([(a + r + 1, y + 2), (b - r - 1, y + 2)], fill=128 + shade + contrast // 3)
            draw.line([(a + r, y + 2), (c + r, end - 1)], fill=128 + shade + contrast // 4)
            draw.line([(c + r, end - 1), (d - r, end - 1)], fill=128 + shade - contrast // 2)
            if kind in ("marble", "slate") and rng.random() < 0.43:
                x = rng.randrange(a + r, max(a + r + 1, b - 4))
                draw.line([(x, y + 3), (x + 5, y + 6), (x + 9, min(end - 2, y + 9))],
                          fill=128 + shade + (6 if kind == "marble" else -10))


def timber(draw, width, height, center, rng):
    for x in range(-width, width * 2, 36):
        a = round(center + (x - center) * 0.44)
        b = round(center + (x + 36 - center) * 0.44)
        if max(b, x + 36) < 0 or min(a, x) > width:
            continue
        shade = rng.randrange(111, 142)
        draw.polygon([(a, 0), (b, 0), (x + 36, height), (x, height)], fill=shade)
        draw.line([(a, 0), (x, height)], fill=shade - 31)
        draw.line([(a + 1, 0), (x + 1, height)], fill=shade + 14)
        joint = rng.randrange(38, height - 10)
        jx = round(a + (x - a) * joint / height)
        draw.line([(jx, joint), (jx + (b - a) + round(20 * joint / height), joint)], fill=shade - 22)
        draw.point((jx + 4, joint + 3), fill=shade - 26)
        for _ in range(29):
            y = rng.randrange(height)
            end = y + rng.randrange(3, 21)
            across = rng.randrange(3, max(4, b - a - 2))
            start_x = a + (x - a) * y / height + across
            end_x = a + (x - a) * end / height + across
            draw.line([(round(start_x), y), (round(end_x), end)], fill=shade + rng.randrange(-12, 15))


def bridge(draw, width, rng):
    foot = WALK_Y - STRIP_TOP
    for start, end, value in ((foot - 5, foot + 3, 153), (foot + 4, foot + 7, 129),
                              (foot + 8, foot + 11, 87), (foot + 12, foot + 16, 118),
                              (foot + 17, foot + 28, 104), (foot + 29, foot + 36, 92)):
        draw.rectangle((0, start, width, end), fill=value)
    for x in range(0, width, 39):
        shift = rng.randrange(-6, 7)
        draw.polygon([(x, foot - 5), (x + 34, foot - 5), (x + 37, foot + 5),
                      (x + 2, foot + 5)], fill=150 + shift)
        draw.line([(x + 2, foot + 1), (x + 33, foot + 1)], fill=170 + shift)
        draw.line([(x + 5, foot + 18), (x + 7, foot + 28)], fill=83 + shift)


def surface(key, config, seed):
    material, base, vanishing, edge = config
    original, left, room_width = source_strip(key)
    width, height = original.size
    xx, yy = np.meshgrid(np.arange(width), np.arange(height) + STRIP_TOP)
    rng = Random(seed)
    noise = np.random.default_rng(seed)
    pattern = Image.new("L", original.size, 94 if material == "cobbles" else 107)
    pen = ImageDraw.Draw(pattern)
    if material == "wood":
        timber(pen, width, height, left + room_width * vanishing, rng)
    elif material == "sand":
        drift = (np.sin(xx * 0.045 + yy * 0.24 + np.sin(xx * 0.021)) *
                 np.sin(xx * 0.015 - yy * 0.17))
        pattern = Image.fromarray(np.uint8(126 + np.round(drift * 9)))
        pen = ImageDraw.Draw(pattern)
    elif material == "bridge":
        bridge(pen, width, rng)
    else:
        masonry(pen, width, left + room_width * vanishing, material, rng)
    for _ in range(width * height // (33 if material == "sand" else 104)):
        x, y = rng.randrange(width), rng.randrange(height)
        shade = pattern.getpixel((x, y)) + rng.choice((-14, -7, 5, 12))
        pen.line((x, y, x + rng.randrange(1, 5 if material == "sand" else 3), y), fill=shade)

    # Keep broad colored light and reflections from the painting. The new material
    # supplies the tile joints, grain and chips at the scale of the character.
    source_rgb = original.convert("RGB")
    light_radius = 28 if key == "04" else 10
    bounced_light = np.asarray(source_rgb.filter(ImageFilter.GaussianBlur(light_radius)), dtype=float)
    rgb = np.array(ImageColor.getrgb(base), dtype=float)
    weight = 0.66 if material != "bridge" else 0.37
    pigment = rgb * (1 - weight) + bounced_light * weight
    weather = np.sin(xx * 0.045 + np.sin(yy * 0.071)) * np.sin(yy * 0.12 - xx * 0.028)
    vignette = -ramp((yy - WALK_Y - 18) / 62) * (19 if material != "bridge" else 3)
    shade = np.asarray(pattern, dtype=float) - 128 + weather * 5 + vignette
    shade += noise.integers(-3, 4, size=xx.shape)
    paint = np.clip(pigment + shade[:, :, None], 0, 255)
    if isinstance(edge, tuple):
        knots, depth = zip(*edge)
        edge = np.interp((xx - left) / room_width, knots, depth)
    opacity = ramp((yy - edge) / (5 if material == "bridge" else 13))
    if material == "bridge":
        # Keep the illustrated arch beneath the new deck and dressed fascia.
        opacity *= 1 - ramp((yy - WALK_Y - 24) / 11)
    elif key == "10":
        # Let irregular banks of sand reach the gates while the shadows remain under the stonework.
        opacity = ramp((yy - edge + 3.5 * np.sin(xx * 0.126) + 2 * np.sin(xx * 0.25)) / 16)
    if key == "04":
        # The scene restores the cut-out stonework over this independent tile layer.
        output = Image.fromarray(np.uint8(np.rint(paint))).convert("RGBA")
        output.putalpha(Image.fromarray(np.uint8(np.rint(opacity * 255))))
    else:
        composite = np.asarray(source_rgb) * (1 - opacity[:, :, None]) + paint * opacity[:, :, None]
        output = Image.fromarray(np.uint8(np.rint(composite))).convert("RGBA")
        output.putalpha(original.getchannel("A"))
    output.save(OUTPUT / f"{key}.png", optimize=True)


def deck_tiles(key, width, top_depth, face_depth, color, seed):
    rng = Random(seed)
    base = ImageColor.getrgb(color)
    image = Image.new("RGB", (width, top_depth + face_depth))
    pen = ImageDraw.Draw(image)
    for y in range(image.height):
        if y < top_depth:
            course = 6 + (y * 18 // top_depth)
        else:
            depth = y - top_depth
            course = 43 if depth < 2 else (-27 if depth < 6 else -10 - depth // 2)
        for x in range(width):
            light = round(9 * np.sin(x / 78) + 6 * np.cos(x / 33))
            flow = round(np.sin(x / 7.5 + y / 5.0) * np.sin(x / 21 + y / 12) * 4)
            tone = course + light + flow + rng.randrange(-5, 6)
            warm = round(14 * np.exp(-((x - width * 0.21) / (width * 0.30)) ** 2))
            pen.point((x, y), tuple(max(0, min(255, c + tone + tint))
                                    for c, tint in zip(base, (warm, warm // 2, -warm // 3))))
    x = 11
    while x < width - 5:
        y = top_depth
        shade = tuple(max(0, c - 42) for c in base)
        pen.line([(x + 3, 0), (x, y - 1), (x - 1, y + 5)], fill=shade)
        for row in range(y + 10, image.height - 1, 12):
            start = x + (row // 12 % 2) * 12
            pen.line((start, row, start - 1, min(row + 11, image.height - 1)), fill=shade)
        x += rng.randrange(25, 42)
    for y in range(top_depth + 10, image.height - 1, 12):
        pen.line((0, y, width, y), fill=tuple(max(0, c - 28 - (y - top_depth) // 2) for c in base))
    for _ in range(width * face_depth // 35):
        x, y = rng.randrange(width - 5), rng.randrange(image.height - 1)
        tone = rng.randrange(-11, 13)
        color = tuple(max(0, min(255, c + tone)) for c in image.getpixel((x, y)))
        pen.line((x, y, x + rng.randrange(1, 6), y + rng.randrange(0, 2)), fill=color)
    image.save(OUTPUT / f"{key}.png", optimize=True)


def balcony_well():
    # Extend a distant wall under the balcony, replacing the painted floor at the foot
    # of the original doorway. The deck and its piers are rendered in front of this strip.
    top = 596
    with Image.open(ASSETS / "details/shaft_upper.png") as shaft:
        wall = shaft.convert("RGB").crop((192, 450, 832, 450 + 720 - top))
    x, y = np.meshgrid(np.arange(640), np.arange(wall.height))
    gray = np.asarray(wall.convert("L"), dtype=float)
    edge_light = (np.exp(-((x - 103) / 135) ** 2) * 16 +
                  np.exp(-((x - 556) / 110) ** 2) * 12) * (1 - y / 162)
    pigment = np.array((11, 22, 33)) + gray[:, :, None] * np.array((0.27, 0.42, 0.54))
    pigment += edge_light[:, :, None] * np.array((0.85, 1, 1.1))
    image = Image.fromarray(np.round(pigment).astype(np.uint8)).convert("RGBA")
    image.putalpha(Image.fromarray(np.uint8(255 * ramp((y + 1) / 12))))
    image.save(OUTPUT / "S4_well.png", optimize=True)


def sword_ledge():
    rng = Random(831)
    width, height, foot = 464, 90, 18
    image = Image.new("RGBA", (width, height))
    pen = ImageDraw.Draw(image)
    ceiling = [(0, foot), (11, 13), (18, 8), (43, 3), (106, 4), (119, 1),
               (204, 1), (237, 3), (261, 0), (391, 2), (411, 6), (443, 8),
               (450, 14), (width - 1, foot)]
    outline = ceiling + [(width - 4, 25), (width - 13, 31), (width - 16, 43),
                         (width - 28, 51), (width - 51, 61), (width - 56, 76),
                         (width - 101, 81), (width - 128, height - 1),
                         (101, height - 1), (83, 80), (56, 75), (46, 63), (22, 52), (20, 42), (5, 35)]
    pen.polygon(outline, fill="#472532")
    x = 0
    while x < width:
        next_x = min(width, x + rng.randrange(12, 34))
        y = rng.randrange(26, 49)
        tilt = round((width * 0.5 - x) * rng.uniform(0.05, 0.19))
        heel = x + tilt + rng.randrange(-7, 10)
        crack = [(x, foot), (x + tilt // 2 - 4, 23), (x + tilt, y + 6),
                 (heel, height - 17), (heel + 12, height)]
        color = rng.randrange(-11, 12) + round(11 * np.exp(-((x - 270) / 140) ** 2))
        shade = tuple(c + color for c in (137, 57, 49))
        facet = tuple(c + color for c in (104, 42, 43))
        shadow = tuple(c + color // 2 for c in (69, 32, 40))
        pen.polygon(crack[:3] + [(next_x + tilt - 3, y), (next_x, foot - 1)], fill=shade)
        pen.polygon(crack[2:] + [(next_x + tilt + 3, height), (next_x + tilt + 2, y + 4)], fill=shadow)
        pen.polygon([crack[1], (next_x - 5, foot), (next_x + tilt - 7, y - 2), crack[2]], fill=facet)
        pen.line(crack, fill="#362031", width=2)
        pen.line([(x + tilt + 2, y + 6), (next_x + tilt - 3, y + 1)], fill="#a64d46")
        pen.line([(x + tilt // 2 - 2, 24), (x + tilt + 2, y + 4)], fill="#bb6150")
        x = next_x
    pen.polygon(ceiling, fill="#b95d48")
    for y in (4, 10, 17):
        x = rng.randrange(-8, 4)
        while x < width - 5:
            end = x + rng.randrange(12, 31)
            value = rng.randrange(-13, 15) + (8 if 160 < x < 340 else 0)
            tone = tuple(c + value for c in (195, 92, 68))
            pen.polygon([(x + 2, y - 3), (end - 1, y - 3), (end + 2, y + 2), (x, y + 2)], fill=tone)
            pen.line([(x, y + 2), (x + 2, y - 3)], fill="#65313a")
            pen.line([(x + 1, y + 3), (end, y + 3)], fill="#864435")
            pen.line([(x + 4, y - 2), (end - 3, y - 2)], fill="#dc8b64")
            x = end
    for _ in range(2280):
        x, y = rng.randrange(width - 4), rng.randrange(height - 1)
        color = image.getpixel((x, y))
        if color[3] == 0:
            continue
        value = rng.randrange(-15, 18)
        shade = tuple(max(0, min(255, channel + value)) for channel in color[:3])
        pen.line((x, y, x + rng.randrange(0, 4), y + rng.randrange(0, 2)), fill=shade)
    # Keep the first blade of rock legible against the black edge of the cavern.
    pen.line(ceiling, fill="#d07b56")
    mask = Image.new("L", image.size)
    ImageDraw.Draw(mask).polygon(outline, fill=255)
    image.putalpha(mask)
    image.save(OUTPUT / "E3.png", optimize=True)


if __name__ == "__main__":
    OUTPUT.mkdir(exist_ok=True)
    for index, (key, profile) in enumerate(ROOMS.items()):
        surface(key, profile, 1721 + index)
    deck_tiles("S3", 160, 6, 48, "#685952", 702)
    deck_tiles("S4", 480, 14, 32, "#778792", 803)
    balcony_well()
    sword_ledge()
