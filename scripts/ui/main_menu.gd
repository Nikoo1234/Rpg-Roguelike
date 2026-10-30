extends Control
## Menu iniziale: si sceglie l'arma di partenza e inizia la run.


func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.07, 0.1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)
	vb.add_child(UiKit.label("PROGETTO GIOCO 1", 40, Color(1, 0.85, 0.4)))
	var plot := UiKit.label("Sei una delle 100 persone spedite dal Creatore su un'isola sperduta nel nulla.\n"
		+ "Sopravvivi fino alla fine: sconfiggi gli altri partecipanti nel torneo e infine il Creatore,\n"
		+ "oppure colleziona tutte le 30 carte e portale al Creatore senza morire.", 16)
	vb.add_child(plot)
	vb.add_child(UiKit.label("Scegli la tua arma iniziale:", 20, Color(0.6, 0.85, 1.0)))
	var first := true
	for id in WeaponsDB.WEAPONS:
		var b := Button.new()
		b.text = "%s   (scala con %s)" % [WeaponsDB.name_of(id), WeaponsDB.scaling_text(id)]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_start.bind(id))
		vb.add_child(b)
		if first:
			b.grab_focus.call_deferred()
			first = false


func _start(weapon_id: String) -> void:
	GameState.new_run(weapon_id)
	get_tree().change_scene_to_file("res://scenes/exploration.tscn")
