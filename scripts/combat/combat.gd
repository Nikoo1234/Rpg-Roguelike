extends CanvasLayer
## Modalità combattimento: a turni, vecchio stile (tipo Dragon Quest / Pokémon).
## Usata contro i mostri delle stanze, nelle arene contro i combattenti e contro il Creatore.

signal finished(result: String)  # "vittoria", "sconfitta", "fuga", "gabbia"

# Carte che i combattenti nemici possono usare contro di te (per ora niente Folletto).
const ENEMY_CARDS = [
	"veleno", "riduci_difesa", "riduci_attacco", "aumenta_difesa", "aumenta_attacco",
	"resuscita", "lupo", "coltello", "petardi", "blocca_tutto", "gabbia",
]

var player: Fighter
var enemies: Array = []
var ctx := {}
var queue: Array = []
var round_num := 0
var ended := false
var views := {}
var log_lines: Array = []

var menu_box: VBoxContainer
var log_label: Label
var round_label: Label


## ctx: {"arena": bool, "creator": bool}
func setup(p_enemies: Array, p_ctx: Dictionary) -> void:
	enemies = p_enemies
	ctx = p_ctx


func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	player = GameState.player
	player.status.clear()
	_build_ui()
	var names := PackedStringArray()
	for e: Fighter in enemies:
		names.append(e.display_name)
	_log("Inizia il combattimento contro: %s" % ", ".join(names))
	_new_round.call_deferred()


# --- Turni ---

func _new_round() -> void:
	if ended:
		return
	round_num += 1
	round_label.text = "Turno %d" % round_num
	var order: Array = [player] + _alive_enemies()
	# Chi ha più Velocità inizia per primo.
	order.sort_custom(func(a: Fighter, b: Fighter): return _speed_key(a) > _speed_key(b))
	queue.clear()
	for f: Fighter in order:
		queue.append(f)
		var every := _extra_turn_every(f)
		if every > 0 and round_num % every == 0:
			queue.append(f)  # due turni di seguito
	_next_turn()


func _speed_key(f: Fighter) -> float:
	return f.get_stat("velocita") + (0.001 if f.is_player else 0.0)


## Ogni quanti turni questo combattente ha 2 turni di fila (0 = mai). Vedi Balance.SPEED_TIERS.
func _extra_turn_every(f: Fighter) -> int:
	var theirs := -INF
	if f.is_player:
		for e: Fighter in _alive_enemies():
			theirs = maxf(theirs, e.get_stat("velocita"))
	else:
		theirs = player.get_stat("velocita")
	var diff := f.get_stat("velocita") - theirs
	for tier in Balance.SPEED_TIERS:
		if diff >= tier[0]:
			return tier[1]
	return 0


func _next_turn() -> void:
	if _check_end():
		return
	if queue.is_empty():
		_new_round()
		return
	var f: Fighter = queue.pop_front()
	if not f.is_alive():
		_next_turn()
		return
	_highlight(f)
	f.status.erase("blocca_tutto")  # vale solo fino al proprio turno successivo
	_tick_dots(f)
	_refresh()
	if _check_end():
		return
	if not f.is_alive():
		await _wait(0.5)
		_next_turn()
		return
	if f.status.has("congelato"):
		_log("%s è congelato e salta il turno." % f.display_name)
		_end_turn(f)
		_refresh()
		await _wait(0.7)
		_next_turn()
		return
	if not f.is_player and f.is_stunned() and GameState.rng.randf() < Balance.STUN_SKIP_CHANCE:
		_log("%s è stordito e non riesce ad attaccare." % f.display_name)
		_end_turn(f)
		_refresh()
		await _wait(0.7)
		_next_turn()
		return
	if f.is_player:
		_show_main_menu()
	else:
		await _wait(0.5)
		_enemy_act(f)
		_wolf_attack(f)
		_end_turn(f)
		_refresh()
		await _wait(0.7)
		_next_turn()


