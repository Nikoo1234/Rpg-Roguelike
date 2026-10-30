class_name ShapeDraw
extends Node2D
## Forma base senza grafica.
## cerchio = combattenti, triangolo = mostri, rettangolo = NPC, esagono = Creatore,
## oggetto = quadrato vuoto.

var kind := "cerchio"
var radius := 18.0
var color := Color.WHITE


func _draw() -> void:
	ShapeDraw.paint(self, kind, Vector2.ZERO, radius, color)


static func paint(ci: CanvasItem, kind: String, c: Vector2, r: float, col: Color) -> void:
	match kind:
		"cerchio":
			ci.draw_circle(c, r, col)
		"triangolo":
			ci.draw_colored_polygon(PackedVector2Array([
				c + Vector2(0, -r), c + Vector2(r * 0.95, r * 0.75), c + Vector2(-r * 0.95, r * 0.75)
			]), col)
		"esagono":
			var pts := PackedVector2Array()
			for i in 6:
				pts.append(c + Vector2.from_angle(PI / 3.0 * i) * r)
			ci.draw_colored_polygon(pts, col)
		"rettangolo":
			ci.draw_rect(Rect2(c.x - r * 0.6, c.y - r, r * 1.2, r * 2.0), col)
		_:
			ci.draw_rect(Rect2(c.x - r, c.y - r, r * 2.0, r * 2.0), col, false, 3.0)
