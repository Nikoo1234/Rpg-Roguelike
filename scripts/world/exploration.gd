extends Node2D
## Modalità esplorazione: vista dall'alto, una stanza alla volta (stile Isaac).

const ROOM_RECT := Rect2(60, 120, 1160, 560)
const WALL := 20.0
const DOOR_W := 120.0
const WALL_COLOR := Color(0.55, 0.55, 0.6)
const CombatScene := preload("res://scenes/combat.tscn")

const ROOM_COLORS = {
	"iniziale": Color(0.22, 0.24, 0.30),
	"mostri": Color(0.30, 0.19, 0.19),
	"npc": Color(0.19, 0.28, 0.21),
	"bonus": Color(0.27, 0.25, 0.17),
	"segreta": Color(0.24, 0.17, 0.30),
}
const ROOM_NAMES = {
	"iniziale": "Stanza iniziale",
	"mostri": "Stanza con mostri",
	"npc": "Stanza con NPC",
	"bonus": "Stanza bonus",
	"segreta": "Stanza segreta (caverna)",
}
const BONUS_NAMES = {
	"mercante": "Mercante",
	"fontana": "Fontana con NPC",
	"vuota": "Stanza vuota",
	"mostro_forte": "Mostro forte",
}
const QUEST_TEXT = {
	"moneta": "Mi servirebbe una moneta magica... non è che ne hai una? Se no, anche %d monete normali vanno bene." % Balance.QUEST_COIN_ALT,
	"fossile": "Sto cercando un fossile per la mia collezione. Me ne porti uno?\n(Ho visto dei mostri di questo piano con un fossile...)",
	"medicina": "Sto male da giorni... hai qualcosa per curarmi? Una medicina o una pozione.\n(Dicono che i mostri di questo piano abbiano delle pozioni antiveleno.)",
	"uccidi": "I mostri di questo piano mi terrorizzano. Puoi eliminarli tutti (entrambe le stanze)?",
	"oggetto": "Ho perso un oggetto in una caverna nascosta di questo piano. Me lo riporti?",
}
# Carte con il pulsante "Usa" nell'inventario. Le altre si usano in combattimento o nei dialoghi.
# Fuoco e Ghiaccio per ora si usano solo contro i mostri (in combattimento).
const EXPLORATION_CARDS = [
	"cibo", "acqua", "proteina", "forbice", "musica", "pietra", "statua", "fossile",
	"mercante", "xray", "return", "liana", "resuscita_npc",
]
const CARD_TO_ITEM = {"pietra": "pietra_preziosa", "statua": "statua", "fossile": "fossile"}

var room_root: Node2D
var player: Player
var hud: Hud
var dialog: DialogBox
var inventory: InventoryPanel
var combat: Node = null
var monster_nodes: Array = []
var music_heal_acc := 0.0
var transition_lock := false


func _ready() -> void:
	get_tree().paused = false
	room_root = Node2D.new()
	add_child(room_root)
	player = Player.new()
	add_child(player)
	hud = Hud.new()
	add_child(hud)
	inventory = InventoryPanel.new()
	inventory.exploration = self
	add_child(inventory)
	dialog = DialogBox.new()
	dialog.state_changed.connect(refresh_pause)
	add_child(dialog)
	GameState.notify.connect(hud.toast)
	_build_room(GameState.current_room, Vector2i.ZERO)
	hud.toast("Piano 1 - Sfida di corsa: trova %d carte diverse prima che finiscano i %d posti!" % [
		Balance.RACE_DISTINCT_CARDS, Balance.RACE_SLOTS])


func _process(delta: float) -> void:
	if GameState.music_left > 0.0:
		var step := minf(delta, GameState.music_left)
		GameState.music_left -= step
		music_heal_acc += GameState.player.max_hp() / Balance.MUSIC_DURATION * step
		if music_heal_acc >= 1.0:
			GameState.player.heal(floorf(music_heal_acc))
			music_heal_acc -= floorf(music_heal_acc)
			hud.refresh()
	var t := player.closest_interactable()
	hud.set_prompt("[E] " + t.title if t else "")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug"):
		hud.toggle_debug()
	elif event.is_action_pressed("debug_carta"):
		var id := GameState.draw_from_pool({"comune": 40, "non_comune": 30, "rara": 20, "speciale": 10})
		if id != "":
			GameState.add_card(id)


func refresh_pause() -> void:
	get_tree().paused = dialog.visible or inventory.visible or combat != null


func can_use_in_exploration(id: String) -> bool:
	return id in EXPLORATION_CARDS


# --- Costruzione della stanza ---