func _tick_dots(f: Fighter) -> void:
	for key in ["bruciatura", "veleno", "veleno_arma"]:
		if f.status.has(key) and f.is_alive():
			var dmg := f.take_true_damage(f.status[key]["dot"])
			_log("%s subisce %d danni (%s)." % [f.display_name, dmg, FighterView.STATUS_NAMES[key]])
			_check_revive(f)


func _end_turn(f: Fighter) -> void:
	for key in f.status.keys():
		if key == "blocca_tutto":
			continue
		f.status[key]["turns"] -= 1
		if f.status[key]["turns"] <= 0:
			f.status.erase(key)


func _apply_status(target: Fighter, key: String, turns: int, dot := 0.0) -> void:
	target.status[key] = {"turns": turns, "dot": dot}


func _do_attack(att: Fighter, def: Fighter) -> void:
	if _blocked(def):
		return
	var hit := clampf(Balance.BASE_HIT + (att.get_stat("destrezza") - def.get_stat("destrezza")) * Balance.DEX_HIT,
		Balance.MIN_HIT, Balance.MAX_HIT)
	if not def.status.has("congelato") and GameState.rng.randf() > hit:
		_log("%s attacca, ma %s schiva!" % [att.display_name, def.display_name])
		return
	var dmg := def.take_damage(att.attack_power())
	_log("%s colpisce %s: %d danni." % [att.display_name, def.display_name, dmg])
	# Effetti dell'arma potenziata: 3 turni, non stackabili.
	for eff in att.weapon_effects:
		var key: String = WeaponsDB.EFFECTS[eff]["status"]
		if not def.is_alive() or def.status.has(key):
			continue
		if GameState.rng.randf() < Balance.EFFECT_APPLY_CHANCE:
			var dot := 0.0
			if eff == "fuoco":
				dot = Balance.FIRE_DOT + att.get_stat("intelligenza") * Balance.INT_EFFECT_SCALE
			elif eff == "veleno":
				dot = Balance.VENOM_DOT + att.get_stat("intelligenza") * Balance.INT_EFFECT_SCALE
			_apply_status(def, key, Balance.EFFECT_TURNS, dot)
			_log("Effetto %s su %s!" % [WeaponsDB.EFFECTS[eff]["name"], def.display_name])
	_check_revive(def)


## Blocca Tutto: ferma qualsiasi attacco contro chi l'ha usata (tranne mosse speciali).
func _blocked(def: Fighter) -> bool:
	if def.status.has("blocca_tutto"):
		_log("Blocca Tutto ferma l'attacco contro %s!" % def.display_name)
		return true
	return false


func _opponents(f: Fighter) -> Array:
	if f.is_player:
		return _alive_enemies()
	return [player] if player.is_alive() else []


func _enemy_act(f: Fighter) -> void:
	var options: Array = []
	for id in f.cards:
		if f.cards[id] > 0 and _enemy_card_useful(f, id):
			options.append(id)
	if not options.is_empty() and GameState.rng.randf() < Balance.ENEMY_CARD_CHANCE:
		var id: String = options[GameState.rng.randi() % options.size()]
		f.cards[id] -= 1
		if f.cards[id] <= 0:
			f.cards.erase(id)
		_log("%s usa %s!" % [f.display_name, CardsDB.name_of(id)])
		if id == "gabbia":
			_log("Sei intrappolato nella Gabbia!")
			_finish("sconfitta")
			return
		_apply_card(f, player, id)
		return
	_do_attack(f, player)


func _enemy_card_useful(f: Fighter, id: String) -> bool:
	if not (id in ENEMY_CARDS):
		return false
	match id:
		"veleno":
			return not player.status.has("veleno")
		"riduci_difesa":
			return not player.status.has("difesa_giu")
		"riduci_attacco":
			return not player.status.has("attacco_giu")
		"aumenta_difesa":
			return not f.status.has("difesa_su")
		"aumenta_attacco":
			return not f.status.has("attacco_su")
		"resuscita":
			return not f.status.has("resuscita") and f.hp < f.max_hp() * 0.5
		"lupo":
			return not f.status.has("lupo")
		"blocca_tutto":
			return f.hp < f.max_hp() * 0.6
		"gabbia":
			return player.is_stunned()  # solo sotto il 25% di HP, come per te
	return true


