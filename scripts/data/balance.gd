class_name Balance
extends RefCounted
## Tutti i valori numerici del gioco: statistiche, probabilità, prezzi, tempi.
## Sono SEGNAPOSTO da sistemare insieme: si cambiano qui e basta.

# --- Statistiche (Notion: MECCANICHE E ARMI) ---
const STAT_IDS = ["forza", "difesa", "destrezza", "velocita", "intelligenza"]
const STAT_NAMES = {
	"forza": "Forza",
	"difesa": "Difesa",
	"destrezza": "Destrezza",
	"velocita": "Velocità",
	"intelligenza": "Intelligenza",
}
const PLAYER_START_STAT = 5.0
const HP_BASE = 75
const HP_PER_LEVEL = 5				#hp massimi = HP_BASE + HP_PER_LEVEL * level
const XP_PER_LEVEL = 25            # xp necessari = XP_PER_LEVEL * livello attuale
const LEVEL_UP_HEAL = 0.25     # segnaposto: cura completa quando sali di livello
const HEAL_ON_FLOOR_UP = true      # segnaposto: cura completa quando sali di piano
const START_COINS = 0

# --- Danni ---
const WEAPON_STAT_SCALE = 0.8      # peso delle 2 statistiche con cui scala l'arma
const FORZA_ALL_WEAPONS = 0.3      # la Forza aumenta "di poco" tutte le armi
const POWER_BONUS = [0.0, 3.0, 7.0]  # arma normale / potenziata di poco / di tanto
const INT_POWERED_SCALE = 0.3      # l'Intelligenza aumenta "di poco" le armi potenziate
const DEF_FACTOR = 6.0             # danno * 100 / (100 + difesa * DEF_FACTOR)
const BASE_HIT = 0.85
const DEX_HIT = 0.03               # per ogni punto di differenza di Destrezza
const MIN_HIT = 0.35
const MAX_HIT = 0.97

# --- Velocità: due turni di fila (dal commento su Notion) ---
# [differenza minima di velocità, ogni quanti turni hai 2 turni di fila]
# Il limite: anche con una differenza enorme resti a "ogni 3 turni".
const SPEED_TIERS = [[2.0, 3], [0.7, 5], [0.5, 7]]

# --- Effetti delle armi potenziate (pagina ARMI) ---
const EFFECT_TURNS = 3
const EFFECT_APPLY_CHANCE = 0.5
const ICE_SLOW = 2.0
const FIRE_DOT = 3.0
const VENOM_DOT = 1.5
const VENOM_DMG_MULT = 0.8
const VENOM_ARMOR_DOWN = 2.0
const INT_EFFECT_SCALE = 0.3

# --- Carte da combattimento ---
const POISON_CARD_TURNS = 5        # da Notion: 5 turni
const POISON_CARD_DOT = 3.0
const POISON_CARD_INT = 0.5
const BUFF_TURNS = 3
const BUFF_MULT = 0.3
const REVIVE_TURNS = 2             # da Notion: 2 turni
const REVIVE_HP = 0.5
const WOLF_DMG = 4.0
const WOLF_TURNS = 5               # da te: il lupo resta 5 turni
const WOLF_FORZA = 0.5
const KNIFE_DMG = 6.0
const KNIFE_FORZA = 0.6
const FIRECRACKER_DMG = 4.0
const FIRECRACKER_FORZA = 0.4
const FIRE_CARD_TURNS = 3
const ICE_CARD_TURNS = 2
const STUN_HP_THRESHOLD = 0.25     # segnaposto: nemico "stordito" sotto il 25% di HP
const STUN_SKIP_CHANCE = 0.5			#probabilità di perdere il turno essendo stunnati
# --- Carte ambiente ---
const FOOD_HEAL = 15.0
const FOOD_INT = 1.5
const SCISSORS_ARMOR = 2.0
const MUSIC_DURATION = 15.0        # secondi reali di canzone
const GEM_VALUE = 50               # da Notion: 50 monete
const FAIRY_COINS = [10, 25]
const REVIVE_NPC_COINS = 30         # Resuscita NPC: per ora dà monete
const FOUNTAIN_COIN_COST = 50       # la fontana della fortuna si paga con monete normali
const FOUNTAIN_DROP_BONUS = 0.1
const QUEST_COIN_ALT = 50           # l'NPC che chiede una moneta accetta anche 50 monete normali