func _build_room(room_id: int, came_from: Vector2i, keep_pos := false) -> void:
	UiKit.clear(room_root)
	monster_nodes.clear()
	player.nearby.clear()
	var room: Dictionary = GameState.room(room_id)
	room["visited"] = true

	var bg := ColorRect.new()
	bg.position = ROOM_RECT.position
	bg.size = ROOM_RECT.size
	bg.color = ROOM_COLORS.get(room["type"], Color(0.2, 0.2, 0.2))
	room_root.add_child(bg)
	var title := UiKit.label(_room_title(room), 18, Color(1, 1, 1, 0.6))
	title.position = ROOM_RECT.position + Vector2(12, 8)
	room_root.add_child(title)

	var doors := {}
	for link in room["links"]:
		var other: Dictionary = GameState.room(link)
		var d: Vector2i = other["cell"] - room["cell"]
		doors[d] = link
	for d in FloorGenerator.DIRS:
		_build_side(d, doors.get(d, -1), room)

	if not keep_pos:
		if came_from == Vector2i.ZERO:
			player.position = ROOM_RECT.get_center() + Vector2(0, 120)
		else:
			player.position = _side_center(came_from) - Vector2(came_from) * 70.0
	_spawn_contents(room)
	hud.refresh()


func _room_title(room: Dictionary) -> String:
	var t: String = ROOM_NAMES.get(room["type"], "Stanza")
	if room["type"] == "bonus":
		t += " - " + BONUS_NAMES[room["subtype"]]
	return "Piano %d - %s" % [GameState.floor_num, t]


func _side_center(d: Vector2i) -> Vector2:
	return ROOM_RECT.get_center() + Vector2(d.x * ROOM_RECT.size.x * 0.5, d.y * ROOM_RECT.size.y * 0.5)


func _build_side(dir: Vector2i, target: int, room: Dictionary) -> void:
	var r := ROOM_RECT
	var full: Rect2
	if dir == Vector2i(0, -1):
		full = Rect2(r.position.x - WALL, r.position.y - WALL, r.size.x + WALL * 2, WALL)
	elif dir == Vector2i(0, 1):
		full = Rect2(r.position.x - WALL, r.end.y, r.size.x + WALL * 2, WALL)
	elif dir == Vector2i(-1, 0):
		full = Rect2(r.position.x - WALL, r.position.y, WALL, r.size.y)
	else:
		full = Rect2(r.end.x, r.position.y, WALL, r.size.y)
	if target < 0:
		_add_wall(full)
		return
	var gap: Rect2
	if dir.y != 0:
		var cx := r.get_center().x
		gap = Rect2(cx - DOOR_W / 2, full.position.y, DOOR_W, WALL)
		_add_wall(Rect2(full.position.x, full.position.y, gap.position.x - full.position.x, WALL))
		_add_wall(Rect2(gap.end.x, full.position.y, full.end.x - gap.end.x, WALL))
	else:
		var cy := r.get_center().y
		gap = Rect2(full.position.x, cy - DOOR_W / 2, WALL, DOOR_W)
		_add_wall(Rect2(full.position.x, full.position.y, WALL, gap.position.y - full.position.y))
		_add_wall(Rect2(full.position.x, gap.end.y, WALL, full.end.y - gap.end.y))
	# Muro invisibile dietro la porta: non si può uscire dalla stanza.
	var back := gap
	back.position += Vector2(dir) * WALL
	_add_wall(back, false)

	# Porta o buco nascosto: finché non lo scopri è identico al muro, ma ci si passa.
	var other: Dictionary = GameState.room(target)
	var vis := ColorRect.new()
	vis.position = gap.position
	vis.size = gap.size
	if other["secret"] and not other["revealed"]:
		vis.color = WALL_COLOR
	elif other["secret"] or room["secret"]:
		vis.color = Color(0.7, 0.4, 1.0)
	else:
		vis.color = Color(0.75, 0.6, 0.35)
	room_root.add_child(vis)
	var area := Area2D.new()
	area.position = gap.get_center()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = gap.size
	col.shape = shape
	area.add_child(col)
	area.body_entered.connect(_on_door_entered.bind(target, dir))
	room_root.add_child(area)


func _add_wall(rect: Rect2, visible_wall := true) -> void:
	if rect.size.x <= 0.0 or rect.size.y <= 0.0:
		return
	var body := StaticBody2D.new()
	body.position = rect.get_center()
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = rect.size
	col.shape = shape
	body.add_child(col)
	if visible_wall:
		var vis := ColorRect.new()
		vis.position = -rect.size / 2
		vis.size = rect.size
		vis.color = WALL_COLOR
		body.add_child(vis)
	room_root.add_child(body)


func _on_door_entered(body: Node, target: int, dir: Vector2i) -> void:
	if transition_lock or not (body is Player):
		return
	transition_lock = true
	_change_room.call_deferred(target, -dir)


