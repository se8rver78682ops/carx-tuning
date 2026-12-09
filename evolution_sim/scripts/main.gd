extends Node2D
## Главная сцена: собирает мир, камеру, свет дня и ночи и интерфейс.
## Этап 1: карта, камера, время со скоростями, день и ночь, сезоны.

const NIGHT_COLOR := Color(0.22, 0.27, 0.5)
const DUSK_COLOR := Color(1.0, 0.72, 0.55)

var world: Node2D
var camera: Camera2D
var light: CanvasModulate
var ui: CanvasLayer
var _last_hover := Vector2i(-1, -1)


func _ready() -> void:
	world = preload("res://scripts/world.gd").new()
	world.name = "World"
	add_child(world)

	camera = preload("res://scripts/camera_controller.gd").new()
	camera.name = "Camera"
	add_child(camera)
	camera.make_current()

	light = CanvasModulate.new()
	light.name = "DayNight"
	add_child(light)

	ui = preload("res://scripts/ui.gd").new()
	ui.name = "UI"
	add_child(ui)
	ui.new_map_requested.connect(new_map)

	new_map(Settings.map_seed)
	camera.setup(world.pixel_size())


func new_map(seed_value: int = 0) -> void:
	TimeManager.reset()
	world.generate(seed_value)
	ui.clear_chronicle()
	ui.set_seed(world.seed_value)
	ui.set_people(0)
	ui.chronicle("Мир создан: карта №%d, %d × %d клеток." % [world.seed_value, world.width, world.height])
	var start: Vector2i = world.find_start_cell()
	ui.chronicle("Здесь, у воды и леса, появятся первые люди (клетка %d, %d)." % [start.x, start.y])
	if camera.map_size != world.pixel_size():
		camera.setup(world.pixel_size())
	else:
		camera.show_whole_map()


func _process(_delta: float) -> void:
	_update_light()
	_update_hover()


func _update_light() -> void:
	var day: float = TimeManager.daylight()
	var c := NIGHT_COLOR.lerp(Color.WHITE, day)
	# тёплый оттенок на рассвете и закате
	var dusk := 1.0 - absf(day - 0.5) * 2.0
	if day > 0.0 and day < 1.0:
		c = c.lerp(c * DUSK_COLOR, dusk * 0.6)
	light.color = c


func _update_hover() -> void:
	var cell: Vector2i = world.world_to_cell(get_global_mouse_position())
	if cell == _last_hover:
		return
	_last_hover = cell
	if world.in_bounds(cell.x, cell.y):
		ui.set_hover("Клетка %d, %d — %s" % [cell.x, cell.y, world.tile_name(world.get_tile(cell.x, cell.y))])
	else:
		ui.set_hover("")


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	match k.keycode:
		KEY_SPACE:
			TimeManager.toggle_pause()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			TimeManager.set_speed(TimeManager.SPEEDS[k.keycode - KEY_1])
		KEY_R:
			new_map()
		KEY_F:
			camera.show_whole_map()
		_:
			return
	get_viewport().set_input_as_handled()
