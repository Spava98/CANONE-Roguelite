class_name Voice
extends Actor
## Una Voce: un'eco del giocatore che ripete le sue azioni con un ritardo (src/game/echo/echo.ts).

var active := false
var px := 0.0
var py := 0.0
var dashing := false
var dash_hit := {}
## Rubata da un ladro (id del nemico, 0 = libera).
var stolen_by := 0
## In una zona di silenzio: si muove ma non agisce.
var muted := false
## Il Palinsesto l'ha raschiata: tace fino a questo tick.
var faded := 0


func _init(index: int) -> void:
	src = index