func _change_room(target: int, came_from: Vector2i) -> void:
	GameState.current_room = target
	var room: Dictionary = GameState.room(target)
	var first_time: bool = not room["visited"]
	if room["secret"]:
		room["revealed"] = true
	# Entrare in una stanza costa tempo, anche se già esplorata. Le segrete contano come caverne.
	GameState.add_time(Balance.TIME_CAVE if room["secret"] else Balance.TIME_ROOM)
	_build_room(target, came_from)
	if first_time and room["secret"]:
		hud.toast("Hai trovato una caverna nascosta!")
	await get_tree().create_timer(0.25, false).timeout
	transition_lock = false


func _spawn_contents(room: Dictionary) -> void:
	var c := ROOM_RECT.get_center()
	match room["type"]:
		"iniziale":
			_spawn_object("Arena", c + Vector2(-380, -60), Color(1, 0.4, 0.4), _open_arena)
			var open: bool = GameState.arena_won.get(GameState.floor_num, false)
			_spawn_object("Scalinata (%s)" % ("aperta" if open else "chiusa"), c + Vector2(380, -60),
				Color(0.4, 1, 0.5) if open else Color(0.6, 0.6, 0.6), _use_stairs)
			if GameState.has_all_cards():
				_spawn_object("Cabina telefonica", c + Vector2(0, -150), Color(0.5, 0.8, 1), _use_phone)
			if GameState.card_route and GameState.floor_num == Balance.FLOOR_TABLE.size():
				_spawn_object("Il Creatore", c + Vector2(0, -10), Color(1.0, 0.85, 0.2), _talk_creator, "esagono", 45.0)
		"mostri":
			_spawn_monsters(room)
		"npc":
			_spawn_npc(room, c)
		"bonus":
			match room["subtype"]:
				"mercante":
					_spawn_object("Mercante", c, Color(1, 0.85, 0.3), _open_merchant.bind(room), "rettangolo")
				"fontana":
					_spawn_object("Fontana con NPC", c + Vector2(-160, 0), Color(0.3, 0.6, 1), _use_fountain)
					_spawn_npc(room, c + Vector2(160, 0))
				"mostro_forte":
					_spawn_monsters(room)
		"segreta":
			if not room["content_taken"]:
				_spawn_object("Scrigno", c, Color(0.8, 0.5, 1), _open_chest.bind(room))
	if room["weapon_fountain"] and not room["weapon_fountain_used"]:
		_spawn_object(Balance.WEAPON_FOUNTAIN_NAMES[GameState.floor_num], c + Vector2(0, -170), Color(0.3, 0.95, 0.95),
			_use_weapon_fountain.bind(room))
	if room["phone_note"] and GameState.has_all_cards():
		_spawn_object("Foglietto", ROOM_RECT.end - Vector2(90, 70), Color(0.95, 0.95, 0.95), _read_note)


func _spawn_object(title: String, pos: Vector2, color: Color, cb: Callable, kind := "oggetto", radius := 26.0) -> Interactable:
	var it := Interactable.new()
	it.radius = radius
	it.title = title
	it.kind = kind
	it.color = color
	it.on_use = cb
	it.position = pos
	room_root.add_child(it)
	return it


func _spawn_npc(room: Dictionary, pos: Vector2) -> void:
	var npc: Dictionary = room["npc"]
	var mark := "" if npc["kind"] == "parla" or npc["done"] else " (!)"
	_spawn_object("NPC" + mark, pos, Color(0.4, 0.9, 0.5), _talk_npc.bind(room), "rettangolo")


func _spawn_monsters(room: Dictionary) -> void:
	if room["cleared"]:
		return
	for m in room["monsters"]:
		var mn := MonsterNode.new()
		mn.strong = m["strong"]
		mn.bounds = ROOM_RECT.grow(-30)
		mn.target = player
		var pos := player.position
		for i in 30:
			pos = Vector2(randf_range(ROOM_RECT.position.x + 120, ROOM_RECT.end.x - 120),
				randf_range(ROOM_RECT.position.y + 100, ROOM_RECT.end.y - 100))
			if pos.distance_to(player.position) > 300.0:
				break
		mn.position = pos
		mn.touched_player.connect(_on_monster_touched)
		room_root.add_child(mn)
		monster_nodes.append(mn)


# --- Combattimenti ---

func _open_combat(enemies: Array, ctx: Dictionary, on_end: Callable) -> void:
	combat = CombatScene.instantiate()
	combat.setup(enemies, ctx)
	var done := func(result: String) -> void:
		combat.queue_free()
		combat = null
		refresh_pause()
		on_end.call(result)
	combat.finished.connect(done, CONNECT_ONE_SHOT)
	add_child(combat)
	refresh_pause()


func _on_monster_touched() -> void:
	if combat == null and not dialog.visible:
		_start_monster_fight.call_deferred()


