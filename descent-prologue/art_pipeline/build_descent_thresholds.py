"""Draw stairs, jambs and rail openings at the scale of the room paintings."""

from random import Random

from PIL import Image, ImageColor, ImageDraw, ImageOps

from build_descent_art import ASSETS


DETAILS = ASSETS / "details"


def save(image, name):
    image.save(DETAILS / f"{name}.png", optimize=True)


def tone(color, delta):
    return tuple(max(0, min(255, value + delta)) for value in ImageColor.getrgb(color))


def stairs(name, size, colors, treads):
    """Paint the front edges and shadowed risers of a descending flight."""
    image = Image.new("RGBA", size)
    draw = ImageDraw.Draw(image)
    dark, riser, tread, lip = colors
    for index, (left, y, right) in enumerate(treads):
        if index:
            rear_left, rear_y, rear_right = treads[index - 1]
            draw.polygon([(rear_left, rear_y + 2), (rear_right, rear_y + 2),
                          (right, y), (left, y)], fill=tone(tread, index * 3))
            draw.line([(left, y), (right, y)], fill=tone(lip, index * 2))
        draw.line([(left, y + 1), (right, y + 1)], fill=riser)
        draw.line([(left, y + 2), (right, y + 2)], fill=dark)
    first, last = treads[0], treads[-1]
    for x0, x1 in ((first[0], last[0]), (first[2], last[2])):
        draw.line([(x0, first[1]), (x1, last[1] + 2)], fill=riser, width=2)
    alpha = image.getchannel("A")
    random = Random(size[0])
    for _ in range(image.width * image.height // 15):
        x, y = random.randrange(image.width), random.randrange(image.height)
        color = image.getpixel((x, y))
        if color[3]:
            delta = random.choice((-9, -5, 4, 7))
            draw.line([(x, y), (x + random.randrange(1, 5), y)],
                      fill=tone("#%02x%02x%02x" % color[:3], delta))
    image.putalpha(alpha)
    save(image, name)


def short_stair():
    """Bring the painted arch into frame while holding its sill on the top tread."""
    with Image.open(DETAILS / "upper_stair.png") as source:
        width, height = source.size
        columns = (0, 648, 730, 832, width)
        samples = (0, 648, 782, 884, width)
        sill = 208
        mesh = []
        for col in range(len(columns) - 1):
            box = (columns[col], 0, columns[col + 1], sill)
            left, right = samples[col:col + 2]
            corners = (left, 0, left, sill, right, sill, right, 0)
            mesh.append((box, corners))
        upper = source.convert("RGB").transform((width, sill), Image.Transform.MESH, mesh)
        upper = upper.crop((0, 26, width, sill)).resize((width, 128), Image.Resampling.NEAREST)
        painting = source.convert("RGB")
        painting.paste(upper, (0, 80))
        save(painting, "short_stair")


def bridge_stair():
    image = Image.new("RGBA", (88, 39))
    draw = ImageDraw.Draw(image)
    draw.polygon([(5, 37), (24, 24), (87, 8), (87, 34), (55, 38)], fill="#5f7885")
    draw.polygon([(18, 35), (37, 22), (87, 8), (87, 27), (49, 37)], fill="#e2cba4")
    draw.line([(5, 37), (24, 24), (87, 8)], fill="#fff0c8", width=2)
    random = Random(88)
    for x in range(37, 90, 9):
        y = 22 - (x - 34) // 4
        draw.line([(x, y), (x + 11, y + 15)], fill=tone("#a69079", random.randint(-7, 8)))
        draw.line([(x + 2, y + 1), (x + 11, y + 13)], fill="#fae4bf")
        draw.line([(x + 4, y + 5), (x + 6, y + 8)], fill="#cbb592")
    for x, y in ((24, 24), (54, 17), (83, 9)):
        draw.polygon([(x, y), (x, y - 15), (x + 5, y - 16),
                      (x + 6, y - 1)], fill="#9e998b")
        draw.line([(x, y - 15), (x, y - 2)], fill="#e8d4aa")
    draw.line([(24, 9), (87, 0)], fill="#a8967f", width=4)
    draw.line([(24, 7), (87, 0)], fill="#e8d4aa", width=2)
    draw.line([(47, 11), (50, 16)], fill="#b3a38d", width=2)
    draw.line([(70, 7), (73, 11)], fill="#b3a38d", width=2)
    save(image, "bridge_stair")


def bridge_gate_wall():
    """Continue the bridgehead behind the ornate gate's right buttress."""
    size = (116, 288)
    shape = [(0, 101), (29, 101), (29, 84), (47, 84), (47, 60),
             (71, 60), (71, 40), (90, 40), (90, 23), (116, 23), (116, 288), (0, 288)]
    mask = Image.new("L", size)
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    image = Image.new("RGBA", size, "#63757e")
    draw = ImageDraw.Draw(image)
    random = Random(41)
    for y in range(18, size[1], 15):
        for x in range(-25 + y % 2 * 13, size[0], 27):
            shade = random.randint(-7, 8) - max(x, 0) // 15
            draw.rectangle((x, y, x + 26, y + 13), fill=tone("#77838a", shade))
            draw.line([(x + 1, y + 1), (x + 24, y + 1)], fill=tone("#9c9f9a", shade))
            draw.line([(x + 25, y + 2), (x + 25, y + 12)], fill=tone("#647481", shade))
            for _ in range(7):
                at = (x + random.randrange(1, 19), y + random.randrange(3, 12))
                draw.line([at, (at[0] + random.randrange(1, 5), at[1])],
                          fill=tone("#77838a", shade + random.choice((-9, -5, 6))))
    for x in (78, 110):
        draw.rectangle((x, 30, x + 8, 276), fill="#6c7982")
        draw.line([(x, 30), (x, 276)], fill="#a2a49a", width=2)
    for y, height in ((91, 4), (170, 4), (249, 4), (267, 7), (280, 8)):
        draw.rectangle((0, y, size[0], y + height), fill="#536576")
        draw.line([(0, y), (size[0], y)], fill="#a5a699", width=2)
    draw.line(shape[:-3], fill="#c0b59d", width=2)
    image.putalpha(mask)
    save(image, "bridge_gate_wall")


def shaft_recess(name, height, width, entry, upper=False):
    image = Image.new("RGBA", (width + 12, height))
    center = image.width // 2
    arch_height = 29 if entry else 34
    edge = 6
    jamb = center - width // 2
    foot = height - 2

    def arch(inset):
        x = jamb + inset
        y = 1 + inset
        return [(x, foot), (x, arch_height), (x + 3, arch_height - 9),
                (x + 9, arch_height - 18), (center - 8, y + 6),
                (center, y), (center + 8, y + 6), (image.width - x - 10, arch_height - 18),
                (image.width - x - 4, arch_height - 9), (image.width - x - 1, arch_height),
                (image.width - x - 1, foot)]

    mask = Image.new("L", image.size)
    ImageDraw.Draw(mask).polygon(arch(0), fill=255)
    if upper:
        wall, sample = "shaft_upper.png", (232, 90)
        outline, dark, recess, bevel = "#817f65", "#18272c", "#4b5045", "#424137"
        inset_line, crown_joint, side_joint = "#18272c", "#263031", "#293437"
        sill, tread = "#575744", "#979275"
    else:
        wall, sample = "shaft_lower.png", (243, 98) if entry else (222, 638)
        outline, recess = ("#632331", "#432633") if entry else ("#482138", "#362638")
        dark, bevel = "#110a17", "#3a1523"
        inset_line, crown_joint, side_joint = "#240e1a" if entry else "#301b2b", "#2c1020", "#23101b"
        sill, tread = "#39313a", "#75636a"
    with Image.open(DETAILS / wall) as source:
        stone = source.crop((*sample, sample[0] + image.width, sample[1] + height)).convert("RGBA")
    stone.putalpha(mask)
    image.alpha_composite(stone)
    draw = ImageDraw.Draw(image)
    draw.line(arch(0), fill=outline, width=2)
    opening = Image.new("L", image.size)
    ImageDraw.Draw(opening).polygon(arch(edge), fill=255)
    passage = ImageOps.colorize(ImageOps.grayscale(stone), dark, recess)
    passage.putalpha(opening)
    image.alpha_composite(passage)
    draw.polygon([(jamb + edge, arch_height), (jamb + edge + 5, arch_height + 9),
                  (jamb + edge + 7, foot - 10), (jamb + edge, foot)], fill=bevel)
    draw.line(arch(edge), fill=inset_line, width=2)
    for x, y in arch(2)[2:9]:
        offset = -4 if x < center else 4
        draw.line([(x, y), (x + offset, y + 4)], fill=crown_joint)
    for y in range(arch_height + 5, foot - 2, 12):
        draw.line([(jamb, y), (jamb + edge, y - 1)], fill=side_joint)
        draw.line([(image.width - jamb - edge, y - 2), (image.width - jamb - 1, y)], fill=side_joint)
    draw.polygon([(center - 11, foot - 8), (center + 11, foot - 8),
                  (center + 19, foot), (center - 19, foot)], fill=sill)
    draw.line([(center - 18, foot), (center + 18, foot)], fill=tread)
    save(image, name)


def gambling_recess():
    """Fit a timber-lined doorway between the wall's existing vertical trim."""
    image = Image.new("RGBA", (58, 112))
    draw = ImageDraw.Draw(image)
    draw.polygon([(8, 79), (8, 19), (12, 11), (21, 5), (31, 2), (41, 7),
                  (48, 16), (48, 82), (40, 87), (11, 87)], fill="#2d2528")
    draw.polygon([(12, 82), (12, 21), (17, 13), (26, 9), (32, 8), (40, 13),
                  (44, 21), (44, 82)], fill="#1b2630")
    draw.polygon([(18, 80), (18, 29), (22, 21), (31, 15), (39, 20),
                  (44, 29), (44, 80)], fill="#101923")
    draw.line([(20, 75), (20, 32), (26, 23), (34, 18)], fill="#2b3234")
    for y in (41, 53, 64):
        draw.line([(21, y), (38, y - 2)], fill="#18232c")
    draw.line([(9, 78), (9, 20), (13, 12), (21, 7), (31, 3), (41, 8), (47, 17),
               (47, 80)], fill="#5b423b", width=2)
    draw.line([(13, 76), (13, 22), (18, 14), (27, 10)], fill="#7b5441")
    draw.polygon([(19, 76), (39, 76), (46, 83), (12, 83)], fill="#3a383a")
    draw.line([(12, 84), (46, 84)], fill="#615045")
    draw.polygon([(12, 85), (46, 85), (53, 109), (5, 109)], fill="#1b252a48")
    save(image, "gambling_recess")


def balcony_rail():
    """Open a span and reuse the original endposts against the dark central arch."""
    with Image.open(ASSETS / "cutouts/S4_middle.png") as source:
        rail = source.convert("RGBA")
    cap_width = 32
    left_cap = rail.crop((0, 0, cap_width, rail.height))
    right_cap = rail.crop((rail.width - cap_width, 0, rail.width, rail.height))
    left_end, right_start = 174, 263
    rail.paste((0, 0, 0, 0), (left_end, 0, right_start, rail.height))
    rail.alpha_composite(right_cap, (left_end - right_cap.width, 0))
    rail.alpha_composite(left_cap, (right_start, 0))
    rail.paste(right_cap.crop((cap_width - 11, 0, cap_width, rail.height)), (left_end - 11, 0))
    rail.paste(left_cap.crop((0, 0, 11, rail.height)), (right_start, 0))
    save(rail, "balcony_open_rail")


if __name__ == "__main__":
    bridge_stair()
    bridge_gate_wall()
    short_stair()
    stairs("cloister_stair", (85, 29), ("#233f52", "#4a6e7e", "#6e9aa8", "#b7c1b2"),
           [(23, 2, 61), (20, 6, 64), (16, 11, 68), (10, 17, 74), (4, 25, 80)])
    stairs("clinic_stair", (94, 55), ("#0c1d21", "#172d31", "#172e33", "#2c413e"),
           [(33, 7, 63), (29, 12, 66), (24, 19, 70), (18, 28, 76), (11, 39, 82), (3, 52, 90)])
    stairs("shaft_landing_sill", (50, 14), ("#192c2c", "#3d5148", "#4a6255", "#698273"),
           [(10, 0, 38), (7, 4, 41), (4, 11, 45)])
    stairs("shaft_exit_sill", (50, 28), ("#142729", "#344c48", "#415c56", "#69857b"),
           [(11, 1, 38), (9, 5, 40), (7, 10, 42), (5, 17, 44), (3, 25, 46)])
    shaft_recess("lower_shaft_entry", 86, 55, True)
    shaft_recess("lower_shaft_exit", 101, 64, False)
    shaft_recess("upper_shaft_entry", 86, 56, True, upper=True)
    gambling_recess()
    balcony_rail()
