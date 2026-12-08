"""Build 640px pixel-art scenery for 逐神终焉. Run with Python and Pillow."""
from math import cos, pi, sin, sqrt
from pathlib import Path
from random import Random
from PIL import Image, ImageDraw, ImageFilter, ImageOps

ASSETS = Path(__file__).resolve().parents[1] / "assets" / "descent"
SOURCE = ASSETS / "source"
ROOMS = ASSETS / "rooms"
MODULES = ASSETS / "modules"
FLOOR = 288
# Each realm has a shared shadow-to-light stone ramp and warm / cool accents.
PALETTES = {
    "heaven": "1a2331 2a3647 3b4e62 4a5f73 556b80 657c91 7c8fa3 8d9eac 9eaeb9 aebbc1 bbc7ca cad1d0 d5d9d5 e1e3dc edeff0 f9f7e8 58464b 7d6552 a38052 c9a25e e2c483 f3dba3 95b5c1 b6d4d7",
    "mortal": "100f16 191923 222430 292e39 2f3a43 2f4a50 3b575b 4c6667 597474 729091 92a7a0 bcc8b0 392627 513331 6b4a32 8a4a3b a55e47 976b46 b78147 e0a24a f4c16b fce3a0 44727c 78a6a6",
    "abyss": "0e0d0f 161118 1e1420 281a2b 3a2035 42293d 4f324a 603c52 775366 886b78 a08a98 ccbac3 39191f 5a1a1e 712426 893039 a84146 bf5452 d47b66 eeae91 eed8c4 536039 7fa83c a8c366",
    "bridge": "10131b 181e28 212837 2a3544 374455 455665 536475 657785 798c98 8c9da4 a5b4ba b8c4c7 c8d2d0 dce1dc e8e8db f3ecdc 4f3a46 773d49 b25057 de7273 806b4d c29b5b e2bf7b b6d9dc",
}
STONE = {"heaven": (6, 12), "mortal": (2, 7), "abyss": (1, 6), "bridge": (4, 10)}
METAL = {"heaven": (16, 21), "mortal": (12, 20), "abyss": (12, 18), "bridge": (20, 22)}
MID = {"heaven": 8, "mortal": 4, "abyss": 3, "bridge": 5}
WARM = {"heaven": 20, "mortal": 20, "abyss": 18, "bridge": 22}
COOL = {"heaven": 23, "mortal": 23, "abyss": 22, "bridge": 23}
CASTLE = [Image.open(SOURCE / f"castle-part{i}.png").convert("RGBA") for i in range(1, 4)]
JETREL = Image.open(SOURCE / "jetrel-interior2.png").convert("RGBA")


def rgb(hex_value):
    return tuple(bytes.fromhex(hex_value))


PALETTES = {key: [rgb(color) for color in value.split()] for key, value in PALETTES.items()}


