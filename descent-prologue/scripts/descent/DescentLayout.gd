extends RefCounted
## Origins and collision dimensions are in the 640 × 360 logical game space.
const ID := "descent"
const SCENE := "res://scenes/levels/Descent.tscn"
const TILE := 16
const FLOOR := 288
const FOUNDATION_DEPTH := 80
const CHECKPOINT_HEIGHT := 17
const GATE_REACH := 52.0
const ROOM_WIDTH := 640
const PASSAGE_WIDTH := 448
const ROOM_STRIDE := ROOM_WIDTH + PASSAGE_WIDTH
const TREASURY_DOOR_X := 2 * ROOM_STRIDE + ROOM_WIDTH
const PASSAGE_DOOR_OFFSET := 64
const PASSAGE_DOOR_THICKNESS := 16
const NAVE_GAP := Vector2(320, 512)
const PASSAGE_BLEND := 72
const WIDE_WIDTH := 840
const SHAFT_ENTRY := Rect2(0, 96, 160, 16)
const SHAFT_ENTRY_X := 72
const SHAFT_FLOOR := Rect2(0, 688, ROOM_WIDTH, 32)
const SHAFT_RADIUS := 170.0
const SHAFT_TURNS := 3
const SHAFT_SHRINE_DOOR := Vector2(ROOM_WIDTH * 0.5 + SHAFT_RADIUS,
    (SHAFT_ENTRY.position.y + SHAFT_FLOOR.position.y) * 0.5)
const NAMES := {
    "01": "走廊", "02": "教堂", "03": "赐器室", "04": "医室",
    "05": "长街", "06": "剧院", "07": "工坊", "08": "诊所",
    "09": "赌坊", "10": "斗兽场", "11": "祭坛", "12": "解剖剧场",
    "B1": "化神桥外", "bridge_gate": "桥门", "B2": "王座 · 镜 · 剑",
    "S1": "螺旋竖井 · 上段", "S2": "螺旋竖井 · 下段",
    "S3": "短梯", "S4": "半圈平台",
    "E1": "成神", "E2": "入魔", "E3": "逐神终焉",
    "01_02": "白石回廊", "02_03": "断拱廊", "03_04": "侧窗廊",
    "05_06": "避雨门廊", "06_07": "货运后廊", "07_08": "检修断桥",
    "09_10": "铁栅廊", "10_11": "裂石栈道", "11_12": "地窖前廊",
}
const REALMS := {
    "heaven": "天界", "mortal": "凡间", "abyss": "冥域",
    "bridge": "化神桥", "return": "回桥", "shaft": "螺旋竖井",
}
const PALETTE := {
    "heaven": Color("#e2ce99"), "mortal": Color("#f4c16b"),
    "abyss": Color("#ed9d8d"), "bridge": Color("#d7e4df"),
    "shaft": Color("#e4b691"), "return": Color("#e4b691"),
}
const CHAPTER := {
    "heaven": ["01", "02", "03", "04"],
    "mortal": ["05", "06", "07", "08"],
    "abyss": ["09", "10", "11", "12"],
}
const BROKEN_PASSAGES := {
    "02_03": {"gap": Vector2(96, 352), "steps": [Rect2i(144, 272, 64, 16), Rect2i(240, 256, 64, 16)]},
    "07_08": {"gap": Vector2(64, 384), "steps": [Rect2i(128, 272, 64, 16), Rect2i(240, 256, 64, 16)]},
    "10_11": {"gap": Vector2(96, 368), "steps": [Rect2i(144, 256, 64, 16), Rect2i(256, 272, 64, 16)]},
}
const FAR := {"heaven": "F1", "mortal": "F2", "abyss": "F3", "bridge": "F_bridge"}
const ROOMS := ["B1", "S3", "heaven", "S1", "S4", "mortal", "S2", "abyss",
    "return", "bridge_gate"]