# --- Oggetti (pozioni ecc.) ---
const POTION_HEAL = 0.4             # Pozione di cura: 40% della vita massima
const MONSTER_ITEM_CHANCE = 0.25    # probabilità che un mostro lasci una pozione/oggetto
const CHEST_ITEM_CHANCE = 0.5       # probabilità che uno scrigno contenga anche una pozione
const MERCHANT_ITEM_STOCK = 2       # pozioni/oggetti in vendita, oltre alle carte

# --- Mostri ---
const MONSTERS_PER_ROOM = [1, 3]
const MONSTER_BASE_STAT = 3.0
const MONSTER_POINTS_PER_FLOOR = 2   # punti statistica distribuiti a caso (come i combattenti)
const MONSTER_HP_BASE = 16
const MONSTER_HP_PER_FLOOR = 6
const MONSTER_HP_VARIANCE = 0.1      # HP casuali +-10%
const MONSTER_BASE_DMG = 3.0
const MONSTER_DMG_PER_FLOOR = 0.3
const MONSTER_FORZA_SCALE = 0.4
const STRONG_MULT = 1.8
const MONSTER_XP = 8
const MONSTER_COINS = [2, 6]
const MONSTER_CARD_CHANCE = 0.7
const MONSTER_DROP_WEIGHTS = {"comune": 70, "non_comune": 30}  # comuni e non comuni dai mostri
const STRONG_RARE_CHANCE = 0.5       # le rare dai mostri più grossi
# Scrigni delle stanze nascoste: tutte le rarità (leggendarie e Gabbia più difficili)
const CHEST_CARD_WEIGHTS = {"comune": 35, "non_comune": 30, "rara": 20, "leggendaria": 10, "speciale": 5}
const HIDDEN_ROOM_COINS = [15, 30]   # se le carte nascoste sono finite
const CHEST_XP = 5                  # xp per scrigno, moltiplicati per il piano
const MONSTER_SPEED_PX = 80.0
const PLAYER_SPEED_PX = 260.0

# --- Combattenti dell'arena e Creatore ---
const ARENA_LEVEL_PER_FLOOR = 2
const ARENA_XP = 30
const ARENA_COINS = [10, 20]
const ARENA_CARDS = [0, 3]
const ARENA_CARD_WEIGHTS = {"comune": 70, "non_comune": 25, "rara": 5}
const ENEMY_CARD_CHANCE = 0.35       # probabilità che un combattente usi una carta nel suo turno
const CREATOR_STAT = 12.0
const CREATOR_HP = 250
const CREATOR_DMG = 14.0

# --- NPC e mercanti ---
const QUEST_COINS = [10, 20]
const QUEST_CARD_WEIGHTS = {"leggendaria": 1}  # monete + leggendaria (se finite: Gabbia)
const PRICES = {"comune": 15, "non_comune": 30, "rara": 60}
const MERCHANT_STOCK = 3
const CARD_MERCHANT_STOCK = 2
const MERCHANT_WEIGHTS = {"comune": 50, "non_comune": 35, "rara": 15}
const MERCHANTS_PER_RUN = 2          # stanze bonus con mercante: al massimo 2 per run

# --- Tempo (Notion: Costi in tempo) ---
const TIME_ROOM = 10
const TIME_CAVE = 10
const TIME_MONSTER = 15
const TIME_QUEST = 20

# --- Gara di corsa del primo piano ---
const RACE_PARTICIPANTS = 100
const RACE_SLOTS = 28
const RACE_DISTINCT_CARDS = 5
const RACE_NPC_TIME = [100.0, 330.0]  # minuti dalle 8:00: il 28° NPC arriva circa alle 10:45

# --- Struttura dei piani (Notion: tabella GAMEPLAY) ---
# [partecipanti a inizio piano, partecipanti dopo l'arena, stanze]
const FLOOR_TABLE = [
	[100, 64, 5],
	[64, 32, 5],
	[32, 16, 6],
	[16, 8, 6],
	[8, 4, 7],
	[4, 2, 7],
	[2, 1, 8],
]
const MONSTER_ROOMS = 2
const NPC_ROOMS = [1, 2]
const BONUS_ROOMS = [1, 2]
const SECRET_ROOMS = [1, 2]
const WEAPON_FOUNTAIN_FLOORS = [3, 6]  # piano 3: "Fontana", piano 6: "Fontana Grandiosa"
const WEAPON_FOUNTAIN_NAMES = {3: "Fontana", 6: "Fontana Grandiosa"}
const PHONE_DIGITS = 6
