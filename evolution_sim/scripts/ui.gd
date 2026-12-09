extends CanvasLayer
## Интерфейс: верхняя панель (дата, эпоха, люди, погода, скорость),
## правая панель (Разговоры / Летопись / Человек), подсказки внизу.

signal new_map_requested

const SPEED_LABELS := ["❚❚", "×0.5", "×1", "×2", "×5", "×20"]

var _date_label: Label
var _epoch_label: Label
var _people_label: Label
var _weather_label: Label
var _seed_label: Label
var _hover_label: Label
var _speed_buttons: Array[Button] = []
var _chronicle: RichTextLabel


func _ready() -> void:
	layer = 10
	_build_top_bar()
	_build_side_panel()
	_build_bottom()
	TimeManager.speed_changed.connect(_on_speed_changed)
	TimeManager.season_changed.connect(_on_season_changed)
	TimeManager.year_changed.connect(_on_year_changed)
	_on_speed_changed(TimeManager.speed)


func _process(_delta: float) -> void:
	_date_label.text = "Год %d · %s, день %d · %s" % [
		TimeManager.year(), TimeManager.season_name(),
		TimeManager.day_of_season(), TimeManager.clock_text()]


# ---------------------------------------------------------------- построение

func _build_top_bar() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	panel.add_child(row)

	_date_label = _label(row, "", 18)
	_date_label.custom_minimum_size.x = 330
	_epoch_label = _label(row, "Эпоха: Первые люди", 16)
	_people_label = _label(row, "Люди: 0", 16)
	_weather_label = _label(row, "Погода: ясно", 16)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)

	var group := ButtonGroup.new()
	for i in TimeManager.SPEEDS.size():
		var b := Button.new()
		b.text = SPEED_LABELS[i]
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(52, 32)
		b.tooltip_text = "Клавиша %d" % (i + 1)
		var speed_value: float = TimeManager.SPEEDS[i]
		b.pressed.connect(func(): TimeManager.set_speed(speed_value))
		row.add_child(b)
		_speed_buttons.append(b)

	var new_btn := Button.new()
	new_btn.text = "Новая карта"
	new_btn.tooltip_text = "Клавиша R"
	new_btn.focus_mode = Control.FOCUS_NONE
	new_btn.pressed.connect(func(): new_map_requested.emit())
	row.add_child(new_btn)


func _build_side_panel() -> void:
	var panel := PanelContainer.new()
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -360
	panel.offset_right = -8
	panel.offset_top = 56
	panel.offset_bottom = -44
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var tabs := TabContainer.new()
	tabs.focus_mode = Control.FOCUS_NONE
	tabs.add_theme_font_size_override("font_size", 14)
	panel.add_child(tabs)

	var talks := _tab_text(tabs, "Разговоры")
	talks.text = "[color=#9aa]Люди появятся на этапе 2, а разговоры — на этапе 3.[/color]"
	_chronicle = _tab_text(tabs, "Летопись")
	var person := _tab_text(tabs, "Человек")
	person.text = "[color=#9aa]Кликни по человеку, чтобы увидеть его карточку (этап 2).[/color]"
	tabs.current_tab = 1


func _build_bottom() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.add_theme_stylebox_override("panel", _panel_style())
	add_child(panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	panel.add_child(row)
	_hover_label = _label(row, "", 15)
	_hover_label.custom_minimum_size.x = 300
	_seed_label = _label(row, "", 13)
	_seed_label.modulate = Color(1, 1, 1, 0.6)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(spacer)
	var help := _label(row, "Мышь — двигать карту · колесо — зум · WASD — сдвиг · F — вся карта · Пробел — пауза · 1–6 — скорость · R — новая карта", 13)
	help.modulate = Color(1, 1, 1, 0.7)


func _label(parent: Node, text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	parent.add_child(l)
	return l


func _tab_text(tabs: TabContainer, title: String) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.name = title
	r.bbcode_enabled = true
	r.scroll_following = true
	r.add_theme_font_size_override("normal_font_size", 14)
	r.add_theme_font_size_override("bold_font_size", 14)
	tabs.add_child(r)
	return r


func _panel_style() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.07, 0.08, 0.11, 0.86)
	s.set_content_margin_all(8)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.set_corner_radius_all(6)
	return s


# ---------------------------------------------------------------- данные

func set_hover(text: String) -> void:
	_hover_label.text = text


func set_seed(value: int) -> void:
	_seed_label.text = "Карта №%d" % value


func set_people(count: int) -> void:
	_people_label.text = "Люди: %d" % count


func set_epoch(epoch_name: String) -> void:
	_epoch_label.text = "Эпоха: " + epoch_name


func set_weather(weather_name: String) -> void:
	_weather_label.text = "Погода: " + weather_name


func clear_chronicle() -> void:
	_chronicle.clear()


func chronicle(text: String) -> void:
	var stamp := "Год %d, %s" % [TimeManager.year(), TimeManager.season_name()]
	_chronicle.append_text("[color=#8fb0c8]%s[/color] — %s\n" % [stamp, text])


func _on_speed_changed(speed: float) -> void:
	for i in TimeManager.SPEEDS.size():
		_speed_buttons[i].set_pressed_no_signal(is_equal_approx(TimeManager.SPEEDS[i], speed))


func _on_season_changed(s: int) -> void:
	var msgs := ["Пришла весна.", "Наступило лето.", "Наступила осень.", "Пришла зима. Без огня и шкур будет тяжело."]
	if TimeManager.total_days > 0.01:
		chronicle(msgs[s])


func _on_year_changed(y: int) -> void:
	if y > 1:
		chronicle("[b]Начался год %d.[/b]" % y)