func _start_monster_fight() -> void:
	if combat != null:
		return
	var room: Dictionary = GameState.room(GameState.current_room)
	if room["cleared"] or room["monsters"].is_empty():
		return
	var enemies: Array = []
	for m in room["monsters"]:
		enemies.append(EnemyFactory.monster(GameState.floor_num, m["strong"], GameState.rng))
	_open_combat(enemies, {"arena": false}, _on_monster_fight_end.bind(room, enemies))


func _on_monster_fight_end(result: String, room: Dictionary, enemies: Array) -> void:
	if result == "sconfitta":
		_game_over()
		return
	GameState.add_time(Balance.TIME_MONSTER)
	if result == "fuga":
		for m in monster_nodes:
			if is_instance_valid(m):
				m.grace = 2.0
		hud.toast("Sei fuggito!")
		return
	room["monsters"] = []
	room["cleared"] = true
	for m in monster_nodes:
		if is_instance_valid(m):
			m.queue_free()
	monster_nodes.clear()
	var rng := GameState.rng
	var xp := 0
	var gained := 0
	var drops: Array = []
	for e: Fighter in enemies:
		xp += Balance.MONSTER_XP * GameState.floor_num * (2 if e.is_strong else 1)
		gained += rng.randi_range(Balance.MONSTER_COINS[0], Balance.MONSTER_COINS[1])
		var card := ""
		if e.is_strong and rng.randf() < Balance.STRONG_RARE_CHANCE:
			card = GameState.draw_from_pool({"rara": 1})
		elif rng.randf() < Balance.MONSTER_CARD_CHANCE + GameState.drop_bonus:
			card = GameState.draw_from_pool(Balance.MONSTER_DROP_WEIGHTS)
		if card != "":
			drops.append(card)
	GameState.coins += gained
	hud.toast("Vittoria! +%d XP, +%d monete" % [xp, gained])
	for card in drops:
		GameState.add_card(card)
	for e in enemies:
		if rng.randf() < Balance.MONSTER_ITEM_CHANCE:
			GameState.add_item(ItemsDB.random_consumable(rng))
	# Oggetti che servono alle quest degli NPC di questo piano.
	for it in room["quest_drops"]:
		GameState.add_item(it)
	room["quest_drops"] = []
	_reward_xp(xp)


func _reward_xp(xp: int) -> void:
	GameState.gain_xp(xp)
	_process_level_ups()


func _process_level_ups() -> void:
	if GameState.pending_level_ups <= 0:
		return
	choose_stat("Livello %d!" % GameState.player.level, "Scegli una statistica da aumentare di 1.", [],
		func(stat: String) -> void:
			GameState.pending_level_ups -= 1
			GameState.raise_stat(stat, 1.0)
			GameState.player.heal(GameState.player.max_hp() * Balance.LEVEL_UP_HEAL)
			_process_level_ups())


func choose_stat(title: String, text: String, exclude: Array, cb: Callable) -> void:
	var opts: Array = []
	for s in Balance.STAT_IDS:
		if s in exclude:
			continue
		opts.append(["%s  (ora %s)" % [Balance.STAT_NAMES[s], str(GameState.player.stats[s])], cb.bind(s)])
	dialog.open(title, text, opts)


func _game_over() -> void:
	GameState.end_game("SEI MORTO", "La tua run finisce al piano %d. Partecipanti rimasti: %d." % [
		GameState.floor_num, GameState.participants])


# --- Stanza iniziale: arena, scalinata, cabina telefonica ---

func _open_arena() -> void:
	var f := GameState.floor_num
	var fl := GameState.current_floor()
	if GameState.arena_won.get(f, false):
		dialog.open("Arena", "Hai già superato l'arena di questo piano: la scalinata è aperta.", [["Ok", Callable()]])
		return
	if f == 1 and GameState.race.get("active", false):
		dialog.open("Arena", "L'arena del primo piano apre quando finisce la sfida di corsa (quando i %d posti sono esauriti)." % Balance.RACE_SLOTS,
			[["Ok", Callable()]])
		return
	if fl["arena_opponent"] == null:
		fl["arena_opponent"] = EnemyFactory.combatant(f, GameState.rng)
	var opp: Fighter = fl["arena_opponent"]
	var row: Array = Balance.FLOOR_TABLE[f - 1]
	var text := "Arena del piano %d\nPartecipanti: %d → %d\n\nIl tuo avversario: %s (Lv %d)" % [
		f, row[0], row[1], opp.display_name, opp.level]
	var opts: Array = [["Combatti", _start_arena_fight.bind(opp, false)]]
	if GameState.has_card("xray"):
		opts.append(["Usa Carta Xray (informazioni sull'avversario)", _xray_opponent.bind(opp)])
	opts.append(["Torna indietro", Callable()])
	dialog.open("Arena", text, opts)