func _wolf_attack(f: Fighter) -> void:
	if ended or not f.status.has("lupo") or not f.is_alive():
		return
	var targets := _opponents(f)
	if targets.is_empty():
		return
	var t: Fighter = targets[GameState.rng.randi() % targets.size()]
	if _blocked(t):
		return
	var dmg := t.take_damage(Balance.WOLF_DMG + f.get_stat("forza") * Balance.WOLF_FORZA)
	_log("Il lupo di %s morde %s: %d danni." % [f.display_name, t.display_name, dmg])
	_check_revive(t)


func _check_revive(f: Fighter) -> void:
	if f.hp <= 0 and f.status.has("resuscita"):
		f.status.erase("resuscita")
		f.hp = maxi(1, int(f.max_hp() * Balance.REVIVE_HP))
		_log("La Carta Resuscita riporta in vita %s!" % f.display_name)


func _check_end() -> bool:
	if ended:
		return true
	if not player.is_alive():
		_finish("sconfitta")
		return true
	if _alive_enemies().is_empty():
		_finish("vittoria")
		return true
	return false


func _finish(result: String) -> void:
	ended = true
	UiKit.clear(menu_box)
	match result:
		"vittoria":
			_log("Hai vinto il combattimento!")
		"sconfitta":
			_log("Sei stato sconfitto...")
		"fuga":
			_log("Sei fuggito dal combattimento.")
		"gabbia":
			_log("Il nemico è intrappolato: hai vinto!")
	_refresh()
	await _wait(1.3)
	player.status.clear()
	finished.emit(result)


func _alive_enemies() -> Array:
	return enemies.filter(func(e: Fighter): return e.is_alive())


func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout


# --- Azioni del giocatore ---

func _show_main_menu() -> void:
	UiKit.clear(menu_box)
	_add_button("Attacca  (%s)" % player.weapon_name(), func(): _choose_target(_player_attack))
	_add_button("Carte", _show_cards_menu)
	_add_button("Oggetti", _show_items_menu)


func _show_items_menu() -> void:
	UiKit.clear(menu_box)
	var any := false
	for id in GameState.items.keys():
		if ItemsDB.usable_in_combat(id):
			any = true
			_add_button("%s  x%d" % [ItemsDB.name_of(id), GameState.items[id]], _use_item.bind(id))
	if not any:
		_log("Non hai oggetti utilizzabili in combattimento.")
	_add_button("Indietro", _show_main_menu)


func _use_item(id: String) -> void:
	var text := ItemsDB.apply(id, player)
	if text == "":
		_log("%s ora non serve." % ItemsDB.name_of(id))
		return
	GameState.remove_item(id)
	_log(text)
	_refresh()
	_after_player_action()


func _choose_target(cb: Callable) -> void:
	var alive := _alive_enemies()
	if alive.size() == 1:
		cb.call(alive[0])
		return
	UiKit.clear(menu_box)
	for e: Fighter in alive:
		_add_button("%s  (%d HP)" % [e.display_name, e.hp], cb.bind(e))
	_add_button("Indietro", _show_main_menu)


func _player_attack(target: Fighter) -> void:
	UiKit.clear(menu_box)
	_do_attack(player, target)
	_after_player_action()


func _card_usable(id: String) -> bool:
	if CardsDB.CARDS[id]["kind"] == "combattimento":
		return true
	var arena: bool = ctx.get("arena", false)
	match id:
		"fuoco", "ghiaccio", "cibo", "return":
			return not arena  # "fuori dalle arene" / fuga solo nei dungeon
		"gabbia":
			return true
		"folletto":
			return arena and not ctx.get("creator", false)  # ruba carte ai combattenti
	return false


