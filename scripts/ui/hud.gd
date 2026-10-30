class_name Hud
extends CanvasLayer
## Barra in alto, minimappa, avvisi, suggerimento "[E]" e pannello di debug (F3).

var info_label: Label
var help_label: Label
var prompt_label: Label
var toast_box: VBoxContainer
var debug_panel: PanelContainer
var debug_label: Label
var minimap: Minimap


func _ready() -> void:
	layer = 5
	process_mode = Node.PROCESS_MODE_ALWAYS
	var bar := ColorRect.new()
	bar.color = Color(0, 0, 0, 0.7)
	bar.size = Vector2(1280, 100)
	add_child(bar)
	info_label = UiKit.label("", 18)
	info_label.position = Vector2(16, 12)
	add_child(info_label)
	help_label = UiKit.label("", 14, Color(1, 1, 1, 0.7))
	help_label.position = Vector2(16, 46)
	add_child(help_label)
	minimap = Minimap.new()
	minimap.position = Vector2(1070, 2)
	add_child(minimap)
	prompt_label = UiKit.label("", 18, Color(1, 0.9, 0.5))
	prompt_label.position = Vector2(0, 692)
	prompt_label.size = Vector2(1280, 24)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(prompt_label)
	toast_box = VBoxContainer.new()
	toast_box.position = Vector2(80, 160)
	add_child(toast_box)
	debug_panel = PanelContainer.new()
	debug_panel.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0.8)))
	debug_panel.position = Vector2(860, 110)
	debug_panel.visible = false
	add_child(debug_panel)
	debug_label = UiKit.label("", 14, Color(0.6, 1, 0.6))
	debug_panel.add_child(debug_label)
	GameState.changed.connect(refresh)
	refresh()


func refresh() -> void:
	var p := GameState.player
	if p == null:
		return
	info_label.text = "Piano %d/7    Partecipanti: %d    HP %d/%d    Lv %d (XP %d/%d)    Monete %d    Carte diverse %d/30" % [
		GameState.floor_num, GameState.participants, p.hp, p.max_hp(), p.level, p.xp,
		GameState.xp_needed(), GameState.coins, GameState.distinct_cards()]
	var w := "%s (%s)" % [p.weapon_name(), WeaponsDB.POWER_NAMES[p.weapon_power]]
	help_label.text = "Arma: %s     [WASD] Muovi   [E] Interagisci   [I] Inventario   [F3] Debug   [F4] Carta debug" % w
	minimap.queue_redraw()
	if debug_panel.visible:
		_update_debug()


func set_prompt(text: String) -> void:
	prompt_label.text = text


func toast(text: String) -> void:
	var l := UiKit.label(text, 17, Color(1, 1, 0.8))
	toast_box.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(3.5)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func toggle_debug() -> void:
	debug_panel.visible = not debug_panel.visible
	refresh()


func _update_debug() -> void:
	var r := GameState.race
	var lines := PackedStringArray()
	lines.append("DEBUG")
	lines.append("Ora (timer nascosto): %s" % GameState.time_string())
	if GameState.floor_num == 1:
		lines.append("Gara attiva: %s   Qualificato: %s" % [r.get("active", false), r.get("qualified", false)])
		lines.append("Posti presi dagli NPC: %d/%d" % [GameState.race_npc_finished(), Balance.RACE_SLOTS])
		if r.get("active", false):
			lines.append("La gara finisce alle %s" % GameState.time_string(GameState.race_end_time()))
		lines.append("Carte diverse trovate: %d/%d" % [GameState.collected_ever.size(), Balance.RACE_DISTINCT_CARDS])
	lines.append("Numero admin: %s" % GameState.phone_number)
	lines.append("Bonus drop carte: +%d%%" % int(GameState.drop_bonus * 100))
	var legend_left := 0
	for id in CardsDB.ids_of_rarity("leggendaria"):
		legend_left += GameState.card_pool.get(id, 0)
	lines.append("Leggendarie ancora da trovare nella run: %d   Gabbie: %d" % [legend_left, GameState.card_pool.get("gabbia", 0)])
	var hidden := 0
	for id in GameState.current_floor()["rooms"]:
		var rm: Dictionary = GameState.room(id)
		if rm["secret"] and not rm["revealed"]:
			hidden += 1
	lines.append("Stanze segrete non scoperte su questo piano: %d" % hidden)
	debug_label.text = "\n".join(lines)
