extends Node2D
## Карта мира: генерация местности и её отрисовка.
## Каждая клетка — 64 × 64 пикселя. Первая версия рисует простые цветные клетки.

signal generated(seed_value: int)

enum Tile { SEA, LAKE, RIVER, MEADOW, FOREST, MOUNTAIN, DESERT }
const TILE_NAMES := ["море", "озеро", "река", "луг", "лес", "горы", "пустыня"]
const TILE_SIZE := 64

## Цвета по сезонам: весна, лето, осень, зима.
const PALETTE := {
	Tile.SEA: [Color("2b5d8a"), Color("2b5d8a"), Color("2a5580"), Color("2a4f73")],
	Tile.LAKE: [Color("3f86b5"), Color("3f86b5"), Color("3a7aa5"), Color("a9c8dc")],
	Tile.RIVER: [Color("4a95c4"), Color("4a95c4"), Color("4386b2"), Color("b3d0e2")],
	Tile.MEADOW: [Color("7dba52"), Color("8ab84a"), Color("b8a450"), Color("e6ecef")],
	Tile.FOREST: [Color("3f7d3a"), Color("356f31"), Color("9a6a2a"), Color("c9d6d0")],
	Tile.MOUNTAIN: [Color("8a8178"), Color("8f867c"), Color("857c72"), Color("dfe3e6")],
	Tile.DESERT: [Color("dcc27f"), Color("e2c57a"), Color("d6ba76"), Color("d9c99c")],
}
const SHALLOW_SEA := [Color("3e7bab"), Color("3e7bab"), Color("3a719c"), Color("3a6d92")]

## Доля воды на карте и доля гор на суше. Пороги высоты считаются из них,
## поэтому любая карта получается похожей по пропорциям.
const SEA_SHARE := 0.5
const MOUNTAIN_SHARE := 0.1

var width := 128
var height := 128
var seed_value := 0
var tiles := PackedByteArray()
var elevation := PackedFloat32Array()
var moisture := PackedFloat32Array()
## Небольшой случайный оттенок для каждой клетки, чтобы карта не была плоской.
var shade := PackedFloat32Array()
## Расстояние до моря по суше (в клетках), 0 для воды. Нужно для мелководья.
var coast_dist := PackedInt32Array()
var sea_level := 0.36
var mountain_level := 0.74

var _sprite: Sprite2D
var _image: Image
var _texture: ImageTexture
var _decor: Node2D
var _season := 0


func _ready() -> void:
	_sprite = Sprite2D.new()
	_sprite.centered = false
	_sprite.scale = Vector2(TILE_SIZE, TILE_SIZE)
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_decor = preload("res://scripts/world_decor.gd").new()
	_decor.world = self
	add_child(_decor)
	TimeManager.season_changed.connect(_on_season_changed)


# ---------------------------------------------------------------- генерация

func generate(new_seed: int = 0) -> void:
	width = Settings.map_width
	height = Settings.map_height
	if new_seed == 0:
		new_seed = randi() % 999999 + 1
	seed_value = new_seed
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value

	var n := width * height
	tiles.resize(n)
	elevation.resize(n)
	moisture.resize(n)
	shade.resize(n)

	var h_noise := FastNoiseLite.new()
	h_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	h_noise.seed = rng.randi()
	h_noise.frequency = 3.2 / float(maxi(width, height))
	h_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	h_noise.fractal_octaves = 5

	var m_noise := FastNoiseLite.new()
	m_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	m_noise.seed = rng.randi()
	m_noise.frequency = 2.6 / float(maxi(width, height))
	m_noise.fractal_type = FastNoiseLite.FRACTAL_FBM
	m_noise.fractal_octaves = 4

	# Высота: шум минус «купол», чтобы по краям было море — один континент.
	for y in height:
		for x in width:
			var i := y * width + x
			var nx := 2.0 * x / float(width - 1) - 1.0
			var ny := 2.0 * y / float(height - 1) - 1.0
			var d := clampf(sqrt(nx * nx + ny * ny) / 1.15, 0.0, 1.0)
			var e := (h_noise.get_noise_2d(x, y) + 1.0) * 0.5
			e = e * 0.85 + 0.38 - pow(d, 2.4) * 0.85
			var edge := mini(mini(x, y), mini(width - 1 - x, height - 1 - y))
			if edge < 3:
				e = minf(e, -1.0)
			elevation[i] = e
			moisture[i] = (m_noise.get_noise_2d(x, y) + 1.0) * 0.5
			shade[i] = rng.randf_range(-0.045, 0.045)

	# Пороги высоты по долям.
	var sorted_e := Array(elevation)
	sorted_e.sort()
	sea_level = sorted_e[int(n * SEA_SHARE)]
	var land_start := int(n * SEA_SHARE)
	var land_count := n - land_start
	mountain_level = sorted_e[land_start + int(land_count * (1.0 - MOUNTAIN_SHARE))]
	var desert_max := sea_level + (mountain_level - sea_level) * 0.7

	# Основная местность.
	for i in n:
		var e := elevation[i]
		var m := moisture[i]
		if e < sea_level:
			tiles[i] = Tile.SEA
		elif e > mountain_level:
			tiles[i] = Tile.MOUNTAIN
		elif m < 0.33 and e < desert_max:
			tiles[i] = Tile.DESERT
		elif m > 0.54:
			tiles[i] = Tile.FOREST
		else:
			tiles[i] = Tile.MEADOW

	_mark_lakes()
	_add_lakes(rng, rng.randi_range(2, 4))
	_add_rivers(rng, rng.randi_range(4, 7))
	_compute_coast_distance()
	_season = TimeManager.season()
	redraw()
	generated.emit(seed_value)


