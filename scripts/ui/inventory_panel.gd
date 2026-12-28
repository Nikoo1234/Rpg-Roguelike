class_name InventoryPanel
extends CanvasLayer
## Inventario [I]: statistiche, arma, oggetti e carte (con "Usa" per quelle usabili in esplorazione).

var exploration: Node
var content: VBoxContainer


func _ready() -> void:
	layer = 15
	process_mode = Node.PROCESS_MODE_ALWAYS
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.box(Color(0.08, 0.08, 0.12)))
	panel.position = Vector2(120, 50)
	add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	vb.add_child(UiKit.label("INVENTARIO   ([I] o [Esc] per chiudere)", 22, Color(1, 0.85, 0.4)))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1010, 560)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)
	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 6)
	scroll.add_child(content)
	visible = false
	GameState.changed.connect(func():
		if visible:
			_rebuild())


func _unhandled_input(event: InputEvent) -> void:
	var toggle := event.is_action_pressed("inventario")
	var close := visible and event.is_action_pressed("ui_cancel")
	if not (toggle or close):
		return
	if exploration.combat != null or exploration.dialog.visible:
		return
	visible = false if close else not visible
	if visible:
		_rebuild()
	exploration.refresh_pause()
	get_viewport().set_input_as_handled()


func _rebuild() -> void:
	UiKit.clear(content)
	var p := GameState.player
	_section("Personaggio")
	content.add_child(UiKit.label("Livello %d   XP %d/%d   HP %d/%d   Armatura %s   Monete %d" % [
		p.level, p.xp, GameState.xp_needed(), p.hp, p.max_hp(), str(p.armor), GameState.coins]))
	var stats := PackedStringArray()
	for s in Balance.STAT_IDS:
		stats.append("%s %s" % [Balance.STAT_NAMES[s], str(p.stats[s])])
	content.add_child(UiKit.label("   ".join(stats)))

	_section("Arma")
	var effects := PackedStringArray()
	for e in p.weapon_effects:
		effects.append(WeaponsDB.EFFECTS[e]["name"])
	content.add_child(UiKit.label("%s — %s — scala con %s — effetti: %s" % [
		p.weapon_name(), WeaponsDB.POWER_NAMES[p.weapon_power], WeaponsDB.scaling_text(p.weapon_id),
		", ".join(effects) if not effects.is_empty() else "nessuno"]))

	_section("Oggetti")
	if GameState.items.is_empty():
		content.add_child(UiKit.label("Nessun oggetto.", 16, Color(1, 1, 1, 0.6)))
	for id in GameState.items:
		var irow := HBoxContainer.new()
		irow.add_theme_constant_override("separation", 10)
		var il := UiKit.label("%s  x%d   %s" % [ItemsDB.name_of(id), GameState.items[id], ItemsDB.desc_of(id)], 15)
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		il.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		irow.add_child(il)
		if ItemsDB.usable_in_exploration(id):
			var ib := Button.new()
			ib.text = "Usa"
			ib.focus_mode = Control.FOCUS_NONE
			ib.pressed.connect(_use_item.bind(id))
			irow.add_child(ib)
		content.add_child(irow)

	_section("Carte (%d/30 diverse)" % GameState.distinct_cards())
	if GameState.cards.is_empty():
		content.add_child(UiKit.label("Nessuna carta.", 16, Color(1, 1, 1, 0.6)))
	for id in CardsDB.CARDS:
		if not GameState.has_card(id):
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var dot := ColorRect.new()
		dot.color = CardsDB.color_of(id)
		dot.custom_minimum_size = Vector2(14, 14)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(dot)
		var c: Dictionary = CardsDB.CARDS[id]
		var l := UiKit.label("%s  x%d   [%s, %s]  %s" % [c["name"], GameState.cards[id],
			CardsDB.RARITY_NAMES[c["rarity"]], c["kind"], c["desc"]], 15)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if exploration.can_use_in_exploration(id):
			var b := Button.new()
			b.text = "Usa"
			b.focus_mode = Control.FOCUS_NONE
			b.pressed.connect(_use.bind(id))
			row.add_child(b)
		content.add_child(row)


func _section(title: String) -> void:
	content.add_child(UiKit.label(title, 19, Color(0.6, 0.85, 1.0)))


func _use_item(id: String) -> void:
	exploration.use_item_exploration(id)


func _use(id: String) -> void:
	visible = false
	exploration.refresh_pause()
	exploration.use_card_exploration(id)
