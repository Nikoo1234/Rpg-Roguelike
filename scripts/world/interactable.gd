class_name Interactable
extends Area2D
## Qualcosa con cui si interagisce premendo [E]: NPC (rettangolo) o oggetti (quadrato vuoto).

var title := ""
var kind := "oggetto"
var color := Color.WHITE
var radius := 26.0
var on_use := Callable()


func _ready() -> void:
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius + 45.0
	col.shape = c
	add_child(col)
	var vis := ShapeDraw.new()
	vis.kind = kind
	vis.radius = radius
	vis.color = color
	add_child(vis)
	var l := UiKit.label(title, 14)
	l.position = Vector2(-90, radius + 6)
	l.size = Vector2(180, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(l)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(b: Node) -> void:
	if b is Player:
		b.nearby.append(self)


func _on_body_exited(b: Node) -> void:
	if b is Player:
		b.nearby.erase(self)


func activate() -> void:
	if on_use.is_valid():
		on_use.call()
