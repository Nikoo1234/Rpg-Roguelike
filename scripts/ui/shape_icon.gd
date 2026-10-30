class_name ShapeIcon
extends Control
## Come ShapeDraw, ma dentro l'interfaccia (usato nel combattimento).

var kind := "cerchio"
var radius := 40.0
var color := Color.WHITE


func _init() -> void:
	custom_minimum_size = Vector2(130, 110)


func _draw() -> void:
	ShapeDraw.paint(self, kind, size * 0.5, radius, color)
