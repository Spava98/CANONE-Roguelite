class_name Recorder
extends RefCounted
## Buffer circolare delle azioni del giocatore nella stanza corrente (src/game/echo/echo.ts).
## Ogni fotogramma registrato è ciò che una Voce ripeterà più tardi.

const REC_SIZE := 2048
const REC_MASK := REC_SIZE - 1


class RecFrame:
	var tick := -1
	var x := 0.0
	var y := 0.0
	var face := 1
	var aim_x := 1.0
	var aim_y := 0.0
	## Azione avviata in questo tick, se c'è.
	var has_start := false
	var start := {"kind": "swing", "dx": 1.0, "dy": 0.0, "value": 0.0}
	## Arpa: attesa della prossima nota e se sta suonando (solo per il disegno).
	var charge := 0.0
	var charging := false
	var dashing := false
	var dash_start := false


var _frames: Array[RecFrame] = []
var _start_tick := 0


func _init() -> void:
	_frames.resize(REC_SIZE)
	for i in REC_SIZE:
		_frames[i] = RecFrame.new()


## Da chiamare all'ingresso in una stanza: le Voci non ripetono la stanza precedente.
func reset(tick: int) -> void:
	_start_tick = tick


func write(tick: int, p: Player) -> void:
	var f := _frames[tick & REC_MASK]
	f.tick = tick
	f.x = p.x
	f.y = p.y
	f.face = p.face
	f.aim_x = p.aim_x
	f.aim_y = p.aim_y
	f.has_start = p.started != null
	if p.started != null:
		f.start.kind = p.started.kind
		f.start.dx = p.started.dx
		f.start.dy = p.started.dy
		f.start.value = p.started.value
	f.charge = p.ws.charge
	f.charging = p.ws.charging
	f.dashing = p.state == "dash"
	f.dash_start = p.dash_start


func at(tick: int) -> RecFrame:
	if tick < _start_tick:
		return null
	var f := _frames[tick & REC_MASK]
	return f if f.tick == tick else null
