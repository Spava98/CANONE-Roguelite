class_name Enemy
extends RefCounted
## Nemico (src/game/sim/types.ts). `def` è il dizionario dei dati (GameData.ENEMIES[...]).

var id := 0
var def: Dictionary
var x := 0.0
var y := 0.0
var px := 0.0
var py := 0.0
var vx := 0.0
var vy := 0.0
var hp := 0.0
var max_hp := 0.0
var shield := 0.0
## "idle", "windup", "act", "recover".
var state := "idle"
var t := 0
## Direzione bloccata dell'attacco (per il diver: punto di riemersione).
var ax := 0.0
var ay := 0.0
var cd := 0.0
var flash := 0
var hit_done := false
var strafe := 1.0
var target_id := 0
## Ultimo tick in cui è stato colpito da ciascuna fonte: [giocatore, Voce 0, Voce 1, ...].
var last_hit: Array[int] = []
var last_chord := -9999
## Voce rubata da questo nemico (-1 nessuna).
var stolen := -1
var status := {}
## Sott'acqua: non colpibile.
var under := false
## Zona dei colpi oltre al cerchio del corpo (HurtBox.setup): mezza larghezza e altezza sopra il centro.
var hurt_w := 0.0
var hurt_up := 0.0
var bounces := 0
var children := 0
var parent_id := 0
var summoned := false
## Recluta del Trombettiere: sta eseguendo un suo ordine.
var ordered := false
## Stato del boss (BossState) o null.
var boss: Variant = null
## Note conficcate dall'Arco, da far detonare.
var stuck := 0
var last_reaction := -9999
## Solo boss: tick che resta ancora fermo per lo stordimento, poi tick in cui un altro non lo ferma (StatusSys.BOSS_STUN_REST).
var stun_hold := 0
var stun_rest := 0
## Dati dell'élite (GameData.ELITE_BY_ID[...]) o null.
var elite: Variant = null
var elite_t := 0
var dead := false