static func build(key: String, entry: String) -> Dictionary:
    var row: Array = CHAPTER.get(key, [])
    var art: Array = row if not row.is_empty() else [key if key != "return" else "S3"]
    var realm := key if not row.is_empty() else "bridge"
    var material := realm
    var width := ROOM_WIDTH + ROOM_STRIDE * maxi(row.size() - 1, 0)
    var height := 360
    var spawn := Vector2(72, FLOOR - 18)
    var ground: Array = []
    var walls: Array = []
    var routes: Array = []
    var enemies: Array = []
    var checkpoints: Array = []
    var items: Array = []
    var signs: Array = []
    var hidden: Array = []
    var spiral := false
    var passages: Array = []
    var floor_gap := Vector2.ZERO
    var ending := ""
    var ending_message := ""
    match key:
        "B1":
            width = WIDE_WIDTH
            spawn.x = 420
            ground = [_rect(0, FLOOR, 848, 32)]
            routes = [_gate(796, FLOOR, "S3", "", "W  走上短梯", 44.0)]
            signs = [_label(422, 222, "A / D 移动   空格跳跃   J 攻击"), _label(654, 214, "短梯  →")]
        "bridge_gate":
            width = WIDE_WIDTH
            art = ["B1"]
            # The sealed gate is solid ground so the wall-climb ability cannot scale it.
            ground = [_rect(0, FLOOR, 848, 32), _rect(608, 0, 48, FLOOR)]
            checkpoints = [_checkpoint("桥外石阶", 164, FLOOR)]
            routes = [_gate(558, FLOOR, "", "", "W  查看桥门", 86.0)]
            ending = "序章完"
            ending_message = "门缝里透出天光。你停在化神桥外。"
        "S3", "return":
            width = ROOM_WIDTH
            realm = "mortal"
            material = "mortal"
            ground = [_rect(0, FLOOR, 160, 32), _rect(480, 128, 160, 32)]
            for step in range(10):
                ground.append(_rect(160 + step * 32, 272 - step * 16, 32, 48))
            routes = [_gate(567, 128, "heaven", "", "W  进入天界", 113.0)] if key == "S3" else [
                _gate(567, 128, "bridge_gate", "", "W  返回化神桥", 113.0)]
            signs = [_label(116, 233, "空格  跳上石阶")]
        "heaven":
            spawn.x = 2472
            ground = [_rect(1296, 224, 96, 16), _rect(1712, 224, 96, 16)]
            floor_gap = NAVE_GAP + Vector2.ONE * ROOM_STRIDE
            items = [_item("double_jump", 1655, 259)]
            checkpoints = [_checkpoint("白石医室", 2382, FLOOR), _checkpoint("玫瑰窗", 814, FLOOR)]
            enemies = [_enemy(1850, 1720, 1889), _enemy(646, 555, 727), _enemy(363, 275, 459)]
            routes = [_gate(119, FLOOR, "S1", "", "W  下行竖井", 46.0)]
            signs = [_label(2290, 166, "←  从左侧下行"), _label(211, 234, "←  下行竖井")]
        "mortal":
            ground = [_rect(224, 224, 96, 16), _rect(608, 224, 96, 16),
                _rect(992, 224, 112, 16), _rect(1424, 224, 128, 16)]
            checkpoints = [_checkpoint("雨巷", 140, FLOOR), _checkpoint("钟表台", 1610, FLOOR)]
            items = [_item("dash", 1512, 262)]
            enemies = [_enemy(410, 315, 548), _enemy(927, 815, 1000), _enemy(2285, 2214, 2400)]
            routes = [_gate(2074, FLOOR, "S2", "", "W  下行竖井", 58.0)]
        "abyss":
            spawn.x = 2483
            ground = [_rect(1968, 224, 96, 16),
                _rect(896, 224, 96, 16), _rect(432, 224, 112, 16), _rect(336, 176, 96, 16)]
            walls.append(_rect(1248, 128, 32, 160))
            checkpoints = [_checkpoint("冷光", 2367, FLOOR), _checkpoint("黑石祭坛", 1425, FLOOR)]
            items = [_item("wall_climb", 1975, 263)]
            enemies = [_enemy(2220, 2140, 2280), _enemy(1664, 1540, 1725),
                _enemy(890, 780, 1050), _enemy(240, 167, 328)]
            hidden = [{"id": "green_seal", "position": [366, 155], "size": [48, 32], "title": "余烬印记"}]
            signs = [_label(176, 229, "←  回桥")]
            routes = [_gate(57, FLOOR, "return", "", "W  沿石阶回桥", 106.0)]
        "S1", "S2":
            width = ROOM_WIDTH
            height = 720
            realm = "shaft"
            material = "heaven" if key == "S1" else "abyss"
            spawn = Vector2(SHAFT_ENTRY_X, 77)
            spiral = true
            if key == "S1":
                if entry == "landing":
                    spawn = SHAFT_SHRINE_DOOR - Vector2(0, CHECKPOINT_HEIGHT)
                routes = [_gate(int(SHAFT_SHRINE_DOOR.x), int(SHAFT_SHRINE_DOOR.y), "S4", "", "W 进入存档平台"),
                    _gate(612, 688, "mortal", "", "W  进入凡间", 122.0)]
            else:
                routes = [_gate(72, 688, "abyss", "", "W  进入冥域", 105.0)]
            signs = [_label(178, 35, "D 沿螺旋下行 · A 返回")]
        "S4":
            width = ROOM_WIDTH
            height = 720
            realm = "shaft"
            spawn = Vector2(146, 558)
            ground = [_rect(80, 576, 480, 32)]
            walls = [_rect(64, 432, 16, 144), _rect(560, 432, 16, 144)]
            checkpoints = [_checkpoint("半圈平台", 306, 576)]
            routes = [_gate(378, 576, "S1", "landing", "W 返回竖井")]
        "B2":
            width = WIDE_WIDTH
            ground = [_rect(0, FLOOR, 848, 48)]
            routes = [_gate(226, FLOOR, "E1", "", "W 王座"),
                _gate(420, FLOOR, "E2", "", "W 镜"),
                _gate(614, FLOOR, "E3", "", "W 剑")]
            signs = [_label(226, 69, "王座"), _label(420, 69, "镜"), _label(614, 69, "剑")]
            if entry == "return":
                spawn.x = 420
        "E1", "E2", "E3":
            width = WIDE_WIDTH
            realm = "heaven" if key == "E1" else "abyss"
            material = realm
            ground = [_rect(0, FLOOR, 848, 32)]
            if key == "E3":
                ground = [_rect(192, FLOOR, 464, 16)]
                spawn.x = 239
            ending = NAMES[key]
            ending_message = "你已作出选择。"
            routes = [_gate(420, FLOOR, "", "", "W 确认结局"),
                _gate(249 if key == "E3" else 75, FLOOR, "B2", "return", "W 返回三扇门")]
    if not row.is_empty():
        spawn.x = chapter_x(spawn.x)
        for tiles: Array in ground + walls:
            tiles[0] = int(chapter_x(tiles[0] * TILE)) / TILE
        for point: Dictionary in checkpoints + items + enemies + signs + hidden:
            point["position"][0] = chapter_x(point["position"][0])
        for enemy: Dictionary in enemies:
            for limit in 2:
                enemy["patrol"][limit] = chapter_x(enemy["patrol"][limit])
        for route: Dictionary in routes:
            route["x"] = chapter_x(route["x"])
        _build_chapter_floors(row, floor_gap, ground, passages)
        for passage: Dictionary in passages:
            var gap: Vector2 = passage["gap"]
            if gap != Vector2.ZERO:
                var x := gap.x - 34.0 if key == "mortal" else gap.y + 34.0
                signs.append(_label(int(x), 233, "空格  跳过石台"))
        if key == "abyss":
            signs.append(_label(int(chapter_x(1248)) + 80, 166, "按住 A + W 攀墙"))
    if key == "heaven":
        routes.append(_passage_door(-1, "W  前往侧窗廊"))
        routes.append(_passage_door(1, "W  返回赐器室"))
    return {
        "id": ID, "tilemap": SCENE, "section": key, "entry": entry, "realm": realm,
        "material": material, "art": art, "width": width, "height": height, "tile_size": TILE,
        "camera_bounds": [0, 0, width, height], "spawn": [spawn.x, spawn.y],
        "side_bounds": Vector2(0, width),
        "spiral": spiral,
        "fall_y": height + 18, "ground": ground, "walls": walls, "checkpoints": checkpoints,
        "floor_gap": floor_gap, "passages": passages,
        "enemies": enemies, "items": items, "signs": signs, "hidden_regions": hidden,
        "routes": routes, "ending": ending, "ending_message": ending_message,
    }


