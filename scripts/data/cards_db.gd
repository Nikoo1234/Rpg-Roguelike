class_name CardsDB
extends RefCounted
## Le 30 carte (pagina Notion CARTE): 20 ambiente + 10 combattimento.

const RARITY_NAMES = {
	"comune": "Comune",
	"non_comune": "Non comune",
	"rara": "Rara",
	"leggendaria": "Leggendaria",
	"speciale": "Speciale",
}
const RARITY_COLORS = {
	"comune": Color(0.35, 0.6, 1.0),
	"non_comune": Color(0.35, 0.85, 0.4),
	"rara": Color(1.0, 0.6, 0.2),
	"leggendaria": Color(0.75, 0.4, 1.0),
	"speciale": Color(0.85, 0.85, 0.85),
}
# Tabella "COPIE PER RUN"
const COPIES_PER_RUN = {
	"comune": 4,
	"non_comune": 3,
	"rara": 2,
	"leggendaria": 1,
	"speciale": 8,
}

const CARDS = {
	# --- Carte ambiente ---
	"fuoco": {"name": "Carta Fuoco", "rarity": "comune", "kind": "ambiente",
		"desc": "Dà fuoco ai nemici o agli ostacoli (fuori dalle arene)."},
	"ghiaccio": {"name": "Carta Ghiaccio", "rarity": "non_comune", "kind": "ambiente",
		"desc": "Immobilizza i nemici o ghiaccia fonti d'acqua (fuori dalle arene)."},
	"liana": {"name": "Carta Liana", "rarity": "comune", "kind": "ambiente",
		"desc": "Permette di arrampicarsi su zone sopraelevate."},
	"cibo": {"name": "Carta Cibo", "rarity": "comune", "kind": "ambiente",
		"desc": "Crea cibo che cura (fuori dalle arene)."},
	"acqua": {"name": "Carta Acqua", "rarity": "non_comune", "kind": "ambiente",
		"desc": "Berla aumenta una statistica a scelta."},
	"return": {"name": "Carta Return", "rarity": "leggendaria", "kind": "ambiente",
		"desc": "Fuga dai combattimenti nei dungeon, oppure torni al piano precedente."},
	"resuscita_npc": {"name": "Carta Resuscita NPC", "rarity": "leggendaria", "kind": "ambiente",
		"desc": "Fa tornare in vita un NPC o un combattente ucciso dal giocatore."},
	"moneta": {"name": "Carta Moneta Magica", "rarity": "rara", "kind": "ambiente",
		"desc": "Una moneta magica: serve per le quest degli NPC e per il reroll delle fontane delle armi."},
	"forbice": {"name": "Carta Forbice da cucire", "rarity": "non_comune", "kind": "ambiente",
		"desc": "Migliora gli abiti del giocatore: aumenta l'armatura."},
	"medicina": {"name": "Carta Medicina", "rarity": "non_comune", "kind": "ambiente",
		"desc": "Cura dal veleno o dalle malattie degli NPC."},
	"folletto": {"name": "Carta Folletto", "rarity": "leggendaria", "kind": "ambiente",
		"desc": "Ruba una carta ai combattenti nei fight, oppure monete agli NPC."},
	"xray": {"name": "Carta Xray", "rarity": "rara", "kind": "ambiente",
		"desc": "Mostra le zone nascoste collegate alla stanza. Prima di un fight: info sull'avversario."},
	"musica": {"name": "Carta Musica", "rarity": "non_comune", "kind": "ambiente",
		"desc": "Fuori dalla battaglia cura lentamente fino a vita piena (durata della canzone)."},
	"pietra": {"name": "Carta Pietra Preziosa", "rarity": "comune", "kind": "ambiente",
		"desc": "Crea una pietra che si può vendere per 50 monete."},
	"statua": {"name": "Carta Statua", "rarity": "comune", "kind": "ambiente",
		"desc": "Crea una statua da collezione (non utile)."},
	"fossile": {"name": "Carta Fossile", "rarity": "non_comune", "kind": "ambiente",
		"desc": "Crea un fossile (utile per delle quest)."},
	"mercante": {"name": "Carta Mercante", "rarity": "rara", "kind": "ambiente",
		"desc": "Richiami un mercante che può venderti oggetti o carte."},
	"samaritano": {"name": "Carta Buon Samaritano", "rarity": "leggendaria", "kind": "ambiente",
		"desc": "Obbliga gli NPC a darti la ricompensa della quest senza farla."},
	"proteina": {"name": "Carta Proteina in Polvere", "rarity": "rara", "kind": "ambiente",
		"desc": "+1 a 3 statistiche per tutta la run."},
	"gabbia": {"name": "Carta Gabbia", "rarity": "speciale", "kind": "ambiente",
		"desc": "Immobilizza un nemico stordito e fa vincere il fight."},
	# --- Carte da combattimento ---
	"veleno": {"name": "Carta Veleno", "rarity": "comune", "kind": "combattimento",
		"desc": "Avvelena il nemico per 5 turni."},
	"riduci_difesa": {"name": "Carta Riduci Difesa", "rarity": "comune", "kind": "combattimento",
		"desc": "Riduce la difesa del nemico."},
	"riduci_attacco": {"name": "Carta Riduci Attacco", "rarity": "comune", "kind": "combattimento",
		"desc": "Riduce l'attacco del nemico."},
	"aumenta_difesa": {"name": "Carta Aumenta Difesa", "rarity": "comune", "kind": "combattimento",
		"desc": "Aumenta la tua difesa."},
	"aumenta_attacco": {"name": "Carta Aumenta Attacco", "rarity": "comune", "kind": "combattimento",
		"desc": "Aumenta il tuo attacco."},
	"resuscita": {"name": "Carta Resuscita", "rarity": "leggendaria", "kind": "combattimento",
		"desc": "Ti resuscita se muori nei 2 turni successivi."},
	"lupo": {"name": "Carta Lupo addomesticato", "rarity": "rara", "kind": "combattimento",
		"desc": "Un lupo ti aiuta nel fight facendo danno aggiuntivo."},
	"coltello": {"name": "Carta Coltello", "rarity": "comune", "kind": "combattimento",
		"desc": "Lancia un coltello: danni leggeri a un nemico."},
	"petardi": {"name": "Carta Petardi", "rarity": "comune", "kind": "combattimento",
		"desc": "Lancia petardi: danni leggeri ad area."},
	"blocca_tutto": {"name": "Carta Blocca Tutto", "rarity": "leggendaria", "kind": "combattimento",
		"desc": "Blocca qualsiasi attacco dell'avversario nel turno successivo (tranne mosse speciali)."},
}


static func name_of(id: String) -> String:
	return CARDS[id]["name"]


static func rarity_of(id: String) -> String:
	return CARDS[id]["rarity"]


static func color_of(id: String) -> Color:
	return RARITY_COLORS[rarity_of(id)]


static func ids_of_rarity(rarity: String) -> Array:
	var out: Array = []
	for id in CARDS:
		if CARDS[id]["rarity"] == rarity:
			out.append(id)
	return out


## Carta casuale per rarità, senza toccare le copie della run (per i combattenti).
static func random_card(weights: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for r in weights:
		total += weights[r]
	var roll := rng.randf() * total
	var rarity: String = weights.keys().back()
	for r in weights:
		roll -= weights[r]
		if roll <= 0.0:
			rarity = r
			break
	var ids := ids_of_rarity(rarity)
	return ids[rng.randi() % ids.size()]
