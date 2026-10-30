class_name FighterView
extends VBoxContainer
## Riquadro di un partecipante al combattimento: forma, nome, barra HP, effetti.

const STATUS_NAMES = {
	"lento": "Lento",
	"bruciatura": "Brucia",
	"veleno_arma": "Veleno (arma)",
	"veleno": "Avvelenato",
	"attacco_su": "Att+",
	"attacco_giu": "Att-",
	"difesa_su": "Dif+",
	"difesa_giu": "Dif-",
	"congelato": "Congelato",
	"resuscita": "Resuscita",
	"blocca_tutto": "Blocca tutto",
	"lupo": "Lupo",
}

var fighter: Fighter
var icon: ShapeIcon
var name_label: Label
var hp_bar: ProgressBar
var info_label: Label


func _init(f: Fighter) -> void:
	fighter = f
	custom_minimum_size = Vector2(210, 0)
	alignment = BoxContainer.ALIGNMENT_CENTER
	icon = ShapeIcon.new()
	icon.kind = f.shape
	icon.color = f.color
	icon.radius = 50.0 if f.is_strong else 40.0
	if f.shape == "esagono":
		icon.radius = 55.0
	add_child(icon)
	name_label = UiKit.label("%s  Lv %d" % [f.display_name, f.level], 18)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(name_label)
	hp_bar = ProgressBar.new()
	hp_bar.show_percentage = false
	hp_bar.custom_minimum_size = Vector2(190, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.85, 0.4) if f.is_player else Color(0.9, 0.3, 0.3)
	hp_bar.add_theme_stylebox_override("fill", fill)
	add_child(hp_bar)
	info_label = UiKit.label("", 14)
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_label.custom_minimum_size = Vector2(210, 0)
	add_child(info_label)
	refresh()


func refresh() -> void:
	hp_bar.max_value = fighter.max_hp()
	hp_bar.value = fighter.hp
	var parts := PackedStringArray(["HP %d/%d" % [fighter.hp, fighter.max_hp()]])
	for k in fighter.status:
		parts.append("%s(%d)" % [STATUS_NAMES.get(k, k), fighter.status[k]["turns"]])
	if fighter.is_stunned():
		parts.append("STORDITO")
	info_label.text = "  ".join(parts)
	icon.modulate = Color(1, 1, 1, 1) if fighter.is_alive() else Color(1, 1, 1, 0.2)


func set_active(on: bool) -> void:
	name_label.modulate = Color(1, 0.9, 0.3) if on else Color.WHITE
