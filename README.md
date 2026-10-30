# Progetto Gioco 1 — scheletro

Scheletro giocabile in Godot 4.7.2, costruito dal Notion "GIOCO COMPLETO" (+ CARTE, ARMI).
Niente grafica: cerchi = combattenti (tu compreso), triangoli = mostri, rettangoli = NPC,
esagono grosso = il Creatore, quadrati vuoti = oggetti (arena, scalinata, cabina, fontane, scrigni, foglietto).

## Comandi
- WASD / frecce: muoversi — E: interagire — I: inventario (con "Usa" sulle carte)
- F3: pannello debug (orario nascosto, gara, numero dell'admin, stanze segrete) — F4: carta casuale (debug)
- In combattimento e nei dialoghi: mouse oppure frecce + Invio

## Dove sta cosa
- `scripts/data/balance.gd` — TUTTI i numeri provvisori (statistiche, probabilità, prezzi, tempi)
- `scripts/data/cards_db.gd` — le 30 carte; `weapons_db.gd` — le 5 armi ed effetti
- `scripts/autoload/game_state.gd` — stato della run: carte, tempo, gara di corsa, piani, livelli
- `scripts/world/floor_generator.gd` — generazione piani a raggera + stanze segrete
- `scripts/world/exploration.gd` — esplorazione stile Isaac, NPC, mercanti, fontane, arena, scalinata, cabina
- `scripts/combat/combat.gd` — combattimento a turni (velocità, turni doppi, effetti, carte, carte dei nemici)

## Da ricordare (scelte provvisorie)
- **Cure**: il Notion non dice come si recupera vita. Per ora ti curi del tutto quando sali di
  livello (`HEAL_ON_LEVEL_UP`) e quando sali di piano (`HEAL_ON_FLOOR_UP`), oltre a Carta Cibo e Carta Musica.
- **Stordimento** (per la Gabbia): nemico sotto il 25% di HP (`STUN_HP_THRESHOLD`).
- **Stanze segrete**: porte/buchi nascosti identici al muro, sempre al centro di un lato. Ci passi
  camminandoci contro; la Carta Xray li rende visibili.
- **Carta Liana**: per ora non fa niente (mancano le zone sopraelevate). Fuoco e Ghiaccio solo contro i mostri.
- **Carta Resuscita NPC**: per ora dà monete (`REVIVE_NPC_COINS`).
- **Cabina telefonica**: nella stanza iniziale di ogni piano; il numero è su un foglietto in una stanza a caso.
- **Carte dei combattenti**: le usano contro di te (tranne il Folletto), probabilità `ENEMY_CARD_CHANCE`.
  Anche loro possono usare la Gabbia, ma solo se sei sotto il 25% di HP: in quel caso perdi la run.
- **Scrigni**: oltre alla carta (o alle monete) danno XP (`CHEST_XP` × piano), per salire di livello.
- **Mercanti**: vendono solo comuni e non comuni; le rare arrivano solo dai mostri forti.
- **Bilanciamento**: HP base 50 e mostri più deboli, con statistiche casuali (+2 punti per piano, come
  il giocatore). Simulazione senza carte, giocatore ~2 livelli per piano: piano 1-3 quasi nessuna
  morte; al piano 7 un gruppo di 3 mostri uccide circa 1 volta su 3, un mostro forte circa 1 su 8.
