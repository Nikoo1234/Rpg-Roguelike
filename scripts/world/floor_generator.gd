class_name FloorGenerator
extends RefCounted
## Genera un piano: stanza iniziale al centro, le altre "a raggera" intorno,
## più 1-2 stanze segrete: porte o buchi nascosti, uguali al muro (la Carta Xray li mostra).

const DIRS = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]
const BONUS_TYPES = ["fontana", "vuota", "mostro_forte"]  # il mercante lo decide GameState (max 2 per run)
const NPC_LINES = [
	"Anche tu sei stato portato qui dal Creatore?",
	"Dicono che le carte leggendarie siano nascoste nelle caverne.",
	"Ho visto un combattente piangere davanti all'arena...",
	"Questa torre sembra non finire mai.",
]


static func generate(floor_num: int, rng: RandomNumberGenerator, weapon_fountain: bool, merchant := false) -> Dictionary:
	var rooms := {}
	var cells := {}
	var count: int = Balance.FLOOR_TABLE[floor_num - 1][2]
	_add_room(rooms, cells, "iniziale", Vector2i.ZERO, -1)

	# Crescita a raggera: ogni nuova stanza è più lontana dal centro della sua stanza "madre".
	var guard := 0
	while rooms.size() < count and guard < 2000:
		guard += 1
		var keys := rooms.keys()
		var parent_id: int = keys[rng.randi() % keys.size()]
		var pc: Vector2i = rooms[parent_id]["cell"]
		var c: Vector2i = pc + DIRS[rng.randi() % DIRS.size()]
		if cells.has(c) or _dist(c) <= _dist(pc):
			continue
		_add_room(rooms, cells, "", c, parent_id)

	var types := _room_types(rooms.size() - 1, rng)
	for id in range(1, rooms.size()):
		var r: Dictionary = rooms[id]
		r["type"] = types[id - 1]
		if r["type"] == "bonus":
			if merchant:
				r["subtype"] = "mercante"
				merchant = false
			else:
				r["subtype"] = BONUS_TYPES[rng.randi() % BONUS_TYPES.size()]

	# Stanze segrete: offrono oggetti di quest oppure carte leggendarie / Gabbia.
	var normal_ids := range(1, rooms.size())
	var secret_n := rng.randi_range(Balance.SECRET_ROOMS[0], Balance.SECRET_ROOMS[1])
	var placed := 0
	guard = 0
	while placed < secret_n and guard < 1000:
		guard += 1
		var pid: int = normal_ids[rng.randi() % normal_ids.size()]
		var c2: Vector2i = rooms[pid]["cell"] + DIRS[rng.randi() % DIRS.size()]
		if cells.has(c2):
			continue
		var sid := _add_room(rooms, cells, "segreta", c2, pid)
		rooms[sid]["secret"] = true
		rooms[sid]["content"] = "carta" if (placed == 0 or rng.randf() < 0.5) else "oggetto_misterioso"
		placed += 1

	var has_item_secret := false
	for id in rooms:
		if rooms[id]["content"] == "oggetto_misterioso":
			has_item_secret = true

	for id in rooms:
		var r: Dictionary = rooms[id]
		match r["type"]:
			"mostri":
				for i in rng.randi_range(Balance.MONSTERS_PER_ROOM[0], Balance.MONSTERS_PER_ROOM[1]):
					r["monsters"].append({"strong": false})
			"npc":
				r["npc"] = _make_npc(rng, false, has_item_secret)
			"bonus":
				match r["subtype"]:
					"mercante":
						r["merchant"] = {"stock": [], "ready": false}
					"fontana":
						r["fountain"] = true
						r["npc"] = _make_npc(rng, true, has_item_secret)
					"mostro_forte":
						r["monsters"].append({"strong": true})

	# Ogni richiesta degli NPC deve essere esaudibile: l'oggetto che serve lo lascia
	# sicuramente un gruppo di mostri di questo piano (oltre a mercanti e scrigni).
	const QUEST_DROPS = {"fossile": "fossile", "medicina": "antidoto"}
	var monster_ids: Array = []
	for id in rooms:
		if rooms[id]["type"] == "mostri":
			monster_ids.append(id)
	var next := 0
	for id in rooms:
		var npc: Dictionary = rooms[id]["npc"]
		if npc.is_empty() or not QUEST_DROPS.has(npc["kind"]) or monster_ids.is_empty():
			continue
		rooms[monster_ids[next % monster_ids.size()]]["quest_drops"].append(QUEST_DROPS[npc["kind"]])
		next += 1

	if weapon_fountain:
		# non nella stanza bonus che ha già la fontana con NPC
		var candidates := normal_ids.filter(func(i): return not rooms[i]["fountain"])
		rooms[candidates[rng.randi() % candidates.size()]]["weapon_fountain"] = true
	rooms[normal_ids[rng.randi() % normal_ids.size()]]["phone_note"] = true

	return {"floor": floor_num, "rooms": rooms, "start": 0, "arena_opponent": null}


static func shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _dist(c: Vector2i) -> int:
	return absi(c.x) + absi(c.y)


static func _add_room(rooms: Dictionary, cells: Dictionary, type: String, cell: Vector2i, parent: int) -> int:
	var id := rooms.size()
	rooms[id] = {
		"id": id, "type": type, "subtype": "", "cell": cell, "links": [],
		"secret": false, "revealed": false, "visited": false, "cleared": false,
		"monsters": [], "npc": {}, "merchant": {}, "fountain": false,
		"content": "", "content_taken": false,
		"weapon_fountain": false, "weapon_fountain_used": false, "wf_offer": {},
		"phone_note": false, "quest_drops": [],
	}
	cells[cell] = id
	if parent >= 0:
		rooms[id]["links"].append(parent)
		rooms[parent]["links"].append(id)
	return id


## Sempre 2 stanze mostri, 1-2 NPC, 1-2 bonus, adattate al numero di stanze della tabella.
static func _room_types(n: int, rng: RandomNumberGenerator) -> Array:
	var npc_n := rng.randi_range(Balance.NPC_ROOMS[0], Balance.NPC_ROOMS[1])
	var bonus_n := rng.randi_range(Balance.BONUS_ROOMS[0], Balance.BONUS_ROOMS[1])
	while Balance.MONSTER_ROOMS + npc_n + bonus_n > n and (npc_n > 1 or bonus_n > 1):
		if bonus_n > 1:
			bonus_n -= 1
		else:
			npc_n -= 1
	while Balance.MONSTER_ROOMS + npc_n + bonus_n < n:
		if npc_n < Balance.NPC_ROOMS[1] and (bonus_n >= Balance.BONUS_ROOMS[1] or rng.randf() < 0.5):
			npc_n += 1
		else:
			# NB: al piano 7 (8 stanze) si supera il massimo di 2 bonus: domanda aperta.
			bonus_n += 1
	var out: Array = []
	for i in Balance.MONSTER_ROOMS:
		out.append("mostri")
	for i in npc_n:
		out.append("npc")
	for i in bonus_n:
		out.append("bonus")
	shuffle(out, rng)
	return out


static func _make_npc(rng: RandomNumberGenerator, force_quest: bool, item_ok: bool) -> Dictionary:
	var kind := "parla"
	if force_quest or rng.randf() < 0.5:
		var kinds := ["moneta", "fossile", "medicina", "uccidi"]
		if item_ok:
			kinds.append("oggetto")
		kind = kinds[rng.randi() % kinds.size()]
	return {
		"kind": kind,
		"done": false,
		"robbed": false,
		"line": NPC_LINES[rng.randi() % NPC_LINES.size()],
	}
