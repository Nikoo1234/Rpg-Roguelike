class_name EnemyFactory
extends RefCounted
## Crea mostri, combattenti dell'arena e il Creatore.


static func monster(floor_num: int, strong: bool, rng: RandomNumberGenerator) -> Fighter:
	var f := Fighter.new()
	f.display_name = "Mostro forte" if strong else "Mostro"
	f.shape = "triangolo"
	f.color = Color(0.95, 0.2, 0.2) if strong else Color(0.9, 0.55, 0.2)
	f.is_strong = strong
	f.level = floor_num
	var mult := Balance.STRONG_MULT if strong else 1.0
	# Statistiche casuali a ogni run: punti distribuiti a caso, come per i combattenti.
	for s in Balance.STAT_IDS:
		f.stats[s] = Balance.MONSTER_BASE_STAT
	for i in floor_num * Balance.MONSTER_POINTS_PER_FLOOR:
		var s: String = Balance.STAT_IDS[rng.randi() % Balance.STAT_IDS.size()]
		f.stats[s] += 1.0
	for s in Balance.STAT_IDS:
		f.stats[s] = snappedf(f.stats[s] * mult, 0.1)
	var hp_var := rng.randf_range(1.0 - Balance.MONSTER_HP_VARIANCE, 1.0 + Balance.MONSTER_HP_VARIANCE)
	f.max_hp_override = int((Balance.MONSTER_HP_BASE + floor_num * Balance.MONSTER_HP_PER_FLOOR) * mult * hp_var)
	f.base_damage = (Balance.MONSTER_BASE_DMG + floor_num * Balance.MONSTER_DMG_PER_FLOOR) * mult
	f.hp = f.max_hp()
	return f


## Un combattente dell'arena: sale di livello come il giocatore (1 punto statistica per livello).
## Le sue carte arrivano dalle stesse probabilità del giocatore, ma non tolgono copie alla tua run.
static func combatant(floor_num: int, rng: RandomNumberGenerator) -> Fighter:
	var f := Fighter.new()
	f.display_name = "Combattente n°%d" % rng.randi_range(1, 99)
	f.shape = "cerchio"
	f.color = Color(0.95, 0.35, 0.6)
	for s in Balance.STAT_IDS:
		f.stats[s] = Balance.PLAYER_START_STAT
	f.level = 1 + floor_num * Balance.ARENA_LEVEL_PER_FLOOR
	for i in f.level - 1:
		var s: String = Balance.STAT_IDS[rng.randi() % Balance.STAT_IDS.size()]
		f.stats[s] += 1.0
	var ids := WeaponsDB.WEAPONS.keys()
	f.weapon_id = ids[rng.randi() % ids.size()]
	for i in rng.randi_range(Balance.ARENA_CARDS[0], Balance.ARENA_CARDS[1]):
		var c := CardsDB.random_card(Balance.ARENA_CARD_WEIGHTS, rng)
		f.cards[c] = f.cards.get(c, 0) + 1
	f.hp = f.max_hp()
	return f


static func creator() -> Fighter:
	var f := Fighter.new()
	f.display_name = "Il Creatore"
	f.shape = "esagono"
	f.is_strong = true
	f.color = Color(1.0, 0.85, 0.2)
	f.level = 20
	for s in Balance.STAT_IDS:
		f.stats[s] = Balance.CREATOR_STAT
	f.max_hp_override = Balance.CREATOR_HP
	f.base_damage = Balance.CREATOR_DMG
	f.hp = f.max_hp()
	return f
