class_name Actor
extends RefCounted
## Chi brandisce uno Strumento: il giocatore (src -1) o una Voce (src = indice).

var src := -1
var x := 0.0
var y := 0.0
var aim_x := 1.0
var aim_y := 0.0
var face := 1
var ws := WeaponState.new()
## Quanto valgono i suoi colpi: più di 1 solo per la Voce che risponde alla nota d'oro.
var boost := 1.0
