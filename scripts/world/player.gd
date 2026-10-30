class_name Player
extends CharacterBody2D
## Il giocatore in esplorazione (cerchio, come tutti i combattenti).

const RADIUS := 18.0

var nearby: Array = []


func _ready() -> void:
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = RADIUS
	col.shape = c
	add_child(col)
	var vis := ShapeDraw.new()
	vis.kind = "cerchio"
	vis.radius = RADIUS
	vis.color = Color(0.3, 0.75, 1.0)
	add_child(vis)


func _physics_process(_delta: float) -> void:
	velocity = Input.get_vector("sinistra", "destra", "su", "giu") * Balance.PLAYER_SPEED_PX
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interagisci"):
		var target := closest_interactable()
		if target:
			get_viewport().set_input_as_handled()
			target.activate()


func closest_interactable() -> Interactable:
	var best: Interactable = null
	var best_d := INF
	for n in nearby:
		if not is_instance_valid(n) or n.is_queued_for_deletion():
			continue
		var d := position.distance_to(n.position)
		if d < best_d:
			best_d = d
			best = n
	return best
