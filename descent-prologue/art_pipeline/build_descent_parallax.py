"""Assemble Godot parallax textures from the 21 generated, keyed artwork sheets."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageOps
from scipy.ndimage import binary_dilation, label


BLEED = (192, 80)
ROOM_SIZE = (640, 360)
WIDE_SIZE = (840, 360)
SHAFT_SIZE = (640, 720)
WIDE_ROOMS = {"B1", "B2", "E1", "E2", "E3"}
SHAFT_ROOMS = {"S1", "S2", "S4"}
FLOOR_LINES = {
    "01": (0.84, 248), "02": (0.81, 246), "03": (0.86, 246), "04": (0.82, 246),
    "05": (0.88, 242), "06": (0.82, 257), "07": (0.86, 249), "08": (0.85, 251),
    "09": (0.87, 242), "10": (0.86, 244), "11": (0.83, 248), "12": (0.81, 243),
    "B1": (0.65, 271), "B2": (0.79, 247), "E1": (0.72, 241),
    "E2": (0.82, 249), "E3": (0.69, 273), "S3": (0.85, 247),
}

# Placements are (center x, foot y, height[, mirror]) in room coordinates.
PLACEMENTS = {
    "01": ([(183, 274, 49), (466, 274, 47, True)], [(42, 309, 350)]),
    "02": ([(140, 284, 67), (535, 279, 62, True)], [(606, 314, 352, True)]),
    "03": ([(327, 283, 134)], [(52, 312, 350)]),
    "04": ([(136, 284, 67), (399, 281, 72), (556, 275, 53, True)], [(605, 304, 282)]),
    "05": ([(159, 287, 147), (527, 278, 106, True)], [(611, 305, 292)]),
    "06": ([(133, 282, 62), (515, 280, 59, True)], [(33, 271, 288)]),
    "07": ([(331, 277, 119)], [(591, 311, 353)]),
    "08": ([(285, 280, 111)], [(56, 302, 243)]),
    "09": ([(155, 281, 91), (449, 287, 99, True)], [(615, 313, 349)]),
    "10": ([(129, 270, 57), (526, 270, 68, True)], [(39, 307, 340)]),
    "11": ([(323, 287, 115)], [(584, 312, 348)]),
    "12": ([(331, 285, 97)], [(45, 309, 341)]),
    "B1": ([(181, 288, 59), (665, 288, 59, True)], [(130, 289, 178), (728, 290, 190, True)]),
    "B2": ([(420, 287, 167)], [(78, 318, 362), (761, 318, 362, True)]),
    "E1": ([(420, 279, 149)], [(123, 316, 260), (729, 316, 266, True)]),
    "E2": ([(420, 282, 165)], [(92, 315, 345)]),
    "E3": ([(420, 289, 163)], [(84, 363, 262), (775, 363, 266, True)]),
    "S1": ([(156, 203, 99), (476, 381, 99, True), (155, 581, 99), (475, 727, 98, True)],
           [(37, 339, 372), (602, 739, 474, True)]),
    "S2": ([(470, 227, 96, True), (147, 414, 101), (476, 574, 96, True), (165, 721, 108)],
           [(604, 340, 365), (38, 738, 471, True)]),
    "S3": ([(447, 304, 100)], [(41, 313, 310)]),
    "S4": ([(320, 578, 99)], [(41, 737, 538), (599, 738, 536, True)]),
}


def key_pixels(rgb):
    """Use the bright magenta chroma rather than the purple tones in the scene art."""
    red, green, blue = np.moveaxis(rgb.astype(np.int16), -1, 0)
    return (red > 164) & (blue > 136) & (np.minimum(red, blue) - green > 111)


def cut_prop(image):
    rgb = np.array(image)
    keyed = key_pixels(rgb)
    red, green, blue = np.moveaxis(rgb.astype(np.int16), -1, 0)
    spilled_key = (red > 95) & (blue > 85) & (np.minimum(red, blue) - green > 36) & (abs(red - blue) < 100)
    keyed |= spilled_key & binary_dilation(keyed, iterations=3)
    groups, _ = label(~keyed, structure=np.ones((3, 3), dtype=int))
    sizes = np.bincount(groups.ravel())
    keep = sizes[groups] >= max(25, int(sizes[1:].max(initial=0) * 0.0015))
    keep[groups == 0] = False
    if not keep.any():
        raise ValueError("prop is empty after keying")
    rgba = np.dstack((rgb, keep.astype(np.uint8) * 255))
    rgba[~keep] = 0
    prop = Image.fromarray(rgba)
    return prop.crop(prop.getbbox())


def unpack_sheet(path):
    sheet = Image.open(path).convert("RGB")
    width, height = sheet.size
    chroma = key_pixels(np.asarray(sheet))
    border = max(6, width // 40)
    sides = np.column_stack((chroma[:, :border], chroma[:, -border:]))
    sustained = np.convolve(sides.mean(axis=1) > 0.94, np.ones(5), mode="valid")
    candidate = np.flatnonzero((sustained == 5) & (np.arange(sustained.size) > height * 0.40))
    if not candidate.size or candidate[0] >= height * 0.80:
        raise ValueError("no horizontal boundary above the two keyed props")
    split = int(candidate[0])
    center = np.arange(round(width * 0.38), round(width * 0.62))
    opacity = (~chroma[split + 2:, center]).sum(axis=0)
    divider = center[np.argmin(opacity + abs(center - width * 0.5) / width)]
    return (sheet.crop((0, 0, width, split - 2)),
            cut_prop(sheet.crop((0, split + 2, divider, height))),
            cut_prop(sheet.crop((divider, split + 2, width, height))))


def palette(image, colors):
    return image.convert("RGB").quantize(colors=colors, dither=Image.Dither.NONE).convert("RGB")


def backplate(painting, size, room_id):
    width, height = size
    bleed_x, bleed_y = BLEED
    plate_size = (width + 2 * bleed_x, height + 2 * bleed_y)
    if room_id in SHAFT_ROOMS:
        centering = (0.67, 0.5) if room_id == "S4" else (0.5, 0.5)
        output = ImageOps.fit(painting, plate_size, Image.Resampling.LANCZOS, centering=centering)
    else:
        floor_fraction, floor_y = FLOOR_LINES[room_id]
        split = round(painting.height * floor_fraction)
        rendered_floor = floor_y + bleed_y
        output = Image.new("RGB", plate_size)
        ceiling = painting.crop((0, 0, painting.width, split))
        floor = painting.crop((0, split, painting.width, painting.height))
        output.paste(ceiling.resize((plate_size[0], rendered_floor), Image.Resampling.LANCZOS))
        output.paste(floor.resize((plate_size[0], plate_size[1] - rendered_floor), Image.Resampling.LANCZOS),
                     (0, rendered_floor))
    return palette(ImageEnhance.Color(output).enhance(1.10), 96)


def pixel_prop(prop, height, max_width, brightness):
    scale = min(height / prop.height, max_width / prop.width)
    size = (max(1, round(prop.width * scale)), max(1, round(prop.height * scale)))
    prop = prop.resize(size, Image.Resampling.LANCZOS)
    alpha = prop.getchannel("A").point(lambda value: 255 if value >= 148 else 0)
    rgb = palette(ImageEnhance.Brightness(prop.convert("RGB")).enhance(brightness), 64)
    output = Image.new("RGBA", prop.size)
    output.paste(rgb, mask=alpha)
    output.putalpha(alpha)
    return output


def cutout_layer(prop, positions, size, max_width, brightness, shadows=False):
    bleed_x, bleed_y = BLEED
    layer = Image.new("RGBA", (size[0] + 2 * bleed_x, size[1] + 2 * bleed_y))
    for x, y, height, *mirror in positions:
        sprite = pixel_prop(prop, height, max_width, brightness)
        if mirror:
            sprite = ImageOps.mirror(sprite)
        left = x + bleed_x - sprite.width // 2
        foot = y + bleed_y
        if shadows:
            shade = Image.new("RGBA", (sprite.width, 9))
            pen = ImageDraw.Draw(shade)
            pen.ellipse((0, 0, sprite.width - 1, 8), fill=(12, 13, 20, 40))
            pen.ellipse((2, 1, sprite.width - 3, 6), fill=(12, 13, 20, 84))
            layer.alpha_composite(shade, (left, foot - 4))
        layer.alpha_composite(sprite, (left, foot - sprite.height))
    return layer


def build(sheets, output, rooms):
    seams = {"01": "heaven", "07": "mortal", "11": "abyss"}
    for room_id in rooms:
        size = WIDE_SIZE if room_id in WIDE_ROOMS else SHAFT_SIZE if room_id in SHAFT_ROOMS else ROOM_SIZE
        painting, mid_prop, near_prop = unpack_sheet(sheets / (room_id + ".png"))
        folder = output / room_id
        folder.mkdir(parents=True, exist_ok=True)
        middle, near = PLACEMENTS[room_id]
        backplate(painting, size, room_id).save(folder / "far.png")
        cutout_layer(mid_prop, middle, size, round(size[0] * 0.72), 0.95,
                     shadows=room_id not in SHAFT_ROOMS).save(folder / "middle.png")
        # near 层压在画面最前面，脚下需要接触阴影才不"插进地里"；
        # 阴影由 art_pipeline/add_near_shadows.py 按落脚列后处理补上，重生成后要再跑一次。
        cutout_layer(near_prop, near, size, 164, 0.72).save(folder / "near.png")
        if room_id in seams:
            seam = pixel_prop(near_prop, 360, 180, 0.62).resize((64, 360), Image.Resampling.NEAREST)
            seam.save(output / ("seam_" + seams[room_id] + ".png"))
        print(room_id, painting.size, mid_prop.size, near_prop.size, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sheets", type=Path, help="directory of generated sheets named by room ID")
    parser.add_argument("--output", type=Path,
                        default=Path(__file__).resolve().parents[1] / "assets/descent/parallax")
    parser.add_argument("--rooms", nargs="+", choices=tuple(PLACEMENTS), default=tuple(PLACEMENTS))
    args = parser.parse_args()
    build(args.sheets, args.output, args.rooms)
