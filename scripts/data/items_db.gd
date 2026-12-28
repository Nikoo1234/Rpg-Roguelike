class_name ItemsDB
extends RefCounted
## Oggetti dell'inventario (non sono carte). I consumabili si usano dall'inventario e/o in combattimento.

const ITEMS = {
	# --- Consumabili ---
	"pozione_cura": {"name": "Pozione di cura", "price": 20, "combat": true, "explore": true,
		"desc": "Cura il 40% della vita massima."},
	"pozione_grande": {"name": "Pozione di cura grande", "price": 45, "combat": true, "explore": true,
		"desc": "Cura tutta la vita."},
	"antidoto": {"name": "Pozione antiveleno", "price": 20, "combat": true, "explore": false,
		"desc": "Cura veleno e bruciature in combattimento. Un NPC malato lo accetta come cura."},
	"elisir_forza": {"name": "Elisir di forza", "price": 35, "combat": true, "explore": false,
		"desc": "Aumenta il tuo attacco per qualche turno."},
	# --- Oggetti da collezione / quest ---
	"pietra_preziosa": {"name": "Pietra preziosa", "desc": "Si vende ai mercanti per 50 monete."},
	"statua": {"name": "Statua da collezione", "desc": "Non serve a niente, ma è bella."},
	"fossile": {"name": "Fossile", "desc": "Utile per delle quest."},
	"oggetto_misterioso": {"name": "Oggetto misterioso (quest)", "desc": "Qualcuno l'ha perso in una caverna."},
}

## Consumabili che i mostri e gli scrigni possono droppare (con peso).
const DROP_WEIGHTS = {"pozione_cura": 50, "antidoto": 25, "pozione_grande": 15, "elisir_forza": 10}
## I mercanti vendono solo pozioni di cura e antiveleno.
const MERCHANT_WEIGHTS = {"pozione_cura": 60, "antidoto": 40}


static func name_of(id: String) -> String:
	return ITEMS.get(id, {}).get("name", id)


static func desc_of(id: String) -> String:
	return ITEMS.get(id, {}).get("desc", "")


static func usable_in_combat(id: String) -> bool:
	return ITEMS.get(id, {}).get("combat", false)


static func usable_in_exploration(id: String) -> bool:
	return ITEMS.get(id, {}).get("explore", false)


static func price_of(id: String) -> int:
	return ITEMS.get(id, {}).get("price", 0)


static func random_consumable(rng: RandomNumberGenerator, weights: Dictionary = DROP_WEIGHTS) -> String:
	var total := 0.0
	for id in weights:
		total += weights[id]
	var roll := rng.randf() * total
	for id in weights:
		roll -= weights[id]
		if roll <= 0.0:
			return id
	return weights.keys()[0]


## Effetto di un consumabile sul giocatore. Ritorna il testo da mostrare, "" se non ha senso usarlo ora.
static func apply(id: String, p: Fighter) -> String:
	match id:
		"pozione_cura", "pozione_grande":
			if p.hp >= p.max_hp():
				return ""
			var before := p.hp
			p.heal(p.max_hp() * (Balance.POTION_HEAL if id == "pozione_cura" else 1.0))
			return "Bevi la %s: +%d HP." % [name_of(id), p.hp - before]
		"antidoto":
			var cured := false
			for k in ["veleno", "veleno_arma", "bruciatura"]:
				if p.status.has(k):
					p.status.erase(k)
					cured = true
			return "L'antidoto ti cura." if cured else ""
		"elisir_forza":
			p.status["attacco_su"] = {"turns": Balance.BUFF_TURNS + 1, "dot": 0.0}
			return "Bevi l'elisir: il tuo attacco aumenta."
	return ""
