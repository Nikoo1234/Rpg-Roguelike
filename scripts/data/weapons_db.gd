class_name WeaponsDB
extends RefCounted
## Le 5 armi (pagina Notion ARMI). Ognuna scala con due statistiche.

const WEAPONS = {
	"pentolone": {"name": "Pentolone da cuoco", "stats": ["forza", "difesa"], "base": 8.0},
	"cappello": {"name": "Cappello Tagliente", "stats": ["velocita", "destrezza"], "base": 7.0},
	"librone": {"name": "Librone da biblioteca", "stats": ["intelligenza", "forza"], "base": 8.0},
	"frusta": {"name": "Frusta incatenata", "stats": ["intelligenza", "destrezza"], "base": 7.0},
	"penna": {"name": "Penna Stilografica", "stats": ["forza", "velocita"], "base": 7.0},
}

# Potenziamenti: durano 3 turni e non sono stackabili.
const EFFECTS = {
	"ghiaccio": {"name": "Ghiaccio", "status": "lento", "desc": "diminuisce la velocità dei nemici"},
	"fuoco": {"name": "Fuoco", "status": "bruciatura", "desc": "danno nel tempo"},
	"veleno": {"name": "Veleno", "status": "veleno_arma", "desc": "meno danno e armatura ai nemici, danno leggero"},
}

const POWER_NAMES = ["Normale", "Potenziata di poco", "Potenziata di tanto"]


static func name_of(id: String) -> String:
	if WEAPONS.has(id):
		return WEAPONS[id]["name"]
	return "Attacco"


static func scaling_text(id: String) -> String:
	var s: Array = WEAPONS[id]["stats"]
	return "%s e %s" % [Balance.STAT_NAMES[s[0]], Balance.STAT_NAMES[s[1]]]
