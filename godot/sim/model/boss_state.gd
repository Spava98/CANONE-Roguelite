class_name BossState
extends RefCounted
## Stato di un boss: fase, attacco in corso e tempi. Il comportamento viene tutto da GameData.BOSSES[id].

var id := "organaro"
## Fase corrente, da 1.
var phase := 1
## Attacco in corso ("" = nessuno).
var attack := ""
## Tick trascorsi nell'attacco in corso.
var at := 0
## Tick alla prossima scelta di attacco.
var next := 80
var last := ""
var transition := 0
var angle := 0.0
var aim_x := 0.0
var aim_y := 1.0
## Bersaglio a terra (balzo) o ripetizione in corso (cariche).
var tx := 0.0
var ty := 0.0
var rep := 0
var hit := false
## Raggio rotante in corso (per il disegno): {ang, len, on} o null.
var beam: Variant = null
## Proiettili in orbita attorno al boss, in attesa di partire.
var orbit: Array = []
## Varco del muro (y) e lato da cui parte.
var gap_y := 0.0
var side := 1


func _init(boss_id := "organaro") -> void:
	id = boss_id


func def() -> Dictionary:
	return GameData.BOSSES[id]
