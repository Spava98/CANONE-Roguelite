class_name InputFrame
extends RefCounted
## Input di un tick di simulazione, già normalizzato e indipendente dal dispositivo (src/game/sim/types.ts).

## Vettore di movimento, modulo ≤ 1.
var move_x := 0.0
var move_y := 0.0
## Direzione di mira unitaria (0,0 = invariata).
var aim_x := 0.0
var aim_y := 0.0
var attack_pressed := false
var attack_held := false
var dash_pressed := false
var interact_pressed := false
## Abilità speciale dello Strumento (parata, detonazione, campana, battuta).
var special_pressed := false
var partitura_pressed := false
## Distanza del puntatore dal giocatore (posa delle campane).
var aim_dist := 60.0
## Opzione scelta in un menu di scelta, -1 se nessuna.
var choose := -1


func copy() -> InputFrame:
	var f := InputFrame.new()
	f.move_x = move_x
	f.move_y = move_y
	f.aim_x = aim_x
	f.aim_y = aim_y
	f.attack_pressed = attack_pressed
	f.attack_held = attack_held
	f.dash_pressed = dash_pressed
	f.interact_pressed = interact_pressed
	f.special_pressed = special_pressed
	f.partitura_pressed = partitura_pressed
	f.aim_dist = aim_dist
	f.choose = choose
	return f
