extends Control
## Schermata finale: morte o vittoria (torneo o carte).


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
	vb.add_theme_constant_override("separation", 16)
	center.add_child(vb)
	vb.add_child(UiKit.label(GameState.end_title, 40, Color(1, 0.85, 0.4)))
	vb.add_child(UiKit.label(GameState.end_text, 18))
	var b := Button.new()
	b.text = "Torna al menu"
	b.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	vb.add_child(b)
	b.grab_focus.call_deferred()