## Вода, не связанная с краем карты, — это озеро.
func _mark_lakes() -> void:
	var ocean := PackedByteArray()
	ocean.resize(width * height)
	var stack: Array[int] = [0]
	ocean[0] = 1
	while not stack.is_empty():
		var i: int = stack.pop_back()
		var x := i % width
		var y := i / width
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + dir.x
			var ny: int = y + dir.y
			if nx < 0 or ny < 0 or nx >= width or ny >= height:
				continue
			var j := ny * width + nx
			if ocean[j] == 0 and tiles[j] == Tile.SEA:
				ocean[j] = 1
				stack.push_back(j)
	for i in width * height:
		if tiles[i] == Tile.SEA and ocean[i] == 0:
			tiles[i] = Tile.LAKE


## Несколько круглых озёр в низинах внутри суши.
func _add_lakes(rng: RandomNumberGenerator, count: int) -> void:
	var made := 0
	for attempt in 300:
		if made >= count:
			break
		var x := rng.randi_range(8, width - 9)
		var y := rng.randi_range(8, height - 9)
		var t := get_tile(x, y)
		if t != Tile.MEADOW and t != Tile.FOREST:
			continue
		if _water_within(x, y, 6):
			continue
		var r := rng.randf_range(1.6, 3.4)
		for dy in range(-4, 5):
			for dx in range(-4, 5):
				var wobble := rng.randf_range(-0.5, 0.5)
				if Vector2(dx, dy).length() + wobble <= r:
					var xx := x + dx
					var yy := y + dy
					if in_bounds(xx, yy) and get_tile(xx, yy) != Tile.MOUNTAIN:
						tiles[yy * width + xx] = Tile.LAKE
		made += 1


## Реки текут от гор вниз, пока не дойдут до моря, озера или другой реки.
func _add_rivers(rng: RandomNumberGenerator, count: int) -> void:
	var sources: Array[int] = []
	for i in width * height:
		if tiles[i] == Tile.MOUNTAIN or (elevation[i] > mountain_level - 0.05 and tiles[i] != Tile.LAKE):
			sources.append(i)
	if sources.is_empty():
		return
	var made := 0
	for attempt in 60:
		if made >= count:
			break
		var start := sources[rng.randi_range(0, sources.size() - 1)]
		var path := _trace_river(start, rng)
		if path.size() < 10:
			continue
		for i in path:
			if tiles[i] != Tile.SEA and tiles[i] != Tile.LAKE:
				tiles[i] = Tile.RIVER
		made += 1


func _trace_river(start: int, rng: RandomNumberGenerator) -> Array[int]:
	var path: Array[int] = []
	var visited := {}
	var current := start
	for step in 400:
		path.append(current)
		visited[current] = true
		var x := current % width
		var y := current / width
		var best := -1
		var best_e := INF
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + dir.x
			var ny: int = y + dir.y
			if not in_bounds(nx, ny):
				continue
			var j := ny * width + nx
			if visited.has(j):
				continue
			var t := tiles[j]
			if t == Tile.SEA or t == Tile.LAKE or (t == Tile.RIVER and step > 2):
				path.append(j)
				return path
			# немного случайности — река петляет
			var e := elevation[j] + rng.randf_range(0.0, 0.02)
			if e < best_e:
				best_e = e
				best = j
		if best == -1:
			return []  # тупик — такую реку не рисуем
		current = best
	return []


