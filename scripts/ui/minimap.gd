class_name Minimap
extends Control
## Minimappa del piano (stile Isaac): stanze visitate e quelle accanto.

const CELL := 16.0
const GAP := 3.0
const COLORS = {
	"iniziale": Color(0.6, 0.65, 0.8),
	"mostri": Color(0.9, 0.4, 0.35),
	"npc": Color(0.4, 0.85, 0.5),
	"bonus": Color(0.95, 0.8, 0.35),
	"segreta": Color(0.75, 0.45, 1.0),
}


func _init() -> void:
	custom_minimum_size = Vector2(200, 96)
	size = custom_minimum_size


func _draw() -> void:
	if not GameState.floors.has(GameState.floor_num):
		return
	var rooms: Dictionary = GameState.current_floor()["rooms"]
	var shown := {}
	for id in rooms:
		var r: Dictionary = rooms[id]
		if not r["visited"]:
			continue
		shown[id] = true
		for l in r["links"]:
			var o: Dictionary = rooms[l]
			if not o["secret"] or o["revealed"]:
				shown[l] = true
	var center := size * 0.5
	for id in shown:
		var r: Dictionary = rooms[id]
		var cell: Vector2i = r["cell"]
		var pos := center + Vector2(cell) * (CELL + GAP) - Vector2(CELL, CELL) * 0.5
		var col: Color = COLORS.get(r["type"], Color.GRAY) if r["visited"] else Color(0.4, 0.4, 0.4)
		draw_rect(Rect2(pos, Vector2(CELL, CELL)), col)
		if id == GameState.current_room:
			draw_rect(Rect2(pos, Vector2(CELL, CELL)), Color.WHITE, false, 2.0)
