class_name Fighter
extends RefCounted
## Chiunque combatta: giocatore, combattente dell'arena, mostro o Creatore.

var display_name := ""
var shape := "cerchio"   # cerchio = combattenti, triangolo = mostri
var color := Color.WHITE
var is_player := false
var is_strong := false
var level := 1
var xp := 0
var stats := {}
var armor := 0.0
var hp := 1
var max_hp_override := 0  # i mostri hanno HP fissi per piano
var weapon_id := ""       # vuoto = attacco base (mostri)
var weapon_power := 0     # 0 normale, 1 potenziata di poco, 2 di tanto
var weapon_effects: Array = []
var base_damage := 0.0
var cards := {}           # carte possedute dai combattenti (per Folletto e Xray)
var status := {}          # effetti attivi in combattimento: nome -> {"turns", "dot"}


func _init() -> void:
	for s in Balance.STAT_IDS:
		stats[s] = 0.0


func max_hp() -> int:
	if max_hp_override > 0:
		return max_hp_override
	return Balance.HP_BASE + int(round(get_stat("vitalita") * Balance.HP_PER_VITALITA))


func get_stat(id: String) -> float:
	var v: float = stats.get(id, 0.0)
	if id == "velocita" and status.has("lento"):
		v -= Balance.ICE_SLOW
	return v


func is_alive() -> bool:
	return hp > 0


func heal(amount: float) -> void:
	hp = mini(max_hp(), hp + int(round(amount)))


func weapon_name() -> String:
	return WeaponsDB.name_of(weapon_id)


func attack_power() -> float:
	var dmg := 0.0
	if weapon_id == "":
		dmg = base_damage + get_stat("forza") * Balance.MONSTER_FORZA_SCALE
	else:
		var w: Dictionary = WeaponsDB.WEAPONS[weapon_id]
		var s: Array = w["stats"]
		dmg = w["base"] + (get_stat(s[0]) + get_stat(s[1])) * Balance.WEAPON_STAT_SCALE
		dmg += get_stat("forza") * Balance.FORZA_ALL_WEAPONS
		if weapon_power > 0:
			dmg += Balance.POWER_BONUS[weapon_power] + get_stat("intelligenza") * Balance.INT_POWERED_SCALE
	return dmg * damage_mult()


func damage_mult() -> float:
	var m := 1.0
	if status.has("attacco_su"):
		m += Balance.BUFF_MULT
	if status.has("attacco_giu"):
		m -= Balance.BUFF_MULT
	if status.has("veleno_arma"):
		m *= Balance.VENOM_DMG_MULT
	return maxf(m, 0.1)


func defense_value() -> float:
	var d := get_stat("difesa") + armor
	if status.has("difesa_su"):
		d *= 1.0 + Balance.BUFF_MULT
	if status.has("difesa_giu"):
		d *= 1.0 - Balance.BUFF_MULT
	if status.has("veleno_arma"):
		d -= Balance.VENOM_ARMOR_DOWN
	return maxf(d, 0.0)


## Danno ridotto dalla difesa. Ritorna il danno effettivo.
func take_damage(raw: float) -> int:
	var dmg := int(maxf(1.0, round(raw * 100.0 / (100.0 + defense_value() * Balance.DEF_FACTOR))))
	hp = maxi(0, hp - dmg)
	return dmg


## Danno che ignora la difesa (effetti nel tempo).
func take_true_damage(amount: float) -> int:
	var dmg := maxi(1, int(round(amount)))
	hp = maxi(0, hp - dmg)
	return dmg


func is_stunned() -> bool:
	return is_alive() and hp <= max_hp() * Balance.STUN_HP_THRESHOLD
