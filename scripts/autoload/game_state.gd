extends Node
## Stato della run corrente (autoload "GameState").

signal changed
signal notify(text: String)

var rng := RandomNumberGenerator.new()
var player: Fighter
var coins := 0
var cards := {}           # carte possedute ora: id -> copie
var collected_ever := {}  # carte trovate almeno una volta in questa run
var items := {}
var card_pool := {}       # copie ancora disponibili nella run (tabella COPIE PER RUN)
var floor_num := 1
var floors := {}
var current_room := 0
var time_min := 0         # timer nascosto: minuti passati dalle 8:00
var participants := 100
var arena_won := {}
var race := {}
var phone_number := ""
var phone_tried := {}
var card_route := false  # true dopo aver chiamato l'admin con tutte le 30 carte
var drop_bonus := 0.0
var killed: Array = []
var merchant_floors: Array = []  # piani con la stanza bonus del mercante (max 2 per run)
var pending_level_ups := 0
var music_left := 0.0
var end_title := ""
var end_text := ""


func _ready() -> void:
	_setup_input()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("schermo_intero"):
		var w := get_window()
		if w.mode == Window.MODE_FULLSCREEN or w.mode == Window.MODE_EXCLUSIVE_FULLSCREEN:
			w.mode = Window.MODE_WINDOWED
		else:
			w.mode = Window.MODE_FULLSCREEN
		get_viewport().set_input_as_handled()