static func chapter_x(x: float) -> float:
    var room := clampi(floori(x / ROOM_WIDTH), 0, 3)
    return x + room * PASSAGE_WIDTH


static func _build_chapter_floors(row: Array, floor_gap: Vector2, ground: Array, passages: Array) -> void:
    for index in row.size():
        var start := index * ROOM_STRIDE
        var end := start + ROOM_WIDTH
        if start < floor_gap.x and floor_gap.y < end:
            _banks(ground, start, end, floor_gap)
        else:
            ground.append(_rect(start, FLOOR, ROOM_WIDTH, FOUNDATION_DEPTH))
        if index == row.size() - 1:
            break
        var id := "%s_%s" % [row[index], row[index + 1]]
        var passage := {"id": id, "x": end, "gap": Vector2.ZERO, "steps": []}
        var breach: Dictionary = BROKEN_PASSAGES.get(id, {})
        if breach.is_empty():
            ground.append(_rect(end, FLOOR, PASSAGE_WIDTH, FOUNDATION_DEPTH))
        else:
            var gap: Vector2 = breach["gap"] + Vector2.ONE * end
            passage["gap"] = gap
            _banks(ground, end, end + PASSAGE_WIDTH, gap)
            for step: Rect2i in breach["steps"]:
                var at := step.position + Vector2i(end, 0)
                var tiles := _rect(at.x, at.y, step.size.x, step.size.y)
                ground.append(tiles)
                passage["steps"].append(Rect2i(at, step.size))
        passages.append(passage)


