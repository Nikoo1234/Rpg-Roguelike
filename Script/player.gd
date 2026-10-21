extends CharacterBody2D

@export var speed := 80.0
@onready var anim := $AnimatedSprite2D

var last_direction := Vector2.DOWN

# settore : [nome camminata, nome idle]
const ANIMS := {
	 0: ["player_walk_right",             "player_idle_right"],
	 1: ["diagonale_giu_destra",   "idle_giu_destra"],
	 2: ["player_walk_down",       "player_idle_down"],
	 3: ["diagonale_giu_sinistra", "idle_giu_sinistra"],
	 4: ["player_walk_left",       "player_idle_left"],
	-4: ["player_walk_left",       "player_idle_left"],
	-3: ["diagonale_su_sinistra",  "idle_su_sinistra"],
	-2: ["player_walk_up",                "player_idle_up"],
	-1: ["diagonale_su_destra",    "idle_su_destra"],
}

func _physics_process(_delta):
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()

	if direction == Vector2.ZERO:
		update_animation(last_direction, 1)   # 1 = idle
	else:
		last_direction = direction
		update_animation(direction, 0)        # 0 = camminata


func update_animation(dir: Vector2, tipo: int) -> void:
	var sector = int(round(dir.angle() / (PI / 4)))
	anim.flip_h = false
	anim.play(ANIMS[sector][tipo])
