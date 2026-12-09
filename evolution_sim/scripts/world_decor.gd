extends Node2D
## Простые значки поверх клеток: деревья в лесу, вершины в горах, волны на воде.

var world: Node2D

# номера клеток как в world.gd (enum Tile)
const SEA := 0
const LAKE := 1
const FOREST := 4
const MOUNTAIN := 5
const DESERT := 6


func _draw() -> void:
	if world == null or world.tiles.is_empty():
		return
	var season: int = world.current_season()
	var ts: float = 64.0
	var tree_col: Color = [Color("2c5e28"), Color("244f21"), Color("7a4b1c"), Color("5d6e5e")][season]
	var trunk_col := Color("4a3420")
	var rock_col := Color(0.32, 0.29, 0.27)
	var snow_col := Color(0.95, 0.96, 0.98)
	var wave_col := Color(1, 1, 1, 0.18)
	var rng := RandomNumberGenerator.new()
	rng.seed = world.seed_value
	for y in world.height:
		for x in world.width:
			var t: int = world.tiles[y * world.width + x]
			var o := Vector2(x * ts, y * ts)
			if t == FOREST:
				for k in 2:
					var p := o + Vector2(rng.randf_range(14, 50), rng.randf_range(18, 48))
					draw_rect(Rect2(p + Vector2(-2, 6), Vector2(4, 8)), trunk_col)
					draw_colored_polygon(PackedVector2Array([
						p + Vector2(0, -14), p + Vector2(-10, 7), p + Vector2(10, 7)]), tree_col)
			elif t == MOUNTAIN:
				var c := o + Vector2(32 + rng.randf_range(-6, 6), 40)
				var peak := PackedVector2Array([c + Vector2(-22, 14), c + Vector2(0, -24), c + Vector2(22, 14)])
				draw_colored_polygon(peak, rock_col)
				var cap := PackedVector2Array([c + Vector2(-8, -10), c + Vector2(0, -24), c + Vector2(8, -10)])
				draw_colored_polygon(cap, snow_col)
			elif t == SEA or t == LAKE:
				var roll := rng.randf()
				# зимой озеро подо льдом — без волн
				if roll < 0.25 and not (season == 3 and t == LAKE):
					var w := o + Vector2(rng.randf_range(12, 40), rng.randf_range(16, 48))
					draw_line(w, w + Vector2(8, -4), wave_col, 2.0)
					draw_line(w + Vector2(8, -4), w + Vector2(16, 0), wave_col, 2.0)
			elif t == DESERT:
				if rng.randf() < 0.3:
					var d := o + Vector2(rng.randf_range(10, 54), rng.randf_range(10, 54))
					draw_circle(d, 2.5, Color(0.75, 0.62, 0.38))
