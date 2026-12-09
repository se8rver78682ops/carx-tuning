extends Node
## Настройки из data/settings.cfg. Доступны везде как Settings.

const PATH := "res://data/settings.cfg"

var brain_mode := "bot"
var model := "qwen3:4b"
var ollama_url := "http://localhost:11434/api/chat"
var map_width := 128
var map_height := 128
var map_seed := 0
var seconds_per_day := 60.0
var days_per_season := 10


func _ready() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(PATH)
	if err != OK:
		push_warning("Не удалось прочитать %s (код %d), беру настройки по умолчанию." % [PATH, err])
		return
	brain_mode = str(cfg.get_value("brain", "mode", brain_mode))
	model = str(cfg.get_value("brain", "model", model))
	ollama_url = str(cfg.get_value("brain", "ollama_url", ollama_url))
	map_width = clampi(int(cfg.get_value("world", "width", map_width)), 32, 512)
	map_height = clampi(int(cfg.get_value("world", "height", map_height)), 32, 512)
	map_seed = int(cfg.get_value("world", "seed", map_seed))
	seconds_per_day = maxf(float(cfg.get_value("time", "seconds_per_day", seconds_per_day)), 1.0)
	days_per_season = maxi(int(cfg.get_value("time", "days_per_season", days_per_season)), 1)