func _xray_opponent(opp: Fighter) -> void:
	GameState.use_card("xray")
	var known := PackedStringArray()
	var unknown := 0
	for id in opp.cards:
		if GameState.collected_ever.has(id):
			known.append("%s x%d" % [CardsDB.name_of(id), opp.cards[id]])
		else:
			unknown += opp.cards[id]
	var text := "Vita: %d/%d\nArma: %s\nCarte: %s" % [opp.hp, opp.max_hp(), opp.weapon_name(),
		", ".join(known) if not known.is_empty() else "nessuna che conosci"]
	if unknown > 0:
		text += "\n(+%d carte che non hai mai collezionato)" % unknown
	dialog.open("Xray: " + opp.display_name, text, [["Torna all'arena", _open_arena]])


func _start_arena_fight(opp: Fighter, creator: bool) -> void:
	opp.hp = opp.max_hp()
	opp.status.clear()
	_open_combat([opp], {"arena": true, "creator": creator}, _on_arena_end.bind(opp, creator))


func _on_arena_end(result: String, opp: Fighter, creator: bool) -> void:
	if result == "sconfitta":
		_game_over()
		return
	if creator:
		GameState.end_game("HAI VINTO IL TORNEO!", "Hai sconfitto il Creatore e sei sopravvissuto fino alla fine.")
		return
	var f := GameState.floor_num
	GameState.arena_won[f] = true
	GameState.participants = Balance.FLOOR_TABLE[f - 1][1]
	if result == "vittoria":
		GameState.killed.append(opp.display_name)
	var gained := GameState.rng.randi_range(Balance.ARENA_COINS[0], Balance.ARENA_COINS[1])
	GameState.coins += gained
	hud.toast("Hai vinto l'arena! Restano %d partecipanti. La scalinata è aperta. (+%d monete)" % [GameState.participants, gained])
	_build_room(GameState.current_room, Vector2i.ZERO, true)
	_reward_xp(Balance.ARENA_XP * f)


func _use_stairs() -> void:
	var f := GameState.floor_num
	if not GameState.arena_won.get(f, false):
		var extra := " (oppure qualificati nella sfida di corsa)" if f == 1 else ""
		dialog.open("Scalinata", "La scalinata è chiusa durante la fase di esplorazione. Vinci l'arena per aprirla%s." % extra,
			[["Ok", Callable()]])
		return
	if f == Balance.FLOOR_TABLE.size():
		dialog.open("Cima della torre", "Sei l'ultimo partecipante rimasto. In cima ti aspetta il Creatore.", [
			["Affronta il Creatore", func(): _start_arena_fight(EnemyFactory.creator(), true)],
			["Non ancora", Callable()],
		])
		return
	dialog.open("Scalinata", "Vuoi salire al piano %d?" % (f + 1), [
		["Sali", _go_up],
		["Non ancora", Callable()],
	])


func _go_up() -> void:
	GameState.go_up()
	_build_room(GameState.current_room, Vector2i.ZERO)
	hud.toast("Piano %d - Partecipanti: %d" % [GameState.floor_num, GameState.participants])


func _use_phone() -> void:
	var f := GameState.floor_num
	if GameState.phone_tried.get(f, false):
		dialog.open("Cabina telefonica", "Hai già sbagliato numero su questo piano. Riprova al piano successivo.", [["Ok", Callable()]])
		return
	if GameState.distinct_cards() < CardsDB.CARDS.size():
		dialog.open("Cabina telefonica", "Per chiamare l'admin servono tutte e 30 le carte (ne hai %d diverse)." % GameState.distinct_cards(),
			[["Ok", Callable()]])
		return
	dialog.open_input("Cabina telefonica", "Hai tutte e 30 le carte. Componi il numero dell'admin:", _dial)


func _dial(number: String) -> void:
	if number.strip_edges() == GameState.phone_number:
		dialog.open("Cabina telefonica", "L'admin risponde: \"Hai tutte le carte. Vieni da me, all'ultimo piano.\"", [
			["Vai dal Creatore", func():
				GameState.go_to_creator()
				_build_room(GameState.current_room, Vector2i.ZERO)
				hud.toast("Sei all'ultimo piano. Il Creatore ti aspetta.")],
		])
		return
	GameState.phone_tried[GameState.floor_num] = true
	dialog.open("Cabina telefonica", "Numero sbagliato. Potrai riprovare al piano successivo (le carte restano tue).", [["Ok", Callable()]])


## Percorso delle carte: il Creatore resta pacifico e accetta le 30 carte.
func _talk_creator() -> void:
	dialog.open("Il Creatore", "\"Hai collezionato tutte le mie carte senza morire. Consegnamele: sei libero.\"", [
		["Consegna le 30 carte", func(): GameState.end_game("HAI VINTO CON LE CARTE!",
			"Hai consegnato tutte le carte al Creatore, che è rimasto pacifico. Sei sopravvissuto.")],
		["Non ancora", Callable()],
	])


