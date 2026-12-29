class_name Player
extends Actor
## Il giocatore (Corifea). Porting di Player e createPlayer (src/game/sim/player.ts).

var px := 0.0
var py := 0.0
var vx := 0.0
var vy := 0.0
var hp := 100.0
var max_hp := 100.0
## "free" o "dash".
var state := "free"
var state_t := 0
var dash_start := false
var dash_hit := {}
var dash_dx := 0.0
var dash_dy := 0.0
var dash_cd := 0
var invuln := 0
var blink := 0
var buf_attack := 0
var buf_dash := 0
var buf_special := 0
## Azione avviata in questo tick ({kind, dx, dy, value}), la registra il Recorder per le Voci.
var started: Variant = null
## Moltiplicatore e onda d'urto della prossima azione (Ancia, parata, Corona).
var next_mult := 1.0
var next_burst := false
## Tick consecutivi da fermo e senza attaccare (Corona).
var still_ticks := 0
## Tick dall'ultimo colpo (Tromba che sa smettere).
var rest_ticks := 0
## Tick da quando il giocatore non si muove (Staccato).
var move_idle := 0
## Ostinato rosso: ultimo bersaglio colpito e colpi consecutivi su di lui.
var focus_id := 0
var focus_streak := 0
var fiato := 0.0


func _init() -> void:
	src = -1
	x = SimConst.ENTRY_X
	y = SimConst.ENTRY_Y
	px = x
	py = y
	hp = T.player_max_hp
	max_hp = T.player_max_hp
	aim_x = 0.0
	aim_y = -1.0
