class_name Player
extends CharacterBody2D
## Il giocatore in esplorazione (cerchio, come tutti i combattenti).

const RADIUS := 18.0

# nome del file: [quanti fotogrammi, fotogrammi al secondo]
const ANIMATIONS := {
	"idle_down": [12, 5.0],
	"idle_up": [9, 5.0],
	"idle_left": [8, 5.0],
	"idle_right": [8, 5.0],
	"walk_down": [8, 9.0],
	"walk_up": [6, 9.0],
	"walk_left": [6, 9.0],
	"walk_right": [6, 9.0],
}

var nearby: Array = []

var sprite: AnimatedSprite2D
var facing := "down"


func _ready() -> void:
	var col := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = RADIUS
	col.shape = c
	add_child(col)
	sprite = AnimatedSprite2D.new()
	sprite.sprite_frames = _load_frames()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.position.y = -14
	add_child(sprite)
	sprite.play("idle_down")

func _load_frames() -> SpriteFrames:
	var frames := SpriteFrames.new()
	for anim_name in ANIMATIONS:
		var count: int = ANIMATIONS[anim_name][0]
		var speed: float = ANIMATIONS[anim_name][1]
		var sheet: Texture2D = load("res://sprites/player/%s.png" % anim_name)
		var width := sheet.get_width() / float(count)
		frames.add_animation(anim_name)
		frames.set_animation_speed(anim_name, speed)
		for i in count:
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(i * width, 0, width, sheet.get_height())
			frames.add_frame(anim_name, frame)
	return frames

func _physics_process(_delta: float) -> void:
	velocity = Input.get_vector("sinistra", "destra", "su", "giu") * Balance.PLAYER_SPEED_PX
	move_and_slide()
	_update_animation()

func _update_animation() -> void:
	if velocity == Vector2.ZERO:
		sprite.play("idle_" + facing)
		return
	if absf(velocity.x) > absf(velocity.y):
		facing = "right" if velocity.x > 0 else "left"
	else:
		facing = "down" if velocity.y > 0 else "up"
	sprite.play("walk_" + facing)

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