func _read_note() -> void:
	dialog.open("Foglietto", "Sul foglietto c'è scritto un numero di telefono:\n\n%s" % GameState.phone_number, [["Ok", Callable()]])


# --- NPC, mercanti, fontane, scrigni ---

func _talk_npc(room: Dictionary) -> void:
	var npc: Dictionary = room["npc"]
	var opts: Array = []
	var text := ""
	if npc["kind"] == "parla":
		text = npc["line"]
	elif npc["done"]:
		text = "Grazie ancora per l'aiuto!"
	else:
		text = QUEST_TEXT[npc["kind"]]
		match npc["kind"]:
			"moneta":
				if GameState.has_card("moneta"):
					opts.append(["Dai la Carta Moneta Magica", func():
						GameState.use_card("moneta")
						_complete_quest(room, true)])
				opts.append(["Dai %d monete (ne hai %d)" % [Balance.QUEST_COIN_ALT, GameState.coins], func():
					GameState.coins -= Balance.QUEST_COIN_ALT
					_complete_quest(room, true), GameState.coins < Balance.QUEST_COIN_ALT])
			"fossile":
				if GameState.has_item("fossile"):
					opts.append(["Dai il Fossile", func():
						GameState.remove_item("fossile")
						_complete_quest(room, true)])
			"medicina":
				if GameState.has_card("medicina"):
					opts.append(["Usa la Carta Medicina", func():
						GameState.use_card("medicina")
						_complete_quest(room, true)])
				for it in ["antidoto", "pozione_cura", "pozione_grande"]:
					if GameState.has_item(it):
						opts.append(["Dai %s" % ItemsDB.name_of(it), func():
							GameState.remove_item(it)
							_complete_quest(room, true)])
			"oggetto":
				if GameState.has_item("oggetto_misterioso"):
					opts.append(["Dai l'Oggetto misterioso", func():
						GameState.remove_item("oggetto_misterioso")
						_complete_quest(room, true)])
			"uccidi":
				if _all_monster_rooms_cleared():
					opts.append(["Ho eliminato tutti i mostri", func(): _complete_quest(room, false)])
		if GameState.has_card("samaritano"):
			opts.append(["Usa la Carta Buon Samaritano", func():
				GameState.use_card("samaritano")
				_complete_quest(room, false)])
	if GameState.has_card("folletto") and not npc["robbed"]:
		opts.append(["Usa la Carta Folletto (ruba monete)", func():
			GameState.use_card("folletto")
			npc["robbed"] = true
			var c := GameState.rng.randi_range(Balance.FAIRY_COINS[0], Balance.FAIRY_COINS[1])
			GameState.coins += c
			hud.toast("Il folletto ruba %d monete!" % c)
			GameState.changed.emit()])
	opts.append(["Chiudi", Callable()])
	dialog.open("NPC", text, opts)


func _all_monster_rooms_cleared() -> bool:
	for id in GameState.current_floor()["rooms"]:
		var r: Dictionary = GameState.room(id)
		if r["type"] == "mostri" and not r["cleared"]:
			return false
	return true


## timed: le quest senza mostri costano 20 minuti.
func _complete_quest(room: Dictionary, timed: bool) -> void:
	room["npc"]["done"] = true
	if timed:
		GameState.add_time(Balance.TIME_QUEST)
	var c := GameState.rng.randi_range(Balance.QUEST_COINS[0], Balance.QUEST_COINS[1])
	GameState.coins += c
	hud.toast("Quest completata! +%d monete" % c)
	# Monete + carta leggendaria (mai la stessa a due NPC: ogni leggendaria ha 1 copia per run).
	var card := GameState.draw_from_pool(Balance.QUEST_CARD_WEIGHTS)
	if card == "":
		card = GameState.draw_from_pool({"speciale": 1})
	if card != "":
		GameState.add_card(card)
	GameState.changed.emit()
	_build_room(GameState.current_room, Vector2i.ZERO, true)


func _open_merchant(room: Dictionary) -> void:
	var m: Dictionary = room["merchant"]
	if not m["ready"]:
		m["stock"] = GameState.make_stock(Balance.MERCHANT_STOCK, Balance.MERCHANT_WEIGHTS)
		m["stock"].append_array(GameState.make_item_stock(Balance.MERCHANT_ITEM_STOCK))
		m["ready"] = true
	_open_shop(m["stock"], "Mercante")


