"""Prepare the generated bridge, stair and stone artwork for the game."""

import argparse
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageOps

from build_descent_parallax import BLEED, ROOM_SIZE, SHAFT_SIZE, palette, pixel_prop


ASSETS = Path(__file__).resolve().parents[1] / "assets/descent"
RESAMPLE = Image.Resampling.LANCZOS


def stair_background(source):
    painting = Image.open(source).convert("RGB")
    width = ROOM_SIZE[0] + 2 * BLEED[0]
    height = ROOM_SIZE[1] + 2 * BLEED[1]
    # Match the bottom of the painted doorway to the upper landing at world y=128.
    source_sill = round(painting.height * 0.466)
    sill = BLEED[1] + 128
    background = Image.new("RGB", (width, height))
    upper = painting.crop((0, 0, painting.width, source_sill))
    lower = painting.crop((0, source_sill, painting.width, painting.height))
    background.paste(upper.resize((width, sill), RESAMPLE))
    background.paste(lower.resize((width, height - sill), RESAMPLE), (0, sill))
    return palette(background, 128)


def stone_atlases(source, output):
    stone = Image.open(source).convert("RGB")
    atlas = Image.new("RGB", (160, 48))
    for index, (top, bottom) in enumerate(((0.042, 0.305), (0.305, 0.755), (0.527, 1.0))):
        course = stone.crop((0, round(stone.height * top), stone.width, round(stone.height * bottom)))
        atlas.paste(course.resize((atlas.width, 16), RESAMPLE), (0, index * 16))
    earth = ImageEnhance.Color(atlas).enhance(0.70)
    palette(earth, 80).save(output / "stone_mortal.png")
    value = ImageOps.grayscale(atlas)
    for realm, colors in {
        "heaven": ("#252f3e", "#a7b0b5", "#eee0bb"),
        "abyss": ("#170e23", "#604155", "#a87f74"),
    }.items():
        tones = ImageOps.colorize(value, colors[0], colors[2], colors[1],
                                 blackpoint=14, whitepoint=190, midpoint=102)
        palette(tones, 72).save(output / f"stone_{realm}.png")


def chasm(wall_path, region, tint):
    deep_wall = Image.open(wall_path).convert("RGB")
    wall = deep_wall.crop(region).resize((256, 96), RESAMPLE)
    pixels = np.asarray(wall, dtype=float)
    # The masonry starts in shadow under the ledge and recedes into the shaft.
    depth = np.linspace(0, 1, wall.height)
    brightness = np.interp(depth, [0, 0.10, 0.56, 1], [0.03, 0.25, 0.58, 0.20])
    edges = np.minimum(np.arange(wall.width), np.arange(wall.width)[::-1])
    edge_light = np.interp(edges, [0, 2, 12, 48], [0.20, 0.38, 1.0, 0.86])
    visibility = brightness[:, None, None] * edge_light[None, :, None]
    return palette(Image.fromarray((pixels * visibility + np.array(tint) * (1 - visibility))
                                   .astype(np.uint8)), 64)


def shifted_cutout(room, layer, offset, start=0):
    source = Image.open(ASSETS / "parallax" / room / f"{layer}.png").convert("RGBA")
    result = Image.new("RGBA", source.size)
    if start:
        result.alpha_composite(source.crop((0, 0, start, source.height)))
    moved = source.crop((start, 0, source.width, source.height))
    result.alpha_composite(moved, (start + offset, 0))
    return result


def balcony_pillars():
    source = Image.open(ASSETS / "parallax/S4/near.png").convert("RGBA")
    top = source.getbbox()[1]
    extended_top = BLEED[1] + 424
    pillars = source.crop((0, top, source.width, source.height))
    extended = pillars.resize((source.width, source.height - extended_top), Image.Resampling.NEAREST)
    result = Image.new("RGBA", source.size)
    result.alpha_composite(extended, (0, extended_top))
    return result


def shaft_walls(upper_source, lower_source, output):
    size = tuple(extent + 2 * bleed for extent, bleed in zip(SHAFT_SIZE, BLEED))
    for source, name in ((upper_source, "shaft_upper.png"), (lower_source, "shaft_lower.png")):
        wall = Image.open(source).convert("RGB")
        palette(ImageOps.fit(wall, size, RESAMPLE), 128).save(output / name)


def build(gate_source, stair_source, stone_source, clinic_source, doorway_source, shaft_sources=None):
    output = ASSETS / "details"
    output.mkdir(exist_ok=True)
    if shaft_sources:
        shaft_walls(*shaft_sources, output)
    gate = Image.open(gate_source).convert("RGBA")
    pixel_prop(gate.crop(gate.getbbox()), 286, 224, 0.88).save(output / "sealed_gate.png")
    doorway = Image.open(doorway_source).convert("RGBA")
    pixel_prop(doorway.crop(doorway.getbbox()), 96, 83, 0.88).save(output / "stair_doorway.png")
    stair_background(stair_source).save(output / "upper_stair.png")
    clinic = Image.open(clinic_source).convert("RGB")
    plate_size = tuple(extent + 2 * bleed for extent, bleed in zip(ROOM_SIZE, BLEED))
    palette(ImageOps.fit(clinic, plate_size, RESAMPLE), 128).save(output / "clinic.png")
    stone_atlases(stone_source, output)
    chasm(output / "shaft_upper.png", (75, 400, 671, 830), (14, 25, 38)).save(output / "chasm_heaven.png")
    chasm(output / "shaft_lower.png", (180, 330, 800, 805), (16, 13, 25)).save(output / "chasm_mortal.png")
    shifted_cutout("02", "middle", 45, start=512).save(output / "middle_02.png")
    shifted_cutout("07", "near", -106).save(output / "near_07.png")
    shifted_cutout("08", "middle", 137).save(output / "middle_08.png")
    shifted_cutout("08", "near", 550).save(output / "near_08.png")
    balcony_pillars().save(output / "near_S4.png")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gate", type=Path, help="transparent bridge gate source")
    parser.add_argument("stairs", type=Path, help="redrawn short stair background")
    parser.add_argument("stone", type=Path, help="stone cross-section source")
    parser.add_argument("clinic", type=Path, help="redrawn clinic background")
    parser.add_argument("doorway", type=Path, help="transparent stair passage source")
    parser.add_argument("--shaft-walls", nargs=2, type=Path, metavar=("UPPER", "LOWER"),
                        help="redrawn upper and lower shaft walls")
    args = parser.parse_args()
    build(args.gate, args.stairs, args.stone, args.clinic, args.doorway, args.shaft_walls)
