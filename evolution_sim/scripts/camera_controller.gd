extends Camera2D
## Камера: тянуть мышью (левая, правая или средняя кнопка), колесо — зум к курсору,
## WASD / стрелки — сдвиг, F — показать всю карту.

const ZOOM_MAX := 2.5
const ZOOM_STEP := 1.15
const KEY_PAN_SPEED := 900.0

var map_size := Vector2(8192, 8192)
var _dragging := false
var _drag_moved := 0.0
var _zoom_min := 0.1
var _target_zoom := 1.0


func setup(size: Vector2) -> void:
	map_size = size
	_update_zoom_min()
	show_whole_map()
	if not get_viewport().size_changed.is_connected(_on_viewport_resized):
		get_viewport().size_changed.connect(_on_viewport_resized)


func show_whole_map() -> void:
	_target_zoom = _zoom_min
	zoom = Vector2.ONE * _zoom_min
	position = map_size * 0.5
	_clamp_position()


func focus_on(world_pos: Vector2, z: float = 0.6) -> void:
	_target_zoom = clampf(z, _zoom_min, ZOOM_MAX)
	zoom = Vector2.ONE * _target_zoom
	position = world_pos
	_clamp_position()


## true, если последнее нажатие мыши было перетаскиванием, а не кликом.
func was_drag() -> bool:
	return _drag_moved > 6.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_at(ZOOM_STEP, mb.position)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_at(1.0 / ZOOM_STEP, mb.position)
		elif mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			_dragging = mb.pressed
			if mb.pressed:
				_drag_moved = 0.0
	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		_drag_moved += mm.relative.length()
		position -= mm.relative / zoom.x
		_clamp_position()
	elif event is InputEventMagnifyGesture:
		var g := event as InputEventMagnifyGesture
		_zoom_at(g.factor, g.position)
	elif event is InputEventPanGesture:
		var pg := event as InputEventPanGesture
		position += pg.delta * 20.0 / zoom.x
		_clamp_position()


func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir.x -= 1
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir.x += 1
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		dir.y -= 1
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		dir.y += 1
	if dir != Vector2.ZERO:
		# камера двигается в реальном времени, даже на паузе
		position += dir.normalized() * KEY_PAN_SPEED * delta / zoom.x
		_clamp_position()


func _zoom_at(factor: float, screen_pos: Vector2) -> void:
	# точка мира под курсором должна остаться под курсором
	var vp := get_viewport_rect().size
	var before := position + (screen_pos - vp * 0.5) / zoom.x
	_target_zoom = clampf(zoom.x * factor, _zoom_min, ZOOM_MAX)
	zoom = Vector2.ONE * _target_zoom
	var after := position + (screen_pos - vp * 0.5) / zoom.x
	position += before - after
	_clamp_position()


func _update_zoom_min() -> void:
	var vp := get_viewport_rect().size
	_zoom_min = minf(vp.x / map_size.x, vp.y / map_size.y) * 0.95


func _clamp_position() -> void:
	var half := get_viewport_rect().size * 0.5 / zoom.x
	for axis in 2:
		if map_size[axis] <= half[axis] * 2.0:
			position[axis] = map_size[axis] * 0.5
		else:
			position[axis] = clampf(position[axis], half[axis], map_size[axis] - half[axis])


func _on_viewport_resized() -> void:
	_update_zoom_min()
	if zoom.x < _zoom_min:
		zoom = Vector2.ONE * _zoom_min
	_clamp_position()