func _open_shop(stock: Array, title: String) -> void:
	var opts: Array = []
	for entry in stock:
		if entry["sold"]:
			continue
		var price: int = entry["price"]
		var label := ""
		if entry.has("item"):
			label = "Compra %s - %d monete" % [ItemsDB.name_of(entry["item"]), price]
		else:
			var id: String = entry["card"]
			label = "Compra %s (%s) - %d monete" % [CardsDB.name_of(id), CardsDB.RARITY_NAMES[CardsDB.rarity_of(id)], price]
		opts.append([label, _buy.bind(entry, stock, title), GameState.coins < price])
	if GameState.has_item("pietra_preziosa"):
		opts.append(["Vendi Pietra preziosa (+%d monete)" % Balance.GEM_VALUE, func():
			GameState.remove_item("pietra_preziosa")
			GameState.coins += Balance.GEM_VALUE
			GameState.changed.emit()
			_open_shop(stock, title)])
	opts.append(["Chiudi", Callable()])
	var text := "Monete: %d" % GameState.coins
	if opts.size() == 1:
		text += "\nIl mercante non ha più niente da vendere."
	dialog.open(title, text, opts)


func _buy(entry: Dictionary, stock: Array, title: String) -> void:
	GameState.coins -= entry["price"]
	entry["sold"] = true
	if entry.has("item"):
		GameState.add_item(entry["item"])
	else:
		GameState.add_card(entry["card"])
	_open_shop(stock, title)


func _use_fountain() -> void:
	var opts: Array = []
	opts.append(["Butta %d monete nella fontana (ne hai %d)" % [Balance.FOUNTAIN_COIN_COST, GameState.coins], func():
		GameState.coins -= Balance.FOUNTAIN_COIN_COST
		GameState.drop_bonus += Balance.FOUNTAIN_DROP_BONUS
		GameState.changed.emit()
		hud.toast("La fortuna è dalla tua parte: probabilità di drop delle carte +%d%%" % int(Balance.FOUNTAIN_DROP_BONUS * 100)),
		GameState.coins < Balance.FOUNTAIN_COIN_COST])
	opts.append(["Chiudi", Callable()])
	dialog.open("Fontana", "Una fontana. Si dice che gettarci %d monete aumenti la fortuna con le carte." % Balance.FOUNTAIN_COIN_COST, opts)


func _open_chest(room: Dictionary) -> void:
	var content: String = room["content"]
	room["content_taken"] = true
	if content == "carta":
		var card := GameState.draw_from_pool(Balance.CHEST_CARD_WEIGHTS)
		if card != "":
			GameState.add_card(card)
		else:
			var c := GameState.rng.randi_range(Balance.HIDDEN_ROOM_COINS[0], Balance.HIDDEN_ROOM_COINS[1])
			GameState.coins += c
			hud.toast("Lo scrigno contiene %d monete." % c)
			GameState.changed.emit()
	else:
		GameState.add_item(content)
	if GameState.rng.randf() < Balance.CHEST_ITEM_CHANCE:
		GameState.add_item(ItemsDB.random_consumable(GameState.rng))
	_build_room(GameState.current_room, Vector2i.ZERO, true)
	var xp: int = Balance.CHEST_XP * GameState.floor_num
	hud.toast("Scrigno aperto: +%d XP" % xp)
	_reward_xp(xp)


func _use_weapon_fountain(room: Dictionary) -> void:
	var p := GameState.player
	if room["wf_offer"].is_empty():
		_roll_weapon_offer(room)
	var offer: Dictionary = room["wf_offer"]
	var other: String = offer["weapon"]
	var opts: Array = []
	var text := ""
	var fname: String = Balance.WEAPON_FOUNTAIN_NAMES[GameState.floor_num]
	if GameState.floor_num == Balance.WEAPON_FOUNTAIN_FLOORS[0]:
		text = "%s: armi potenziate. Scegli:" % fname
		opts.append(["%s potenziato di poco (la tua arma)" % p.weapon_name(), func():
			p.weapon_power = maxi(p.weapon_power, 1)
			_close_weapon_fountain(room)])
		opts.append(["%s potenziato di tanto (arma nuova)" % WeaponsDB.name_of(other), func():
			p.weapon_id = other
			p.weapon_power = 2
			p.weapon_effects = []
			_close_weapon_fountain(room)])
	else:
		var e1: String = offer["effect"]
		var e2: Array = offer["effects"]
		text = "%s: potenziamenti con effetti. Scegli:" % fname
		opts.append(["%s + effetto %s (la tua arma)" % [p.weapon_name(), WeaponsDB.EFFECTS[e1]["name"]], func():
			if not (e1 in p.weapon_effects):
				p.weapon_effects.append(e1)
			_close_weapon_fountain(room)])
		opts.append(["%s + effetti %s e %s (arma nuova)" % [WeaponsDB.name_of(other),
			WeaponsDB.EFFECTS[e2[0]]["name"], WeaponsDB.EFFECTS[e2[1]]["name"]], func():
			p.weapon_id = other
			p.weapon_effects = e2.duplicate()
			_close_weapon_fountain(room)])
	if GameState.has_card("moneta"):
		opts.append(["Usa la Carta Moneta Magica (reroll delle armi)", func():
			GameState.use_card("moneta")
			_roll_weapon_offer(room)
			_use_weapon_fountain(room)])
	opts.append(["Più tardi", Callable()])
	dialog.open(fname, text, opts)


