extends RefCounted
## Read and cache JSON dictionaries by resource path.
static var cache: Dictionary = {}

static func read(path: String) -> Dictionary:
    if not cache.has(path):
        var file := FileAccess.open(path, FileAccess.READ)
        var parser := JSON.new()
        if file == null or parser.parse(file.get_as_text()) != OK or not parser.data is Dictionary:
            push_error("Invalid configuration: " + path)
            return {}
        cache[path] = parser.data
    return cache[path]

## Convert a JSON pair into a world coordinate or size.
static func point(pair: Array) -> Vector2:
    return Vector2(pair[0], pair[1])

