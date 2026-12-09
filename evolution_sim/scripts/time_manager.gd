extends Node
## Игровое время: скорость, день и ночь, сезоны, годы. Доступно везде как TimeManager.

signal speed_changed(speed: float)
signal hour_changed(hour: int)
signal day_changed(day: int)
signal season_changed(season: int)
signal year_changed(year: int)

enum Season { SPRING, SUMMER, AUTUMN, WINTER }
const SEASON_NAMES := ["весна", "лето", "осень", "зима"]
const SPEEDS := [0.0, 0.5, 1.0, 2.0, 5.0, 20.0]

## Скорость: 0 — пауза.
var speed := 1.0
## Скорость, к которой вернёмся после снятия паузы.
var _speed_before_pause := 1.0
## Сколько игровых дней прошло с начала (дробное число).
var total_days := 0.0
## Игра начинается в 6 утра весны первого года.
const START_HOUR := 6.0

var _last_hour := -1
var _last_day := -1
var _last_season := -1
var _last_year := -1


func _process(delta: float) -> void:
	if speed <= 0.0:
		return
	total_days += delta * speed / Settings.seconds_per_day
	_emit_changes()


func reset() -> void:
	total_days = 0.0
	_last_hour = -1
	_last_day = -1
	_last_season = -1
	_last_year = -1
	_emit_changes()


func set_speed(value: float) -> void:
	speed = value
	if value > 0.0:
		_speed_before_pause = value
	speed_changed.emit(speed)


func toggle_pause() -> void:
	if speed > 0.0:
		set_speed(0.0)
	else:
		set_speed(_speed_before_pause)


func is_paused() -> bool:
	return speed <= 0.0


## Время суток в часах: 0.0 … 24.0
func hour_of_day() -> float:
	var t := total_days + START_HOUR / 24.0
	return (t - floorf(t)) * 24.0


## Номер дня от начала игры (0, 1, 2…)
func day_index() -> int:
	return int(floor(total_days + START_HOUR / 24.0))


func days_per_year() -> int:
	return Settings.days_per_season * 4


func season() -> int:
	return (day_index() / Settings.days_per_season) % 4


func season_name() -> String:
	return SEASON_NAMES[season()]


## День внутри сезона, начиная с 1.
func day_of_season() -> int:
	return day_index() % Settings.days_per_season + 1


## Год, начиная с 1.
func year() -> int:
	return day_index() / days_per_year() + 1


## 0.0 — глубокая ночь, 1.0 — ясный день.
func daylight() -> float:
	var h := hour_of_day()
	# рассвет 5–7, закат 19–21
	if h < 5.0 or h >= 21.0:
		return 0.0
	if h < 7.0:
		return smoothstep(5.0, 7.0, h)
	if h < 19.0:
		return 1.0
	return 1.0 - smoothstep(19.0, 21.0, h)


func is_night() -> bool:
	return daylight() < 0.3


func clock_text() -> String:
	var h := hour_of_day()
	var hh := int(h)
	var mm := int((h - hh) * 60.0) / 10 * 10
	return "%02d:%02d" % [hh, mm]


func _emit_changes() -> void:
	var h := int(hour_of_day())
	if h != _last_hour:
		_last_hour = h
		hour_changed.emit(h)
	var d := day_index()
	if d != _last_day:
		_last_day = d
		day_changed.emit(d)
	var s := season()
	if s != _last_season:
		_last_season = s
		season_changed.emit(s)
	var y := year()
	if y != _last_year:
		_last_year = y
		year_changed.emit(y)