func _compute_coast_distance() -> void:
	coast_dist.resize(width * height)
	coast_dist.fill(-1)
	var queue: Array[int] = []
	for i in width * height:
		if tiles[i] != Tile.SEA:
			coast_dist[i] = 0
			queue.append(i)
	var head := 0
	while head < queue.size():
		var i := queue[head]
		head += 1
		var x := i % width
		var y := i / width
		for dir in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx: int = x + dir.x
			var ny: int = y + dir.y
			if not in_bounds(nx, ny):
				continue
			var j := ny * width + nx
			if coast_dist[j] == -1:
				coast_dist[j] = coast_dist[i] + 1
				queue.append(j)


func _water_within(x: int, y: int, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if in_bounds(x + dx, y + dy) and is_water(get_tile(x + dx, y + dy)):
				return true
	return false


# ---------------------------------------------------------------- отрисовка

func redraw() -> void:
	if _image == null or _image.get_width() != width or _image.get_height() != height:
		_image = Image.create(width, height, false, Image.FORMAT_RGB8)
		_texture = null
	for y in height:
		for x in width:
			var i := y * width + x
			_image.set_pixel(x, y, tile_color(i))
	if _texture == null:
		_texture = ImageTexture.create_from_image(_image)
		_sprite.texture = _texture
	else:
		_texture.update(_image)
	_decor.queue_redraw()


func tile_color(i: int) -> Color:
	var t := tiles[i]
	var c: Color
	if t == Tile.SEA and coast_dist.size() == tiles.size() and coast_dist[i] <= 2:
		c = SHALLOW_SEA[_season]
	else:
		c = PALETTE[t][_season]
	var s := shade[i]
	if t == Tile.MOUNTAIN:
		s += (elevation[i] - mountain_level) * 0.6
	return Color(clampf(c.r + s, 0, 1), clampf(c.g + s, 0, 1), clampf(c.b + s, 0, 1))


func current_season() -> int:
	return _season


func _on_season_changed(s: int) -> void:
	if tiles.is_empty():
		return
	_season = s
	redraw()


# ---------------------------------------------------------------- запросы

func in_bounds(x: int, y: int) -> bool:
	return x >= 0 and y >= 0 and x < width and y < height


func get_tile(x: int, y: int) -> int:
	if not in_bounds(x, y):
		return Tile.SEA
	return tiles[y * width + x]


func tile_name(t: int) -> String:
	return TILE_NAMES[t]


static func is_water(t: int) -> bool:
	return t == Tile.SEA or t == Tile.LAKE or t == Tile.RIVER


func is_walkable(x: int, y: int) -> bool:
	var t := get_tile(x, y)
	return t == Tile.MEADOW or t == Tile.FOREST or t == Tile.DESERT


func world_to_cell(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / TILE_SIZE), floori(p.y / TILE_SIZE))


func cell_to_world(c: Vector2i) -> Vector2:
	return Vector2(c.x * TILE_SIZE + TILE_SIZE * 0.5, c.y * TILE_SIZE + TILE_SIZE * 0.5)


func pixel_size() -> Vector2:
	return Vector2(width * TILE_SIZE, height * TILE_SIZE)


## Хорошее место для первой пары: луг рядом с пресной водой и лесом. Пригодится на этапе 2.
func find_start_cell() -> Vector2i:
	var best := Vector2i(width / 2, height / 2)
	var best_score := -INF
	for y in range(4, height - 4, 2):
		for x in range(4, width - 4, 2):
			if get_tile(x, y) != Tile.MEADOW:
				continue
			var score := 0.0
			for dy in range(-4, 5):
				for dx in range(-4, 5):
					var t := get_tile(x + dx, y + dy)
					if t == Tile.RIVER or t == Tile.LAKE:
						score += 2.0
					elif t == Tile.FOREST:
						score += 1.0
					elif t == Tile.SEA:
						score -= 0.5
			score -= Vector2(x - width / 2, y - height / 2).length() * 0.3
			if score > best_score:
				best_score = score
				best = Vector2i(x, y)
	return best
