extends Node2D
## Scena di prova di G0: loop a passo fisso, input da tastiera, mouse e gamepad, scala del mondo.
## Il cerchio usa velocità e accelerazione di `T` nelle unità della simulazione (arena 480×270);
## la vista moltiplica per T.WORLD_SCALE. In G1 lo sostituisce la simulazione vera (sim/world.gd).

const ARENA := Rect2(16, 22, 448, 232) # ARENA di src/game/sim/types.ts
const PLAYER_R := 5.0

var tick := 0
var pos := Vector2(240, 236) # ENTRY
var vel := Vector2.ZERO
var prev_pos := pos
var seed_text := Rng.random_seed()
var label: Label


func _ready() -> void:
	label = Label.new()
	label.position = Vector2(24, 16)
	label.add_theme_font_size_override("font_size", 28)
	add_child(label)


## Un passo della simulazione: 1/60 s, indipendente dal frame rate.
func _physics_process(_delta: float) -> void:
	prev_pos = pos
	tick += 1
	var move := Input.get_vector(&"left", &"right", &"up", &"down")
	var target := move * T.player_speed
	vel = vel.move_toward(target, T.player_accel * T.STEP)
	pos += vel * T.STEP
	pos.x = clampf(pos.x, ARENA.position.x + PLAYER_R, ARENA.end.x - PLAYER_R)
	pos.y = clampf(pos.y, ARENA.position.y + PLAYER_R, ARENA.end.y - PLAYER_R)


func _process(_delta: float) -> void:
	label.text = "CANONE — G0   seed %s   tick %d   fps %d" % [seed_text, tick, Engine.get_frames_per_second()]
	queue_redraw()


func _draw() -> void:
	var s := T.WORLD_SCALE
	# Interpolazione tra gli ultimi due passi: movimento fluido anche a 144 Hz.
	var alpha := Engine.get_physics_interpolation_fraction()
	var p := prev_pos.lerp(pos, alpha) * s
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color("#0d1122"))
	draw_rect(Rect2(ARENA.position * s, ARENA.size * s), Color("#172039"))
	draw_rect(Rect2(ARENA.position * s, ARENA.size * s), Color("#4862aa"), false, 4.0)
	draw_circle(p, PLAYER_R * s, Color("#f1e6c0"))
	# Mira: verso il mouse, oppure la levetta destra se inclinata.
	var aim := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
	var dir := aim.normalized() if aim.length() > 0.3 else (get_global_mouse_position() - p).normalized()
	draw_line(p, p + dir * 14.0 * s, Color("#ffcf5c"), 6.0)
	if Input.is_action_pressed(&"attack"):
		draw_arc(p, 12.0 * s, dir.angle() - 0.8, dir.angle() + 0.8, 24, Color("#ffcf5c"), 8.0)