func _roll_weapon_offer(room: Dictionary) -> void:
	var rng := GameState.rng
	var others: Array = WeaponsDB.WEAPONS.keys().filter(func(w): return w != GameState.player.weapon_id)
	var effects: Array = WeaponsDB.EFFECTS.keys()
	FloorGenerator.shuffle(effects, rng)
	room["wf_offer"] = {
		"weapon": others[rng.randi() % others.size()],
		"effect": effects[rng.randi() % effects.size()],
		"effects": [effects[0], effects[1]],
	}


func _close_weapon_fountain(room: Dictionary) -> void:
	room["weapon_fountain_used"] = true
	hud.toast("Ora usi: %s (%s)" % [GameState.player.weapon_name(), WeaponsDB.POWER_NAMES[GameState.player.weapon_power]])
	GameState.changed.emit()
	_build_room(GameState.current_room, Vector2i.ZERO, true)


# --- Carte usate in esplorazione ---

func use_card_exploration(id: String) -> void:
	var p := GameState.player
	match id:
		"cibo":
			if p.hp >= p.max_hp():
				hud.toast("Sei già in piena salute.")
				return
			GameState.use_card(id)
			p.heal(Balance.FOOD_HEAL + p.get_stat("intelligenza") * Balance.FOOD_INT)
			hud.toast("Mangi e recuperi vita.")
		"acqua":
			GameState.use_card(id)
			choose_stat("Carta Acqua", "Scegli una statistica da aumentare di 1.", [],
				func(s: String): GameState.raise_stat(s, 1.0))
		"proteina":
			GameState.use_card(id)
			_protein_step([])
		"forbice":
			GameState.use_card(id)
			p.armor += Balance.SCISSORS_ARMOR
			hud.toast("Abiti migliorati: armatura +%s" % str(Balance.SCISSORS_ARMOR))
		"musica":
			GameState.use_card(id)
			GameState.music_left = Balance.MUSIC_DURATION
			hud.toast("Parte una canzone: recuperi vita lentamente...")
		"pietra", "statua", "fossile":
			GameState.use_card(id)
			GameState.add_item(CARD_TO_ITEM[id])
		"mercante":
			GameState.use_card(id)
			var stock := GameState.make_stock(Balance.CARD_MERCHANT_STOCK, Balance.MERCHANT_WEIGHTS)
			stock.append_array(GameState.make_item_stock(Balance.MERCHANT_ITEM_STOCK))
			_open_shop(stock, "Mercante (evocato)")
		"xray":
			GameState.use_card(id)
			_xray_room()
		"return":
			if GameState.floor_num <= 1:
				hud.toast("Sei già al primo piano.")
				return
			GameState.use_card(id)
			GameState.go_down()
			_build_room(GameState.current_room, Vector2i.ZERO)
			hud.toast("Torni al piano %d." % GameState.floor_num)
		"liana":
			hud.toast("Non ci sono zone sopraelevate qui.")
		"resuscita_npc":
			GameState.use_card(id)
			GameState.coins += Balance.REVIVE_NPC_COINS
			hud.toast("Resuscita NPC: +%d monete" % Balance.REVIVE_NPC_COINS)
	GameState.changed.emit()


func use_item_exploration(id: String) -> void:
	if not GameState.has_item(id):
		return
	var text := ItemsDB.apply(id, GameState.player)
	if text == "":
		hud.toast("Ora non serve.")
		return
	GameState.remove_item(id)
	hud.toast(text)
	GameState.changed.emit()


func _protein_step(chosen: Array) -> void:
	if chosen.size() >= 3:
		return
	choose_stat("Proteina in polvere (%d/3)" % (chosen.size() + 1), "Scegli una statistica da aumentare di 1.", chosen,
		func(s: String) -> void:
			GameState.raise_stat(s, 1.0)
			_protein_step(chosen + [s]))


func _xray_room() -> void:
	var room: Dictionary = GameState.room(GameState.current_room)
	var found := 0
	for link in room["links"]:
		var other: Dictionary = GameState.room(link)
		if other["secret"] and not other["revealed"]:
			other["revealed"] = true
			found += 1
	if found == 0:
		hud.toast("Xray: nessuna zona nascosta collegata a questa stanza.")
		return
	hud.toast("Xray: hai scoperto %d passaggio/i nascosto/i!" % found)
	_build_room(GameState.current_room, Vector2i.ZERO, true)
