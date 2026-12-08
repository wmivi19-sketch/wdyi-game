extends Node2D
## Convert JSON rectangles to two TileMapLayers with disjoint collision masks.
const Constants = preload("res://scripts/utils/Constants.gd")
static var _tile_sets: Dictionary[String, TileSet] = {}

func build(data: Dictionary) -> void:
    var size := int(data["tile_size"])
    var texture: Texture2D
    var material: String = data.get("material", "")
    if material == "bridge":
        material = "heaven"
    if not material.is_empty() and (not data["ground"].is_empty() or not data["walls"].is_empty()):
        texture = load("res://assets/descent/details/stone_%s.png" % material)
    _fill($Ground, data["ground"], size, Constants.GROUND, Color("#24394a"), Color("#4d7885"), texture)
    _fill($Walls, data["walls"], size, Constants.WALL, Color("#41304c"), Color("#ad669b"), texture)
    if data.has("side_bounds"):
        _add_side_bounds(data["side_bounds"])
    # These sections draw their solid surfaces directly in the scenery.
    $Ground.visible = data.get("section") not in [
        "heaven", "mortal", "abyss", "B1", "bridge_gate", "B2", "E1", "E2", "E3", "S3", "return", "S4",
    ]
    $Walls.visible = data.get("section") != "S4"

## Map edges block movement at any height, including above the visible room.
func _add_side_bounds(bounds: Vector2) -> void:
    var body := StaticBody2D.new()
    body.collision_layer = Constants.GROUND
    body.collision_mask = 0
    for direction: Vector2 in [Vector2.RIGHT, Vector2.LEFT]:
        var plane := WorldBoundaryShape2D.new()
        plane.normal = direction
        var edge := CollisionShape2D.new()
        edge.shape = plane
        edge.position.x = bounds.x if direction == Vector2.RIGHT else bounds.y
        body.add_child(edge)
    add_child(body)

## Fill each rectangle with solid tiles from the platform or wall course.
func _fill(layer: TileMapLayer, rects: Array, size: int, mask: int, base: Color, edge: Color, texture: Texture2D) -> void:
    layer.clear()
    if rects.is_empty():
        return
    var material := texture.resource_path if texture != null else "%s/%s" % [base, edge]
    var key := "%d/%d/%s" % [size, mask, material]
    if not _tile_sets.has(key):
        _tile_sets[key] = _make_tile_set(size, mask, base, edge, texture)
    var tile_set := _tile_sets[key]
    var atlas := tile_set.get_source(0) as TileSetAtlasSource
    var atlas_size := atlas.get_atlas_grid_size()
    layer.tile_set = tile_set
    for rect: Array in rects:
        for x in range(int(rect[0]), int(rect[0]) + int(rect[2])):
            for y in range(int(rect[1]), int(rect[1]) + int(rect[3])):
                var row := 0
                if atlas_size.y > 1 and (mask == Constants.WALL or y > int(rect[1])):
                    row = 1 + posmod(y, atlas_size.y - 1)
                layer.set_cell(Vector2i(x, y), 0, Vector2i(posmod(x, atlas_size.x), row))

func _make_tile_set(size: int, mask: int, base: Color, edge: Color, texture: Texture2D) -> TileSet:
    var tile_set := TileSet.new()
    tile_set.tile_size = Vector2i(size, size)
    tile_set.add_physics_layer()
    tile_set.set_physics_layer_collision_layer(0, mask)
    tile_set.set_physics_layer_collision_mask(0, 0)
    if texture == null:
        var bitmap := Image.create(size, size, false, Image.FORMAT_RGBA8)
        bitmap.fill(base)
        bitmap.fill_rect(Rect2i(0, 0, size, 3), edge)
        bitmap.fill_rect(Rect2i(0, 3, 1, size - 3), base.lightened(0.09))
        bitmap.fill_rect(Rect2i(5, 8, 3, 3), edge.darkened(0.2))
        texture = ImageTexture.create_from_image(bitmap)
    var atlas_size := Vector2i(texture.get_width(), texture.get_height()) / size
    var atlas := TileSetAtlasSource.new()
    atlas.texture = texture
    atlas.texture_region_size = tile_set.tile_size
    tile_set.add_source(atlas, 0)
    var half := float(size) / 2.0
    var collision := PackedVector2Array([
        Vector2(-half, -half), Vector2(half, -half),
        Vector2(half, half), Vector2(-half, half)
    ])
    for row in atlas_size.y:
        for column in atlas_size.x:
            var coords := Vector2i(column, row)
            atlas.create_tile(coords)
            var tile := atlas.get_tile_data(coords, 0)
            tile.add_collision_polygon(0)
            tile.set_collision_polygon_points(0, 0, collision)
    return tile_set

