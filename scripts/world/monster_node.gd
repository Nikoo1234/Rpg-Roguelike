class_name MonsterNode
extends Area2D
## Mostro in esplorazione (triangolo). Insegue il giocatore: se lo tocca parte il combattimento.

signal touched_player

var strong := false
var target: Node2D
var bounds := Rect2()
var grace := 1.2  # secondi di attesa prima di muoversi
var vis: ShapeDraw


func _ready() -> void:
	var r := 30.0 if strong else 20.0
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = r
	col.shape = c
	add_child(col)
	vis = ShapeDraw.new()
	vis.kind = "triangolo"
	vis.radius = r
	vis.color = Color(0.95, 0.2, 0.2) if strong else Color(0.9, 0.55, 0.2)
	add_child(vis)


func _physics_process(delta: float) -> void:
	if grace > 0.0:
		grace -= delta
		return
	if target == null:
		return
	var dir := (target.position - position).normalized()
	position = (position + dir * Balance.MONSTER_SPEED_PX * delta).clamp(bounds.position, bounds.end)
	for b in get_overlapping_bodies():
		if b is Player:
			touched_player.emit()
			return