func _setup_input() -> void:
	var keys := {
		"su": [KEY_W, KEY_UP],
		"giu": [KEY_S, KEY_DOWN],
		"sinistra": [KEY_A, KEY_LEFT],
		"destra": [KEY_D, KEY_RIGHT],
		"interagisci": [KEY_E],
		"inventario": [KEY_I],
		"debug": [KEY_F3],
		"debug_carta": [KEY_F4],
		"schermo_intero": [KEY_F11],
	}
	for action in keys:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in keys[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func new_run(weapon_id: String) -> void:
	rng.randomize()
	player = Fighter.new()
	player.display_name = "Giocatore"
	player.is_player = true
	player.shape = "cerchio"
	player.color = Color(0.3, 0.75, 1.0)
	for s in Balance.STAT_IDS:
		player.stats[s] = Balance.PLAYER_START_STAT
	player.weapon_id = weapon_id
	player.hp = player.max_hp()

	coins = Balance.START_COINS
	cards = {}
	collected_ever = {}
	items = {}
	card_pool = {}
	for id in CardsDB.CARDS:
		card_pool[id] = CardsDB.COPIES_PER_RUN[CardsDB.rarity_of(id)]
	floors = {}
	arena_won = {}
	phone_tried = {}
	killed = []
	card_route = false
	drop_bonus = 0.0
	pending_level_ups = 0
	music_left = 0.0
	participants = Balance.FLOOR_TABLE[0][0]

	# Mercante: in una stanza bonus di al massimo 2 piani diversi (mai all'ultimo piano).
	var mf: Array = range(1, Balance.FLOOR_TABLE.size())
	FloorGenerator.shuffle(mf, rng)
	merchant_floors = mf.slice(0, Balance.MERCHANTS_PER_RUN)

	phone_number = ""
	for d in Balance.PHONE_DIGITS:
		phone_number += str(rng.randi_range(0, 9))

	# Gara di corsa: tempo d'arrivo (in minuti) degli altri 99 partecipanti.
	var times: Array = []
	for n in Balance.RACE_PARTICIPANTS - 1:
		times.append(rng.randf_range(Balance.RACE_NPC_TIME[0], Balance.RACE_NPC_TIME[1]))
	times.sort()
	race = {"active": true, "times": times, "qualified": false}

	_enter_floor(1)


func _enter_floor(n: int) -> void:
	floor_num = n
	if not floors.has(n):
		floors[n] = FloorGenerator.generate(n, rng, n in Balance.WEAPON_FOUNTAIN_FLOORS, n in merchant_floors)
	current_room = floors[n]["start"]
	time_min = 0  # il timer si resetta a ogni piano
	changed.emit()


func go_up() -> void:
	if floor_num == 1:
		race["active"] = false
	participants = Balance.FLOOR_TABLE[floor_num][0]
	if Balance.HEAL_ON_FLOOR_UP:
		player.hp = player.max_hp()
	_enter_floor(floor_num + 1)


func go_down() -> void:
	_enter_floor(floor_num - 1)


## Dopo la telefonata all'admin: consegni le carte e arrivi all'ultimo piano dal Creatore.
func go_to_creator() -> void:
	card_route = true
	if floor_num == 1:
		race["active"] = false
	_enter_floor(Balance.FLOOR_TABLE.size())


func current_floor() -> Dictionary:
	return floors[floor_num]


func room(id: int) -> Dictionary:
	return floors[floor_num]["rooms"][id]


# --- Carte e oggetti ---

func add_card(id: String, n := 1) -> void:
	cards[id] = cards.get(id, 0) + n
	collected_ever[id] = true
	notify.emit("Hai ottenuto: %s" % CardsDB.name_of(id))
	if cards[id] == n and has_all_cards():
		notify.emit("Hai tutte le carte! Nella stanza iniziale è comparsa una cabina telefonica...")
	_check_race_qualify()
	changed.emit()


func has_card(id: String) -> bool:
	return cards.get(id, 0) > 0


func use_card(id: String) -> bool:
	if not has_card(id):
		return false
	cards[id] -= 1
	if cards[id] <= 0:
		cards.erase(id)
	changed.emit()
	return true


func distinct_cards() -> int:
	return cards.size()
	


func has_all_cards() -> bool:
	return distinct_cards() >= CardsDB.CARDS.size()


func add_item(id: String, n := 1) -> void:
	items[id] = items.get(id, 0) + n
	notify.emit("Hai ottenuto: %s" % ItemsDB.name_of(id))
	changed.emit()


func has_item(id: String) -> bool:
	return items.get(id, 0) > 0


func remove_item(id: String) -> void:
	if not has_item(id):
		return
	items[id] -= 1
	if items[id] <= 0:
		items.erase(id)
	changed.emit()


## Pesca una carta dalle copie rimaste nella run. weights: rarità -> peso. "" se non c'è niente.
func draw_from_pool(weights: Dictionary) -> String:
	var options := {}
	var total := 0.0
	for r in weights:
		var ids: Array = []
		for id in CardsDB.ids_of_rarity(r):
			if card_pool.get(id, 0) > 0:
				ids.append(id)
		if not ids.is_empty():
			options[r] = ids
			total += weights[r]
	if options.is_empty():
		return ""
	var roll := rng.randf() * total
	var keys := options.keys()
	for r in keys:
		roll -= weights[r]
		if roll <= 0.0 or r == keys.back():
			var list: Array = options[r]
			var id: String = list[rng.randi() % list.size()]
			card_pool[id] -= 1
			return id
	return ""


func make_stock(n: int, weights: Dictionary) -> Array:
	var stock: Array = []
	for i in n:
		var id := draw_from_pool(weights)
		if id != "":
			stock.append({"card": id, "price": Balance.PRICES.get(CardsDB.rarity_of(id), 50), "sold": false})
	return stock


## Pozioni e oggetti in vendita (non consumano le copie delle carte).
func make_item_stock(n: int) -> Array:
	var stock: Array = []
	for i in n:
		var id := ItemsDB.random_consumable(rng, ItemsDB.MERCHANT_WEIGHTS)
		stock.append({"item": id, "price": ItemsDB.price_of(id), "sold": false})
	return stock


func use_item(id: String) -> bool:
	if not has_item(id):
		return false
	remove_item(id)
	return true


# --- Tempo e gara di corsa ---

func add_time(minutes: int) -> void:
	time_min += minutes
	_check_race_end()
	changed.emit()


func time_string(minutes: float = -1.0) -> String:
	var m := time_min if minutes < 0.0 else int(minutes)
	var t := 8 * 60 + m
	return "%02d:%02d" % [(t / 60) % 24, t % 60]


func race_npc_finished() -> int:
	var n := 0
	for t in race.get("times", []):
		if t <= time_min:
			n += 1
	return n


## Il minuto in cui si esauriscono i 28 posti (27 se uno l'hai preso tu).
func race_end_time() -> float:
	var idx := Balance.RACE_SLOTS - (2 if race["qualified"] else 1)
	return race["times"][idx]


func _check_race_qualify() -> void:
	if floor_num != 1 or not race.get("active", false) or race["qualified"]:
		return
	if collected_ever.size() >= Balance.RACE_DISTINCT_CARDS and race_npc_finished() < Balance.RACE_SLOTS:
		race["qualified"] = true
		_check_race_end()


func _check_race_end() -> void:
	if floor_num != 1 or not race.get("active", false):
		return
	if time_min < race_end_time():
		return
	race["active"] = false
	# La notifica arriva solo quando i 28 posti sono finiti.
	if race["qualified"]:
		arena_won[1] = true
		notify.emit("Gara finita! Sei tra i 28 che passano senza combattere: la scalinata è aperta.")
	else:
		notify.emit("Gara finita: i 28 posti sono esauriti. Ora devi vincere l'arena per salire.")


# --- Livelli ---

func xp_needed() -> int:
	return Balance.XP_PER_LEVEL * player.level


func gain_xp(amount: int) -> void:
	player.xp += amount
	while player.xp >= xp_needed():
		player.xp -= xp_needed()
		player.level += 1
		player.hp += Balance.HP_PER_LEVEL
		pending_level_ups += 1
	changed.emit()


func raise_stat(id: String, amount := 1.0) -> void:
	var old_max := player.max_hp()
	player.stats[id] += amount
	if player.max_hp() > old_max:
		player.hp += player.max_hp() - old_max
	changed.emit()


func end_game(title: String, text: String) -> void:
	end_title = title
	end_text = text
	get_tree().paused = false
	get_tree().change_scene_to_file.call_deferred("res://scenes/end_screen.tscn")
