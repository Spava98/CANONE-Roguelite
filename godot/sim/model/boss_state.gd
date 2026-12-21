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
## Boss rifatti in Godot (def.gd): posizione nel ciclo della fase, attacco legato in arrivo (combo),
## tick di sfinimento dopo un attacco pesante, forma da disegnare e stanza al buio.
var slot := 0
var chain := ""
var spent := 0
var form := 1
var dark := false
## Acquasantiera: pozze benedette visibili (fase 2), riflessi nella stanza (fase 3) e gocce della Scia in attesa
## di schizzare ({x, y, t, ax, ay, speed, damage, look}).
var pools_on := false
var shine := false
var trail: Array = []
## Corale: stalli del coro in scena (fase 2) e rigo inciso sul pavimento (fase 3).
var stalls_on := false
var staff_on := false
## Sagrestano: chiavi lasciate dal mazzo, in attesa di partire ({pr, at, speed}).
var keys: Array = []
## Cantoria: il lamento del soprano caduto (fase 2).
var lament_on := false
var lament_x := 0.0
var lament_y := 0.0
var lament_t0 := 0


func _init(boss_id := "organaro") -> void:
	id = boss_id


func def() -> Dictionary:
	return GameData.BOSSES[id]