class Art:
    def __init__(self, realm, seed, size=(640, 360), background=None):
        self.realm = realm
        self.palette = PALETTES[realm]
        self.w, self.h = size
        self.image = Image.new("RGBA", size, self.color(background) if background is not None else (0, 0, 0, 0))
        self.draw = ImageDraw.Draw(self.image)
        self.random = Random(seed)

    def color(self, index):
        return self.palette[index] + (255,)

    def box(self, x, y, w, h, color):
        if w > 0 and h > 0:
            self.draw.rectangle((x, y, x + w - 1, y + h - 1), fill=self.color(color))

    def poly(self, points, color):
        self.draw.polygon(points, fill=self.color(color))

    def line(self, points, color, width=1):
        self.draw.line(points, fill=self.color(color), width=width)

    def ellipse(self, bounds, color, outline=None):
        self.draw.ellipse(bounds, fill=self.color(color) if color is not None else None,
                          outline=self.color(outline) if outline is not None else None)

    def gradient(self, x, y, width, height, colors):
        for offset in range(height):
            index = min(len(colors) - 1, offset * len(colors) // height)
            self.box(x, y + offset, width, 1, colors[index])

    def material(self, name, x, y, low, high, size=None):
        image = name.copy()
        if size:
            image = image.resize(size, Image.Resampling.NEAREST)
        lut = [self.color(round(low + (high - low) * value / 255)) for value in range(256)]
        grayscale = ImageOps.grayscale(image)
        rgba = Image.new("RGBA", image.size)
        rgba.putdata([lut[level][:3] + (alpha,) for level, alpha in zip(grayscale.getdata(), image.getchannel("A").getdata())])
        self.image.alpha_composite(rgba, (int(x), int(y)))

    def masonry(self, x, y, w, h, c, brick_width=48, brick_height=16):
        self.box(x, y, w, h, max(0, c - 1))
        for row, top in enumerate(range(y, y + h, brick_height)):
            offset = (row % 2) * brick_width // 2
            for step in range(x - offset, x + w, brick_width):
                left = max(step, x)
                right = min(step + brick_width - 1, x + w)
                height = min(brick_height - 1, y + h - top)
                shade = max(0, c + self.random.choice([-1, 0, 0, 0, 1]))
                self.box(left, top, right - left, height, shade)
                self.box(left + 1, top, right - left - 2, 1, shade + 1)
                for _ in range(2):
                    if right - left > 8 and height > 3:
                        self.box(self.random.randrange(left + 2, right - 4),
                                 top + self.random.randrange(2, height), self.random.randrange(1, 5), 1, max(0, shade - 1))

    def arch_points(self, x, top, w, bottom):
        spring = top + w * 0.55
        points = [(x, bottom), (x, spring)]
        for step in range(21):
            fraction = step / 20
            height = sqrt(max(0, 1 - (fraction - 1) ** 2)) if fraction < 0.5 else sqrt(max(0, 1 - fraction ** 2))
            points.append((round(x + fraction * w), round(spring - w * 0.63 * height)))
        return points + [(x + w, spring), (x + w, bottom)]

    def arch(self, x, top, w, bottom, shade, frame=8, opening=False):
        self.poly(self.arch_points(x, top, w, bottom + 4), max(0, shade - 3))
        self.poly(self.arch_points(x + 1, top + 2, w - 2, bottom + 2), shade + 1)
        self.poly(self.arch_points(x + 3, top + 5, w - 6, bottom), shade)
        inset = self.arch_points(x + frame, top + frame, w - frame * 2, bottom)
        if opening:
            self.draw.polygon(inset, fill=(0, 0, 0, 0))
        else:
            self.poly(inset, max(0, shade - 3))
        points = self.arch_points(x + 3, top + 5, w - 6, bottom)
        for px, py in points[3:-2:2]:
            self.line([(px, py), (px + (x + w // 2 - px) // 12, py + 5)], max(0, shade - 2))

    def column(self, x, top, bottom, width, base=True, dark=0):
        low, high = STONE[self.realm]
        low = max(0, low - dark)
        high = max(1, high - dark)
        shaft = CASTLE[0].crop((488, 128, 505, 155))
        self.box(x + 3, top, width, bottom - top, low)
        self.material(shaft, x + 2, top, low, high, (width - 3, bottom - top))
        for groove in range(x + 5, x + width - 4, 4):
            self.box(groove, top, 1, bottom - top, low + 1)
        if base:
            self.box(x - 2, bottom - 8, width + 4, 8, low)
            self.box(x - 3, bottom - 8, width + 6, 2, high)
            self.box(x - 3, top, width + 6, 5, high)
            self.box(x - 2, top + 5, width + 4, 3, low)

    def grain(self, bounds, count, colors, lengths=(1, 3)):
        x, y, w, h = bounds
        for _ in range(count):
            px = self.random.randrange(x, x + w)
            py = self.random.randrange(y, y + h)
            self.box(px, py, self.random.randint(*lengths), 1, self.random.choice(colors))

    def prop(self, name, x, y, size=None, material=None):
        image = PROPS[name]
        low, high = material or METAL[self.realm]
        self.material(image, x, y, low, high, size or image.size)

    def glow(self, x, y, color, radius, intensity=0.22):
        bounds = (x - radius, y - radius, x + radius, y + radius)
        layer = Image.new("RGBA", self.image.size)
        draw = ImageDraw.Draw(layer)
        for step in range(8, 0, -1):
            half = round(radius * step / 8)
            draw.ellipse((x - half, y - half, x + half, y + half),
                         fill=self.palette[color] + (int(255 * intensity * (1 - step / 9)),))
        self.light(layer)

    def light(self, layer):
        alpha = self.image.getchannel("A")
        self.image.alpha_composite(layer)
        self.image.putalpha(alpha)

    def ray(self, x, y, to, color, width=46, opacity=0.21):
        layer = Image.new("RGBA", self.image.size)
        draw = ImageDraw.Draw(layer)
        dst_x, dst_y = to
        for fraction, alpha in [(1, 0.40), (.73, .60), (.42, 1.0)]:
            tip = int(width * fraction)
            draw.polygon([(x - tip // 4, y), (x + tip // 4, y), (dst_x + tip, dst_y), (dst_x - tip, dst_y)],
                         fill=self.palette[color] + (int(255 * opacity * alpha),))
        self.light(layer)
        for _ in range(36):
            t = self.random.random()
            self.box(int(x + (dst_x - x) * t + self.random.uniform(-width, width) * t * .74),
                     int(y + (dst_y - y) * t), self.random.choice([1, 1, 2]), 1, color)

    def lamp(self, x, y, chain=0, cool=False):
        warm = COOL[self.realm] if cool else WARM[self.realm]
        low, high = METAL[self.realm]
        if chain:
            for top in range(y - chain, y, 18):
                self.prop("chain", x - 2, top, (4, min(y - top, 18)))
        self.glow(x, y + 4, warm, 33, 0.35)
        self.poly([(x - 8, y + 5), (x - 4, y - 2), (x + 4, y - 2), (x + 8, y + 5)], low)
        self.box(x - 6, y + 5, 13, 2, high)
        self.box(x - 3, y + 7, 7, 4, warm)
        self.box(x - 2, y + 9, 5, 1, high)

    def water(self, top, tint, opacity=0.46):
        water = self.image.crop((0, top - (FLOOR - top), self.w, top)).transpose(Image.Transpose.FLIP_TOP_BOTTOM)
        self.box(0, top, self.w, FLOOR - top, tint)
        for row in range(water.height):
            band = water.crop((0, row, self.w, row + 1))
            strength = opacity * (1 - row / water.height * .78) * (.6 if row % 4 == 2 else 1)
            band.putalpha(band.getchannel("A").point(lambda value: int(value * strength)))
            self.image.alpha_composite(band, ([-2, 0, 1, 0, 2][row % 5], top + row))
        self.grain((0, top + 2, self.w, FLOOR - top - 2), 140, [tint, tint + 1, tint + 1], (2, 16))

    def save(self, path):
        alpha = self.image.getchannel("A")
        palette = Image.new("P", (1, 1))
        padding = [self.palette[-1]] * (256 - len(self.palette))
        palette.putpalette([channel for color in self.palette + padding for channel in color])
        mapped = self.image.convert("RGB").quantize(palette=palette, dither=Image.Dither.NONE).convert("RGBA")
        mapped.putalpha(alpha.point(lambda value: 255 if value >= 128 else 0))
        mapped.save(path, optimize=True)


PROPS = {
    "stone": CASTLE[0].crop((96, 0, 128, 32)),
    "chain": CASTLE[1].crop((485, 0, 505, 96)),
    "candelabrum": CASTLE[1].crop((303, 31, 398, 122)),
    "window": CASTLE[2].crop((0, 0, 32, 64)),
    "door": CASTLE[2].crop((100, 31, 200, 162)),
    "beam": CASTLE[2].crop((351, 0, 478, 32)),
    "chandelier": JETREL.crop((132, 185, 191, 228)),
}
# Jetrel's chandelier was drawn over a flat backing. Retain only the fixture.
chandelier = PROPS["chandelier"]
backing = chandelier.getpixel((0, 0))
chandelier.putdata([(r, g, b, 0 if (r, g, b, a) == backing else a) for r, g, b, a in chandelier.getdata()])


def sky(realm, seed):
    a = Art(realm, seed, (960, 360), MID[realm])
    bands = {"heaven": list(range(7, 15)), "mortal": [3, 4, 5, 6, 7, 8, 9, 8],
             "abyss": [0, 1, 2, 3, 4, 12, 13, 12], "bridge": list(range(4, 13))}
    a.gradient(0, 0, 960, 360, bands[realm])
    if realm == "bridge":
        for row in range(0, 360, 2):
            for x in range(0, 960, 2):
                h = row + 12 * sin(x * pi / 160) + 6 * cos(x * pi / 96)
                band = min(8, max(0, int(h // 40)))
                a.box(x, row, 2, 2, 4 + band)
        for y in [58, 123, 158, 208, 249]:
            for _ in range(75):
                x = a.random.randrange(16, 900)
                width = a.random.randint(10, 58)
                top = y + a.random.randint(-12, 12)
                a.box(x, top, width, a.random.choice([1, 2]), max(4, 4 + top // 40))
    for depth, baseline in [(0, 208), (1, 242), (2, 268)]:
        for i in range(13 + depth * 2):
            step = 960 / (13 + depth * 2)
            x = int(step * i + a.random.randint(14, 30))
            w = min(a.random.randint(12, 56), 946 - x)
            if w < 5:
                continue
            height = a.random.randint(38, 120) - depth * 9
            y = baseline - height
            color = {"heaven": 9 - depth, "mortal": 6 - depth, "abyss": max(0, 3 - depth), "bridge": 8 - depth}[realm]
            a.box(x, y, w, height, color)
            if realm == "heaven":
                a.box(x - 5, y, w + 8, 4, color)
                a.box(x + w // 3, y - 14, max(5, w // 3), 14, color)
                if i % 2 == 0:
                    a.line([(x + w, y + 27), (x + w + 34, y + 27)], min(13, color + 1), 2)
            elif realm == "mortal":
                a.poly([(x - 4, y + 3), (x + w // 2 + 4, y - 17), (x + w + 4, y + 3)], color)
                a.box(x + 7, y - 13, 4, 17, color)
                a.line([(x + 8, y - 14), (x + 6, y - 23), (x + 13, y - 35), (x + 23, y - 39)], color + 1)
            else:
                a.poly([(x, y + 5), (x + w // 2, y - 35), (x + w, y + 5)], color)
                if realm == "bridge":
                    a.box(x + 3, y + 16, w - 6, 2, color + 1)
                    a.box(x + w // 2 - 2, y + 22, 4, max(2, height - 22), color - 1)
                    a.box(x - 3, baseline - 11, w + 6, 2, color + 1)
    a.image.paste(a.image.crop((0, 0, 1, 360)), (959, 0))
    return a


def base_room(realm, seed, width=640, frame=True):
    tone = MID[realm]
    a = Art(realm, seed, (width, 360), tone)
    # Architectural horizon rises in heaven, sits at eye level in town and drops in the abyss.
    horizon = {"heaven": 108, "mortal": 176, "abyss": 221, "bridge": 175}[realm]
    a.gradient(0, 0, width, horizon, [max(0, tone - 3), max(0, tone - 2), tone - 1, tone])
    a.masonry(0, horizon, width, 252 - horizon, tone, 64 if realm == "heaven" else 46, 14)
    a.gradient(0, 252, width, 36, [tone + 2, tone + 1, tone, max(0, tone - 1)])
    a.box(0, FLOOR, width, 72, max(0, tone - 3))
    if frame:
        a.box(0, 0, width, 7, max(0, tone - 4))
        a.box(0, 7, width, 3, max(0, tone - 1))
        for x in range(10, width, 18):
            a.box(x, 10, 7, 3, max(0, tone - 2))
    return a


def window(a, x, top, width, bottom, open_sky=True):
    a.arch(x, top, width, bottom, MID[a.realm] + 2, 8, open_sky)
    a.box(x + width // 2 - 1, top + 10, 3, bottom - top - 12, MID[a.realm] + 1)
    for y in range(top + width // 2, bottom - 10, 27):
        a.box(x + 7, y, width - 13, 2, MID[a.realm] + 1)


def rose(a, x, y, radius):
    warm = WARM[a.realm]
    a.ellipse((x - radius - 5, y - radius - 5, x + radius + 5, y + radius + 5), 4)
    a.ellipse((x - radius, y - radius, x + radius, y + radius), 8, warm)
    for i in range(12):
        angle = i * pi / 6
        px = round(x + radius * .60 * cos(angle))
        py = round(y + radius * .60 * sin(angle))
        size = int(radius * .21)
        a.line([(x, y), (x + (radius - 2) * cos(angle), y + (radius - 2) * sin(angle))], 5)
        a.ellipse((px - size, py - size, px + size, py + size), a.random.choice([9, 19, 20, 23]), 6)
    a.ellipse((x - 8, y - 8, x + 8, y + 8), 21, 18)
    a.glow(x, y, warm, radius + 13, 0.24)


def shelf(a, x, y, w, h, rows=3, jars=True):
    a.box(x - 2, y - 3, w + 4, h + 6, 1)
    a.box(x, y, w, h, 3)
    for index in range(rows):
        top = y + (index + 1) * h // rows
        for px in range(x + 5, x + w - 6, 11):
            tall = a.random.randint(7, h // rows - 3)
            if not jars and a.random.random() < .46:
                continue
            warm = WARM[a.realm]
            color = a.random.choice([4, 6, 8, warm - 1])
            a.box(px, top - tall, 6, tall - 2, color)
            a.box(px + 1, top - tall - 2, 4, 2, color + 1)
            a.box(px + 1, top - tall + 2, 1, tall - 4, color + 1)
        a.box(x, top - 2, w, 3, 5)
    a.box(x, y, 3, h, 6)
    a.box(x + w - 3, y, 3, h, 2)


def table(a, x, y, width, cloth, leg, bed=False):
    a.box(x + 3, y + 4, 3, 15, leg)
    a.box(x + width - 7, y + 4, 3, 15, leg)
    a.poly([(x + 3, y - 5), (x + width - 11, y - 5), (x + width, y + 2), (x, y + 2)], cloth)
    a.box(x, y + 2, width, 4, leg)
    if bed:
        a.box(x + 7, y - 7, 17, 4, cloth + 1)
        a.line([(x + 29, y - 4), (x + 32, y + 1), (x + width - 7, y + 2)], cloth - 1)


def throne(a, x, y, s, light=False):
    color = (12 if light else 5) if a.realm == "heaven" else (22 if light else 7)
    a.poly([(x - s // 3, y + s), (x - s // 3, y + s // 5), (x, y), (x + s // 3, y + s // 5),
            (x + s // 3, y + s)], color)
    a.box(x - s // 5, y + s // 3, s * 2 // 5, s // 2, max(0, color - 3))
    for side in [-1, 1]:
        a.box(x + side * s // 3 - s // 12, y + s // 2, s // 6, s // 2, color + 1)
    a.box(x - s // 3, y + s * 4 // 5, s * 2 // 3, s // 5, color + 1)


def idol(a, x, bottom, scale, color, broken=False):
    a.poly([(x - scale // 2, bottom), (x - scale // 2 + 7, bottom - scale // 2), (x - scale // 5, bottom - scale * 3 // 5),
            (x - scale // 6, bottom - scale * 3 // 4), (x + scale // 8, bottom - scale * 3 // 4),
            (x + scale // 6, bottom - scale * 3 // 5), (x + scale // 2 - 4, bottom - scale // 2),
            (x + scale // 2, bottom)], color)
    a.poly([(x - scale // 9, bottom - scale * 3 // 4), (x - scale // 6, bottom - scale * 7 // 8),
            (x - scale // 8, bottom - scale), (x + scale // 9, bottom - scale + (12 if broken else 0)),
            (x + scale // 6, bottom - scale * 7 // 8), (x + scale // 10, bottom - scale * 3 // 4)], color + 2)
    a.line([(x + 2, bottom - scale + 4), (x - 5, bottom - scale * 7 // 8),
            (x + 4, bottom - scale * 3 // 4), (x - 9, bottom - scale // 2)], max(0, color - 2), 2)
    a.line([(x - scale // 4, bottom - scale // 2), (x - 8, bottom - 12)], color + 1, 2)


def heavens(room):
    a = base_room("heaven", room)
    if room == 1:
        for distance, x in enumerate([110, 146, 178, 208, 234]):
            w = 36 - distance * 4
            top, bottom = 17 + distance * 15, 253 - distance * 10
            a.arch(x + 8, top + 6, 640 - 2 * x - 16, bottom, 7 + distance, 7)
            for px in [x - w // 2, 640 - x - w // 2]:
                a.column(px, top, bottom, w, dark=distance // 2)
        a.arch(278, 104, 84, 220, 12, 7)
        a.poly(a.arch_points(287, 114, 66, 220), 14)
        a.box(318, 122, 2, 98, 21)
        a.ray(320, 116, (352, 275), 15, 79, .37)
        for x in [100, 215, 425, 540]:
            a.line([(320, 186), (x, 287)], 19)
        a.water(229, 8, .72)
    if room == 2:
        for x in [29, 144, 388, 503]:
            window(a, x, 43, 105, 209)
            a.column(x + 99, 21, 232, 19)
        a.arch(219, 15, 202, 242, 9, 12)
        rose(a, 320, 101, 49)
        idol(a, 320, 225, 68, 7, True)
        for y, span in [(203, 76), (214, 97), (226, 122), (237, 151)]:
            for sign in [-1, 1]:
                x = 320 + sign * (span + 23)
                table(a, x - 29, y, 57, 5, 3)
        for x in [139, 499]:
            a.lamp(x, 180)
        a.ray(320, 108, (321, 276), 21, 94, .46)
        a.water(249, 7, .69)
    if room == 3:
        for i, (x, relic) in enumerate(zip([52, 183, 357, 488], ["spear", "chalice", "crown", "cloth"])):
            a.arch(x, 53, 101, 235, 9, 9)
            a.glow(x + 50, 174, 21, 45, .52)
            a.box(x + 26, 203, 49, 19, 10)
            a.box(x + 23, 201, 55, 4, 13)
            c = x + 50
            if relic == "spear":
                a.line([(c - 12, 198), (c + 11, 143)], 20, 2)
                a.poly([(c + 8, 153), (c + 17, 130), (c + 17, 148)], 21)
            elif relic == "chalice":
                a.poly([(c - 12, 165), (c + 12, 165), (c + 6, 182), (c - 6, 182)], 20)
                a.box(c - 1, 183, 3, 13, 21)
                a.box(c - 9, 195, 19, 2, 19)
            elif relic == "crown":
                a.poly([(c - 15, 171), (c - 5, 182), (c, 168), (c + 6, 182), (c + 16, 172),
                        (c + 12, 193), (c - 12, 193)], 21)
                a.box(c - 10, 188, 20, 2, 18)
            else:
                for fold in range(3):
                    a.box(c - 13 + fold, 176 + fold * 6, 29 - fold * 2, 6, 14 - fold)
        a.ray(320, 1, (320, 240), 14, 25, .34)
        table(a, 295, 238, 50, 13, 8)
        a.water(254, 8)
    if room == 4:
        for x in [35, 145, 255, 365, 475]:
            a.column(x, 8, 247, 13, dark=1)
            for fold in range(7):
                a.box(x + 13 + fold * 12, 55, 12, 125 + (fold % 4) * 3, (11, 10, 12, 13)[fold % 4])
            a.box(x + 13, 51, 87, 3, 19)
        window(a, 494, 31, 95, 217)
        for y, xs in [(204, [64, 186, 308, 494]), (241, [103, 230, 357, 505])]:
            for x in xs:
                table(a, x, y, 66, 13 if x < 490 else 14, 8, True)
        a.ray(541, 108, (493, 277), 15, 83, .47)
        a.ellipse((454, 269, 479, 274), 16)
        a.grain((40, 257, 555, 30), 42, [9, 10], (2, 11))
    return a


def houses(a):
    a.image.paste((0, 0, 0, 0), (0, 14, 640, 246))
    for x, width, height, drift in [(-26, 154, 225, 35), (117, 112, 170, 20), (213, 72, 138, 7),
                                     (355, 82, 140, -8), (421, 115, 171, -19), (521, 146, 225, -31)]:
        y = 246 - height
        a.poly([(x, 246), (x + drift, y), (x + width + drift, y), (x + width, 246)], 4)
        a.poly([(x + drift - 12, y + 5), (x + width // 2 + drift, y - 21),
                (x + width + drift + 12, y + 5)], 1)
        for row in range(3):
            yy = y + 23 + row * (height - 24) // 3
            left = x + int(drift * (246 - yy) / height)
            a.box(left, yy + 24, width - 1, 4, 13)
            for wx in range(left + 17, left + width - 19, 37):
                a.box(wx - 2, yy - 2, 18, 24, 1)
                a.box(wx, yy, 14, 20, a.random.choice([3, 5, 18, 19]))
                a.box(wx + 6, yy, 2, 20, 2)
                a.box(wx, yy + 9, 14, 1, 2)
        a.line([(x + drift - 2, y + 9), (x, 246)], 13, 4)
        a.line([(x + width + drift - 3, y + 9), (x + width - 2, 246)], 12, 4)
    for i in range(4):
        x = 80 + i * 146
        a.line([(x, 100), (x + 72, 120), (x + 146, 103)], 2)
        a.lamp(x + 72, 124 + (i % 2) * 7, 4)
    a.box(454, 230, 66, 18, 13)
    a.poly([(441, 231), (451, 211), (512, 211), (526, 231)], 15)
    for i in range(90):
        x, y = a.random.randrange(638), a.random.randrange(10, 247)
        a.line([(x, y), (x - 2, y + 5)], a.random.choice([5, 6]))
    a.water(246, 4, .64)


def mortals(room):
    a = base_room("mortal", room)
    if room == 5:
        houses(a)
    if room == 6:
        a.masonry(13, 18, 615, 210, 3, 38, 13)
        a.arch(120, 20, 400, 240, 5, 12)
        for side in [62, 475]:
            for row in range(3):
                a.box(side, 50 + row * 43, 111, 31, 2)
                a.box(side, 78 + row * 43, 111, 4, 18)
                for x in range(side + 3, side + 111, 12):
                    a.box(x, 70 + row * 43, 2, 10, 17)
        for x in range(147, 499, 12):
            length = 103 - int(74 * sin((x - 147) / 352 * pi))
            a.poly([(x, 9), (x + 13, 9), (x + 16, length + 6), (x + 4, length)], 14 + (x // 12) % 3)
        for x in range(127, 190, 8):
            for bx in [x, 640 - x]:
                a.poly([(bx, 14), (bx + 6, 14), (bx + 5, 219), (bx - 1, 225)], 13 + (x // 8) % 3)
        a.poly([(221, 130), (270, 86), (294, 118), (334, 71), (406, 125), (412, 180),
                (364, 186), (326, 173), (239, 181)], 4)
        for x in range(196, 450, 21):
            a.box(x, 226, 16, 7, 1)
        a.ray(320, 39, (320, 261), 20, 69, .53)
        for x in range(164, 482, 19):
            a.box(x, 261, 5, 3, 20)
            a.box(x - 2, 264, 9, 1, 17)
    if room == 7:
        for x in [17, 132, 393, 515]:
            shelf(a, x, 59, 103, 137, 4)
        window(a, 261, 52, 113, 183)
        a.ray(316, 119, (256, 240), 23, 35, .4)
        a.prop("beam", 165, 219, (303, 19), (12, 18))
        table(a, 163, 228, 298, 17, 13)
        for x, y, radius in [(208, 210, 13), (232, 218, 9), (289, 209, 11), (365, 214, 14), (405, 215, 7)]:
            a.ellipse((x - radius, y - radius, x + radius, y + radius), None, 18)
            for i in range(8):
                angle = pi * i / 4
                a.line([(x + (radius - 1) * cos(angle), y + (radius - 1) * sin(angle)),
                        (x + (radius + 3) * cos(angle), y + (radius + 3) * sin(angle))], 18, 3)
        a.prop("chain", 220, 14, (6, 148))
        a.prop("chain", 417, 14, (6, 133))
        a.lamp(360, 152, 141)
        a.ray(360, 157, (352, 232), 20, 58, .29)
    if room == 8:
        a.masonry(35, 36, 565, 221, 5, 68, 24)
        for x in [69, 161, 379, 471]:
            shelf(a, x, 74, 82, 157, 4)
        window(a, 266, 45, 84, 137)
        for x in range(282, 344, 12):
            a.box(x, 62, 2, 75, 3)
        a.ray(302, 94, (360, 256), 23, 75, .45)
        for x in [222, 352]:
            a.box(x, 142, 30, 48, 8)
            a.line([(x + 15, 149), (x + 15, 178)], 4, 2)
            a.ellipse((x + 8, 154, x + 21, 167), None, 4)
        table(a, 252, 238, 125, 10, 6, True)
        table(a, 399, 241, 43, 7, 4)
        a.lamp(320, 161, 112)
        a.ray(320, 169, (312, 236), 20, 43, .30)
    return a


def abyss(room):
    a = base_room("abyss", room)
    for x in [4, 120, 444, 557]:
        a.arch(x, 30, 111, 241, 5, 9, room in (10, 11))
    if room == 9:
        shelf(a, 199, 98, 242, 128, 5)
        for x in [147, 320, 493]:
            a.lamp(x, 171, 162)
            a.ellipse((x - 55, 229, x + 55, 248), 12, 6)
            a.ellipse((x - 52, 225, x + 52, 243), 21, 7)
            a.box(x - 5, 246, 10, 13, 4)
            a.box(x - 23, 258, 46, 3, 3)
            for shift in [-17, 1, 19]:
                a.box(x + shift, 232 + abs(shift) % 3, 5, 3, 11)
            a.box(x + 43, 231, 18, 24, 3)
            a.box(x + 44, 233, 17, 2, 6)
        for y in [117, 153, 203]:
            a.line([(37, y + 4), (159, y), (280, y + 7), (430, y - 3), (603, y + 3)], 4)
        for x in [61, 573]:
            a.prop("chandelier", x - 15, 88, (37, 32), (2, 8))
    if room == 10:
        for i in range(8):
            y = 79 + i * 18
            color = 2 + i // 3
            a.box(62 - i * 5, y, 516 + i * 10, 12, color)
            a.box(62 - i * 5, y, 516 + i * 10, 1, color + 1)
            for x in range(68, 580, 19):
                a.box(x + (i % 2) * 5, y + 3, 1, 8, color - 1)
        a.arch(249, 81, 142, 247, 6, 10, True)
        for x in range(258, 385, 10):
            a.box(x, 148, 3, 99, 7)
        a.box(258, 198, 125, 5, 5)
        for x in [138, 472]:
            a.prop("chain", x, 12, (7, 119))
            a.line([(x + 4, 125), (x + 4, 143), (x - 5, 150), (x - 11, 146), (x - 11, 138)], 7, 3)
            a.lamp(x + 26, 198)
        a.box(286, 13, 68, 8, 8)
        for x in range(290, 350, 7):
            a.box(x, 13, 3, 9, 1)
        a.ray(320, 20, (323, 268), 11, 83, .37)
        a.grain((72, 254, 510, 34), 154, [3, 5, 12, 13], (3, 14))
    if room == 11:
        a.arch(200, 16, 240, 244, 5, 8)
        idol(a, 320, 245, 169, 7)
        for x, y, w in [(221, 258, 198), (239, 248, 162), (263, 238, 114)]:
            a.box(x, y, w, 10, 3)
            a.box(x, y, w, 2, 7)
        a.box(276, 216, 88, 22, 4)
        a.box(273, 215, 94, 3, 10)
        for x in [238, 255, 284, 305, 343, 356, 380, 402]:
            y = 215 if 274 < x < 367 else 246
            a.box(x, y - 6, 3, 6, 10)
            a.box(x + 1, y - 9, 1, 3, 19)
        for x in [111, 500]:
            a.prop("chain", x, 9, (7, 118))
            a.prop("candelabrum", x - 24, 119, (55, 54), (4, 9))
        a.ray(334, 4, (307, 240), 20, 43, .29)
        a.line([(293, 260), (254, 285), (207, 288)], 13, 2)
        a.line([(348, 260), (395, 286), (450, 287)], 12, 2)
    if room == 12:
        for side in [39, 502]:
            shelf(a, side, 84, 94, 159, 5)
        a.arch(226, 18, 188, 192, 7, 10, True)
        for x in range(238, 408, 22):
            a.box(x, 68 + abs(x - 320) // 4, 3, 92, 6)
        for i in range(6):
            y = 114 + i * 19
            for side in [0, 1]:
                points = [(0 + i * 15, y), (181 + i * 14, y + 20), (181 + i * 14, y + 28), (0 + i * 15, y + 9)]
                a.poly([(640 - x, py) for x, py in points] if side else points, 4 + i % 3)
        a.ray(320, 75, (320, 251), 11, 65, .47)
        table(a, 261, 243, 118, 11, 5)
        for x in range(275, 303, 6):
            a.box(x, 238, 4, 1, 10)
    return a


def bridge(choice=False):
    width = 840
    a = base_room("bridge", 303 if choice else 302, width, False)
    if choice:
        a.gradient(0, 0, width, 248, [0, 1, 1, 2, 2, 3])
        for x, rim in [(226, 22), (420, 19), (614, 23)]:
            a.glow(x, 153, rim, 100, .35)
            a.poly(a.arch_points(x - 49, 83, 98, 238), rim)
            a.poly(a.arch_points(x - 46, 89, 92, 236), 3)
            a.prop("door", x - 43, 89, (86, 149), (1, 8))
            a.box(x - 50, 237, 101, 4, rim)
            if x == 226:
                throne(a, x, 146, 50, True)
            if x == 420:
                a.ellipse((x - 22, 134, x + 22, 206), 6, rim)
                a.line([(x + 12, 143), (x - 2, 165), (x + 5, 178), (x - 12, 195)], 11, 2)
            if x == 614:
                a.line([(x, 135), (x - 8, 181), (x + 3, 181), (x, 207)], rim, 3)
        a.water(241, 2, .78)
    else:
        a.image.paste((0, 0, 0, 0), (0, 0, width, 254))
        for x, scale, color in [(105, 192, 7), (220, 147, 8), (620, 152, 8), (746, 208, 7)]:
            idol(a, x, 251, scale, color, True)
            for offset in [-27, -17, 11, 20]:
                top = 251 - scale // 2 + abs(offset) // 2
                a.line([(x + offset, top), (x + offset - 6, top + 37),
                        (x + offset - 2, top + 57), (x + offset - 7, 243)], color - 1, 2)
            a.box(x - scale // 2 - 5, 243, scale + 10, 7, color - 2)
            a.box(x - scale // 2, 242, scale, 2, color + 2)
        a.ray(422, 0, (427, 282), 15, 225, .28)
        for x in range(0, width, 42):
            a.box(x, 251, 3, 29, 5)
            a.box(x - 2, 251, 7, 3, 9)
        a.box(0, 249, width, 3, 8)
        a.box(0, 278, width, 10, 7)
        a.box(0, 288, width, 72, 4)
        for x in range(-30, width, 124):
            a.arch(x, 304, 111, 362, 6, 11)
            a.poly(a.arch_points(x + 13, 319, 85, 363), 7)
        for y in range(263, 282, 6):
            a.grain((0, y, width, 5), 38, [6, 7, 8], (4, 24))
    return a


def ending(which):
    realm = "heaven" if which == 1 else "abyss"
    width = 840
    x = width // 2
    a = base_room(realm, 420 + which, width, False)
    if which == 1:
        a.gradient(0, 0, width, FLOOR, [0, 1, 2, 3, 4])
        for i in range(5):
            for offset in range(-7, 8):
                if offset == 0 and i > 1:
                    continue
                s = 22 + 16 * i
                throne(a, x + offset * (24 + i * 10), 100 + 13 * i, s)
        for i in range(3):
            a.box(x - 90 + i * 16, 266 - i * 8, 180 - i * 32, 8, 8 + i)
            a.box(x - 90 + i * 16, 266 - i * 8, 180 - i * 32, 1, 19)
        throne(a, x, 106, 141, True)
        a.ray(x, 0, (x, 252), 15, 99, .64)
        a.line([(x - 45, 275), (x - 137, 287)], 19)
        a.line([(x + 45, 275), (x + 137, 287)], 19)
    elif which == 2:
        a.box(0, 0, width, 251, 12)
        for y in range(15, 251, 23):
            for px in range(12 + (y % 2) * 14, width, 28):
                a.poly([(px, y - 5), (px + 5, y), (px, y + 5), (px - 5, y)], 13)
        a.poly([(x - 77, 248), (x - 65, 84), (x - 37, 54), (x + 57, 56), (x + 74, 88),
                (x + 66, 250)], 6)
        a.poly([(x - 64, 243), (x - 55, 89), (x - 32, 65), (x + 51, 66), (x + 65, 92),
                (x + 53, 243)], 3)
        for y in range(105, 238, 21):
            for px in range(x - 43, x + 54, 19):
                a.poly([(px, y - 4), (px + 4, y), (px, y + 4), (px - 4, y)], 4)
        a.line([(x + 59, 102), (x + 39, 141), (x + 43, 161), (x + 15, 184), (x + 2, 224)], 7)
        a.lamp(596, 104, 104)
        table(a, 548, 235, 67, 6, 3)
        for px in range(39, width, 97):
            a.line([(px, 254), (px + 16, 261), (px + 10, 269), (px + 34, 282)], 1)
    else:
        a.gradient(0, 0, width, 290, [0, 1, 2, 3, 4, 12, 13])
        a.ellipse((541, 65, 613, 137), 14)
        a.glow(578, 100, 17, 98, .22)
        for px in [62, 159, 664, 792]:
            a.poly([(px - 40, 320), (px, 229), (px + 63, 293), (px + 20, 327)], 1)
        for px in [283, 526]:
            idol(a, px, 270, 62, 5, True)
        a.poly([(x - 29, 263), (x - 27, 123), (x - 15, 107), (x - 5, 120), (x + 7, 102),
                (x + 25, 112), (x + 22, 231), (x + 4, 275)], 7)
        a.poly([(x - 19, 254), (x - 19, 126), (x - 5, 140), (x + 7, 120), (x + 12, 223),
                (x + 4, 274)], 5)
        a.line([(x + 7, 123), (x - 5, 159), (x + 4, 182), (x - 3, 193), (x + 4, 232)], 18)
        a.poly([(x - 224, 287), (x - 174, 275), (x + 178, 275), (x + 232, 287),
                (x + 191, 323), (x + 14, 355), (x - 167, 318)], 2)
        a.line([(x, 272), (x - 31, 281), (x - 75, 276), (x - 146, 293)], 15, 2)
        a.line([(x + 22, 272), (x + 44, 280), (x + 83, 283), (x + 152, 300)], 15, 2)
        a.grain((10, 25, 815, 250), 170, [6, 8, 10, 14], (1, 2))
    return a


# Coordinates here match the walkable collision tops in DescentLayout.gd.
SHAFT_LEDGES = [(0, 96, 224), (370, 208, 250), (49, 320, 227), (390, 432, 200),
                (74, 544, 220), (364, 624, 238)]


def shaft(which):
    # Paint two materials independently, then cross the two indexed ramps on stair landings.
    upper, lower = ("heaven", "mortal") if which == 1 else ("mortal", "abyss")
    a = Art(lower, 430 + which, (640, 720), 0)
    # Reserve eight shades for each material and eight slots for local lighting.
    upper_stone = [2, 4, 6, 7, 9, 11, 13, 14] if which == 1 else [0, 1, 3, 4, 5, 7, 8, 18]
    lower_stone = [1, 2, 3, 12, 13, 14, 15, 18] if which == 1 else [0, 1, 2, 3, 4, 5, 7, 13]
    a.palette = ([PALETTES[upper][index] for index in upper_stone]
                 + [PALETTES[lower][index] for index in lower_stone]
                 + PALETTES[upper][19:23] + PALETTES[lower][19:23])
    if which == 2:
        a.palette[16:20] = [rgb(color) for color in ["594437", "926239", "cb8f4d", "e5aa60"]]
        a.palette[20] = PALETTES["abyss"][17]
    for y in range(0, 720, 24):
        fraction = y / 720
        start = 0 if fraction < .41 else 8
        left_wall = 0 if fraction < .38 else 8
        right_wall = 0 if fraction < .46 else 8
        a.masonry(0, y, 259, 24, left_wall + 2, 49, 12)
        a.masonry(380, y, 260, 24, right_wall + 2, 49, 12)
        a.box(259, y, 121, 24, start + 2)
        for side in [0, 1]:
            left = 4 if side == 0 else 601
            base = left_wall if side == 0 else right_wall
            a.box(left, y, 34, 24, base)
            a.box(left + 13, y + 1, 12, 21, base + 1)
        a.box(252, y, 136, 24, start)
        a.box(268, y, 94, 24, start + 3)
        a.box(277, y, 18, 23, start + 4)
        a.box(297, y, 55, 23, start + 2)
        a.box(275, y, 88, 2, start + 5)
    for i, (x, y, w) in enumerate(SHAFT_LEDGES):
        start = 0 if i < 3 else 8
        left = x < 300
        back_x = 540 if left else 95
        next_y = y + 101
        end_x = x + w if left else x
        for stair in range(10):
            py = round(y + (next_y - y) * stair / 10)
            px = round(end_x + (back_x - end_x) * stair / 10)
            a.box(px - 36, py, 74, 14, start + 3)
            a.box(px - 36, py, 74, 2, start + 6)
        if which == 2 and i < 3:
            lamp = x + w // 2
            a.glow(lamp, y - 13, 18, 97, .37)
            a.box(lamp - 3, y - 18, 7, 9, 16)
            a.box(lamp - 1, y - 15, 3, 4, 19)
        else:
            a.glow(x + w // 2, y - 11, 17 if i < 3 else 20, 117, .46)
        if which == 2 and i > 1:
            outer_x = 43 if not left else 510
            a.arch(outer_x, y - 111, 80, y - 34, 13, 9)
            for bar in range(outer_x + 9, outer_x + 76, 8):
                a.box(bar, y - 83, 2, 50, 15)
            a.line([(outer_x + 9, y - 42), (outer_x + 76, y - 42)], 15, 2)
        else:
            a.arch(462 if left else 92, y - 96, 74, y - 19, start + 5, 9)
        a.box(x, y + 2, w, 14, start + 3)
        a.box(x, y + 2, w, 2, start + 7)
    if which == 1:
        a.arch(439, 326, 104, 431, 14, 10)
        a.poly(a.arch_points(454, 342, 74, 430), 8)
        a.box(477, 402, 27, 28, 9)
        a.glow(535, 394, 21, 56, .55)
        a.box(531, 390, 8, 11, 16)
        a.box(533, 393, 4, 5, 21)
    if which == 2:
        # Bottom light reads as crimson while the barred openings stay desaturated.
        a.glow(317, 701, 20, 266, .70)
        a.grain((192, 482, 260, 189), 35, [13, 15, 22], (1, 2))
    return a


def stairs():
    a = base_room("mortal", 445)
    for x in [24, 478]:
        a.arch(x, 96 if x == 24 else 28, 130, 264 if x == 24 else 112, 7, 10, True)
    a.lamp(323, 74, 75)
    a.ray(323, 82, (292, 226), 20, 66, .39)
    a.poly([(159, 288), (479, 128), (479, 208), (159, 350)], 2)
    for n in range(10):
        x, y = 160 + n * 32, 272 - n * 16
        a.box(x, y - 13, 32, 13, 4)
        a.box(x, y - 13, 32, 1, 6)
        a.box(x, y + 18, 32, 36, 2)
    return a


def landing():
    a = Art("bridge", 446, (640, 720), 1)
    a.masonry(31, 0, 578, 720, 3, 64, 19)
    for x in [34, 566]:
        a.column(x, -10, 730, 42)
    a.arch(223, 313, 194, 570, 7, 11)
    a.poly(a.arch_points(238, 330, 164, 570), 0)
    a.ray(274, 0, (343, 581), 10, 100, .33)
    a.lamp(466, 517)
    for x in range(93, 565, 25):
        if 230 < x < 405:
            continue
        a.box(x, 538, 4, 35, 6)
        a.box(x - 2, 538, 9, 2, 8)
    a.box(88, 574, 473, 25, 4)
    a.box(88, 574, 473, 3, 9)
    a.grain((35, 39, 570, 525), 170, [4, 5, 6], (1, 2))
    return a


def modules(realm, chapter):
    low, high = STONE[realm]
    if realm != "bridge":
        a = Art(realm, 500 + chapter, (54, 288))
        a.column(10, 0, 288, 34, False)
        a.box(5, 0, 44, 4, max(0, low - 2))
        for y in range(13, 276, 36):
            if realm == "heaven":
                a.box(10, y, 34, 2, 18)
                a.box(40, y + 3, 1, 31, 20)
            elif realm == "mortal":
                a.box(9, y, 36, 4, 13)
                a.box(11, y + 1, 32, 1, 17)
            else:
                a.box(6, y, 43, 5, 13)
                a.box(7, y + 1, 40, 1, 16)
                a.box(39, y + 7, 3, 21, 12)
        a.save(MODULES / f"M{chapter}.png")

    tile = Art(realm, 550 + chapter, (48, 16))
    stone = PROPS["stone"]
    for variant in range(3):
        x = variant * 16
        tile.box(x, 0, 16, 16, low)
        tile.material(stone, x, 0, low, high, (16, 16))
        tile.box(x, 15, 16, 1, max(0, low - 1))
        tile.grain((x + 2, 3, 10, 10), 5, [low, low + 1])
    tile.box(0, 0, 16, 2, high + 1)
    tile.box(0, 2, 16, 1, high - 1)
    tile.box(33, 0, 1, 16, high)
    tile.box(46, 0, 1, 16, high - 2)
    tile.save(MODULES / f"floor_{realm}.png")


def actors():
    a = Art("bridge", 600, (96, 36))
    for i in range(4):
        x = i * 24
        sway = [0, 2, 0, -2][i]
        a.poly([(x + 2, 33), (x + 5, 14), (x + 13, 8), (x + 17, 16), (x + 13, 34)], 1)
        a.poly([(x + 2, 32), (x + 6, 15), (x + 13, 12), (x + 12, 32)], 17)
        a.line([(x + 6, 16), (x + 3, 30)], 19)
        a.box(x + 9, 16, 9, 12, 6)
        a.box(x + 10, 15, 5, 4, 10)
        a.box(x + 10 + sway, 27, 3, 7, 4)
        a.box(x + 15 - sway, 27, 3, 7, 5)
        a.box(x + 10 + sway, 33, 5, 2, 13)
        a.box(x + 15 - sway, 33, 5, 2, 10)
        a.poly([(x + 8, 12), (x + 9, 5), (x + 13, 2), (x + 18, 5),
                (x + 20, 8), (x + 17, 14)], 11)
        a.box(x + 14, 7, 6, 3, 2)
        a.box(x + 16, 8, 3, 1, 22)
        a.line([(x + 15, 20), (x + 22, 27)], 15, 2)
        a.box(x + 13, 19, 5, 1, 21)
    player = Image.new("RGBA", (112, 40))
    for index in range(4):
        tile = Image.new("RGBA", (28, 40))
        tile.paste(a.image.crop((index * 24, 0, index * 24 + 24, 36)), (2, 2))
        outline = Image.new("RGBA", tile.size, "#17202d")
        outline.putalpha(tile.getchannel("A").filter(ImageFilter.MaxFilter(3)))
        player.paste(Image.alpha_composite(outline, tile), (index * 28, 0))
    player.save(MODULES / "pilgrim.png")

    guard = Image.new("RGBA", (152, 32))
    for index, stride in enumerate((0, 2, 0, -2)):
        frame = Art("abyss", 601, (38, 32))
        bob = abs(stride) // 2
        frame.poly([(7, 28), (8, 16), (13, 10), (19, 9), (20, 19), (16, 29)], 2)
        frame.poly([(8, 26), (10, 16), (14, 12), (17, 13), (14, 26)], 15)
        frame.line([(10, 16), (9, 24)], 17)
        frame.box(14 + stride, 23, 4, 7, 1)
        frame.box(21 - stride, 23, 4, 7, 2)
        frame.box(14 + stride, 28, 6, 2, 7)
        frame.box(21 - stride, 28, 6, 2, 8)
        frame.poly([(13, 13 + bob), (18, 11 + bob), (24, 14 + bob), (24, 22), (20, 25), (15, 23)], 2)
        frame.poly([(15, 14 + bob), (19, 12 + bob), (23, 14 + bob), (22, 20), (17, 21)], 8)
        frame.box(16, 15 + bob, 6, 2, 10)
        frame.box(17, 21, 5, 2, 12)
        frame.poly([(13, 11 + bob), (15, 5 + bob), (20, 3 + bob), (24, 5 + bob),
                    (26, 10 + bob), (23, 13 + bob), (17, 13 + bob)], 2)
        frame.poly([(15, 9 + bob), (16, 5 + bob), (20, 4 + bob), (24, 6 + bob),
                    (24, 9 + bob), (21, 11 + bob), (17, 11 + bob)], 18)
        frame.line([(16, 6 + bob), (20, 4 + bob), (23, 6 + bob)], 20)
        frame.box(20, 8 + bob, 5, 1, 1)
        frame.box(22, 8 + bob, 2, 1, 19)
        frame.line([(20, 19 + bob), (27, 16 + bob)], 2, 4)
        frame.line([(20, 18 + bob), (26, 17 + bob)], 9, 2)
        frame.line([(22, 25 + bob), (32, 13 + bob)], 2, 3)
        frame.line([(23, 24 + bob), (32, 13 + bob)], 18)
        frame.poly([(29, 12 + bob), (34, 9 + bob), (34, 14 + bob), (32, 17 + bob), (29, 16 + bob)], 2)
        frame.poly([(30, 13 + bob), (33, 10 + bob), (33, 14 + bob), (31, 16 + bob)], 10)
        frame.box(32, 11 + bob, 1, 2, 20)
        guard.paste(frame.image, (index * 38, 0))
    guard.save(MODULES / "sentinel.png")


def relics():
    colors = {
        "double_jump": ("67e4d1", "2f777b", "e2fff1"),
        "dash": ("ffd078", "b97539", "fff4bc"),
        "wall_climb": ("f595cc", "995879", "ffe2ef"),
    }
    for ability, (accent, mid, shine) in colors.items():
        image = Image.new("RGBA", (40, 40))
        aura = rgb(accent)
        pixels = [
            aura + (round(54 * max(0.0, 1.0 - sqrt((x - 19.5)**2 + (y - 19.5)**2) / 19.0)**2),)
            for y in range(40) for x in range(40)
        ]
        image.putdata(pixels)
        metal = Image.new("RGBA", image.size)
        draw = ImageDraw.Draw(metal)
        if ability == "double_jump":
            draw.polygon([(12, 27), (12, 20), (16, 13), (27, 8), (25, 16), (23, 21), (19, 25), (16, 25),
                          (17, 29), (13, 31), (10, 29)], fill="#" + mid)
            draw.polygon([(13, 24), (16, 15), (26, 9), (23, 15), (19, 17), (23, 17),
                          (20, 21), (16, 22)], fill="#" + accent)
            draw.line([(12, 28), (16, 21), (21, 16), (24, 12)], fill="#" + shine)
            draw.rectangle((11, 27, 15, 28), fill="#dcab62")
        elif ability == "dash":
            draw.polygon([(10, 26), (14, 22), (14, 19), (18, 19), (23, 12), (32, 9), (28, 20), (21, 24),
                          (20, 28), (17, 27), (13, 31), (9, 30)], fill="#" + mid)
            draw.polygon([(17, 22), (23, 13), (30, 10), (26, 19), (21, 22)], fill="#" + accent)
            draw.line([(20, 21), (25, 15), (29, 12)], fill="#" + shine)
            draw.line([(14, 21), (20, 27)], fill="#e0af68", width=2)
            draw.rectangle((11, 27, 13, 28), fill="#e0af68")
        else:
            draw.polygon([(11, 30), (13, 23), (15, 19), (15, 11), (18, 8), (18, 16), (21, 13),
                          (24, 9), (23, 17), (28, 12), (27, 19), (23, 25), (19, 26), (17, 31)],
                         fill="#" + mid)
            draw.line([(16, 23), (18, 19), (18, 12)], fill="#" + accent, width=3)
            draw.line([(18, 22), (22, 17), (23, 12)], fill="#" + accent, width=2)
            draw.line([(20, 24), (25, 19), (26, 15)], fill="#" + shine, width=2)
            draw.line([(13, 26), (19, 28)], fill="#e0af68", width=2)
        outline = Image.new("RGBA", image.size, "#221826")
        outline.putalpha(metal.getchannel("A").filter(ImageFilter.MaxFilter(3)))
        image.alpha_composite(outline)
        image.alpha_composite(metal)
        image.save(MODULES / f"relic_{ability}.png")


def main():
    ROOMS.mkdir(exist_ok=True)
    MODULES.mkdir(exist_ok=True)
    for chapter, (realm, painter) in enumerate([("heaven", heavens), ("mortal", mortals), ("abyss", abyss)], 1):
        for room in range(4 * chapter - 3, 4 * chapter + 1):
            painter(room).save(ROOMS / f"{room:02}.png")
        sky(realm, 120 + chapter).save(MODULES / f"F{chapter}.png")
        modules(realm, chapter)
    sky("bridge", 1233).save(MODULES / "F_bridge.png")
    modules("bridge", 4)
    bridge().save(ROOMS / "B1.png")
    bridge(True).save(ROOMS / "B2.png")
    for which in [1, 2, 3]:
        ending(which).save(ROOMS / f"E{which}.png")
    for which in [1, 2]:
        shaft(which).save(ROOMS / f"S{which}.png")
    stairs().save(ROOMS / "S3.png")
    landing().save(ROOMS / "S4.png")
    actors()
    relics()


if __name__ == "__main__":
    main()