static func _banks(ground: Array, start: int, end: int, gap: Vector2) -> void:
    ground.append(_rect(start, FLOOR, int(gap.x) - start, FOUNDATION_DEPTH))
    ground.append(_rect(int(gap.y), FLOOR, end - int(gap.y), FOUNDATION_DEPTH))


static func _rect(x: int, y: int, w: int, h: int) -> Array:
    var grid := Vector4i(x, y, w, h) / Vector4i(TILE, TILE, TILE, TILE)
    return [grid.x, grid.y, grid.z, grid.w]


static func _gate(x: int, floor_y: int, target: String, entry: String, hint: String,
        prompt_height := 76.0) -> Dictionary:
    return {"x": x, "floor": floor_y, "target": target, "entry": entry, "hint": hint,
        "prompt_height": prompt_height}


static func _passage_door(side: int, hint: String) -> Dictionary:
    var route := _gate(TREASURY_DOOR_X + side * PASSAGE_DOOR_OFFSET, FLOOR, "heaven", "", hint, 138.0)
    route["arrival_x"] = TREASURY_DOOR_X - side * PASSAGE_DOOR_OFFSET
    return route


static func _label(x: int, y: int, title: String) -> Dictionary:
    return {"position": [x, y], "text": title}


static func _checkpoint(id: String, x: int, floor_y: int) -> Dictionary:
    return {"id": id, "position": [x, floor_y - CHECKPOINT_HEIGHT]}


static func _item(id: String, x: int, y: int) -> Dictionary:
    return {"ability": id, "id": id + "_unlock", "position": [x, y]}


static func _enemy(x: int, left: int, right: int) -> Dictionary:
    return {"type": "BasicEnemy", "position": [x, FLOOR - 20], "patrol": [left, right]}