func _show_cards_menu() -> void:
	UiKit.clear(menu_box)
	var any := false
	for id in CardsDB.CARDS:
		if GameState.has_card(id) and _card_usable(id):
			any = true
			_add_button("%s  x%d" % [CardsDB.name_of(id), GameState.cards[id]], _use_card.bind(id))
	if not any:
		_log("Non hai carte utilizzabili in questo combattimento.")
	_add_button("Indietro", _show_main_menu)


func _use_card(id: String) -> void:
	match id:
		"veleno", "riduci_difesa", "riduci_attacco", "coltello", "fuoco", "ghiaccio", "gabbia", "folletto":
			_choose_target(_use_card_on.bind(id))
		_:
			_use_card_on(null, id)


func _use_card_on(target: Fighter, id: String) -> void:
	match id:
		"gabbia":
			if not target.is_stunned():
				_log("La Gabbia funziona solo su un nemico stordito (HP sotto il %d%%)." % int(Balance.STUN_HP_THRESHOLD * 100))
				_show_main_menu()
				return
			GameState.use_card(id)
			_log("Hai intrappolato %s nella Gabbia!" % target.display_name)
			_finish("gabbia")
			return
		"return":
			GameState.use_card(id)
			_finish("fuga")
			return
	GameState.use_card(id)
	UiKit.clear(menu_box)
	if id == "folletto":
		var keys: Array = target.cards.keys()
		if keys.is_empty():
			_log("Il folletto non trova carte da rubare a %s." % target.display_name)
		else:
			var k: String = keys[GameState.rng.randi() % keys.size()]
			target.cards[k] -= 1
			if target.cards[k] <= 0:
				target.cards.erase(k)
			GameState.add_card(k)
			_log("Il folletto ruba %s a %s!" % [CardsDB.name_of(k), target.display_name])
	else:
		_apply_card(player, target, id)
	_refresh()
	_after_player_action()


## Effetto di una carta, valido sia per il giocatore sia per i combattenti nemici.
func _apply_card(user: Fighter, target: Fighter, id: String) -> void:
	var intel := user.get_stat("intelligenza")
	var forza := user.get_stat("forza")
	match id:
		"veleno":
			_apply_status(target, "veleno", Balance.POISON_CARD_TURNS, Balance.POISON_CARD_DOT + intel * Balance.POISON_CARD_INT)
			_log("%s è avvelenato per %d turni." % [target.display_name, Balance.POISON_CARD_TURNS])
		"riduci_difesa":
			_apply_status(target, "difesa_giu", Balance.BUFF_TURNS)
			_log("Difesa di %s ridotta." % target.display_name)
		"riduci_attacco":
			_apply_status(target, "attacco_giu", Balance.BUFF_TURNS)
			_log("Attacco di %s ridotto." % target.display_name)
		"aumenta_difesa":
			_apply_status(user, "difesa_su", Balance.BUFF_TURNS + 1)
			_log("La difesa di %s aumenta." % user.display_name)
		"aumenta_attacco":
			_apply_status(user, "attacco_su", Balance.BUFF_TURNS + 1)
			_log("L'attacco di %s aumenta." % user.display_name)
		"resuscita":
			_apply_status(user, "resuscita", Balance.REVIVE_TURNS + 1)
			_log("Se %s muore nei prossimi %d turni tornerà in vita." % [user.display_name, Balance.REVIVE_TURNS])
		"lupo":
			_apply_status(user, "lupo", Balance.WOLF_TURNS)
			_log("Un lupo addomesticato aiuta %s per %d turni!" % [user.display_name, Balance.WOLF_TURNS])
		"coltello":
			if not _blocked(target):
				var dmg := target.take_damage(Balance.KNIFE_DMG + forza * Balance.KNIFE_FORZA)
				_log("Il coltello colpisce %s: %d danni." % [target.display_name, dmg])
				_check_revive(target)
		"petardi":
			for e: Fighter in _opponents(user):
				if _blocked(e):
					continue
				var dmg := e.take_damage(Balance.FIRECRACKER_DMG + forza * Balance.FIRECRACKER_FORZA)
				_log("I petardi colpiscono %s: %d danni." % [e.display_name, dmg])
				_check_revive(e)
		"blocca_tutto":
			_apply_status(user, "blocca_tutto", 1)
			_log("Blocca Tutto: il prossimo turno avversario contro %s sarà bloccato." % user.display_name)
		"fuoco":
			_apply_status(target, "bruciatura", Balance.FIRE_CARD_TURNS, Balance.FIRE_DOT + intel * Balance.INT_EFFECT_SCALE)
			_log("%s prende fuoco!" % target.display_name)
		"ghiaccio":
			_apply_status(target, "congelato", Balance.ICE_CARD_TURNS)
			_log("%s è immobilizzato dal ghiaccio." % target.display_name)
		"cibo":
			user.heal(Balance.FOOD_HEAL + intel * Balance.FOOD_INT)
			_log("%s mangia e recupera vita." % user.display_name)


func _after_player_action() -> void:
	UiKit.clear(menu_box)
	_wolf_attack(player)
	_end_turn(player)
	_refresh()
	await _wait(0.6)
	_next_turn()


# --- Interfaccia ---

func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.22, 0.07, 0.07) if ctx.get("arena", false) else Color(0.07, 0.09, 0.15)
	root.add_child(bg)

	var title_text := "COMBATTIMENTO"
	if ctx.get("creator", false):
		title_text = "SCONTRO FINALE: IL CREATORE"
	elif ctx.get("arena", false):
		title_text = "ARENA - PIANO %d" % GameState.floor_num
	var title := UiKit.label(title_text, 26, Color(1, 0.85, 0.4))
	title.position = Vector2(40, 18)
	root.add_child(title)
	round_label = UiKit.label("", 18)
	round_label.position = Vector2(1120, 24)
	root.add_child(round_label)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 40)
	row.position = Vector2(0, 80)
	row.size = Vector2(1280, 260)
	root.add_child(row)
	for e: Fighter in enemies:
		var v := FighterView.new(e)
		row.add_child(v)
		views[e] = v

	var pv := FighterView.new(player)
	pv.position = Vector2(50, 400)
	root.add_child(pv)
	views[player] = pv

	var log_panel := PanelContainer.new()
	log_panel.add_theme_stylebox_override("panel", UiKit.box(Color(0, 0, 0, 0.5)))
	log_panel.position = Vector2(290, 400)
	log_panel.custom_minimum_size = Vector2(600, 290)
	root.add_child(log_panel)
	log_label = UiKit.label("", 16)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_label.custom_minimum_size = Vector2(570, 0)
	log_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	log_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	log_panel.add_child(log_label)

	var menu_panel := PanelContainer.new()
	menu_panel.add_theme_stylebox_override("panel", UiKit.box(Color(0.1, 0.1, 0.18)))
	menu_panel.position = Vector2(910, 400)
	menu_panel.custom_minimum_size = Vector2(330, 290)
	root.add_child(menu_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	menu_panel.add_child(scroll)
	menu_box = VBoxContainer.new()
	menu_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_box.add_theme_constant_override("separation", 8)
	scroll.add_child(menu_box)


func _add_button(text: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(cb)
	menu_box.add_child(b)
	if menu_box.get_child_count() == 1:
		b.grab_focus.call_deferred()


func _highlight(f: Fighter) -> void:
	for k in views:
		views[k].set_active(k == f)


func _refresh() -> void:
	for v in views.values():
		v.refresh()


func _log(text: String) -> void:
	log_lines.append(text)
	while log_lines.size() > 10:
		log_lines.pop_front()
	log_label.text = "\n".join(PackedStringArray(log_lines))
