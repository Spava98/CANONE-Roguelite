class_name DescentScene
extends Control
## La discesa fra un livello e l'altro (docs/plan/passaggi.md): l'eroe continua il tuffo di testa nel pozzo, a metà si
## raddrizza e alla fine torna a tuffarsi verso il fondo; le sue Voci cadono dietro
## in ritardo, come un canone; a metà la parete diventa quella del bioma di sotto. In basso i cinque movimenti
## della run sono note che scendono sul pentagramma. Un tasto qualsiasi la salta.

signal finished

const W := 480
const H := 270
const LENGTH := 3.4
const FADE := 0.3
## Pozzo percorso in tutto, in pixel, e punto (0–1) in cui la parete nuova arriva a metà schermo.
const TRAVEL := 1500.0
const SEAM_AT := 0.45
## Ritardo di ogni Voce dietro l'eroe, in secondi.
const DELAY := 0.3
const NUMERALS := ["I", "II", "III", "IV", "V"]

var from := "sagrato"
var to := "navata"
var hero := "corifea"
var voices := 1
var t := 0.0
var _walls: Array[Texture2D] = []
var _done := false


static func make(from_id: String, to_id: String, hero_id: String, voice_count: int) -> DescentScene:
	var s := DescentScene.new()
	s.from = from_id
	s.to = to_id
	s.hero = hero_id
	s.voices = clampi(voice_count, 0, 5)
	for id in [from_id, to_id]:
		s._walls.append(load("res://assets/passages/shaft_%s.png" % id))
	s.size = Vector2(W, H)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	return s


func _process(delta: float) -> void:
	t += minf(delta, 0.1)
	queue_redraw()
	if t >= LENGTH and not _done:
		_done = true
		finished.emit()


## Salta alla dissolvenza finale. I primi istanti non contano: è ancora il tasto con cui si è scesi.
func skip() -> void:
	if t > 0.25:
		t = maxf(t, LENGTH - FADE)


func _input(e: InputEvent) -> void:
	var press: bool = (e is InputEventKey and e.pressed and not e.echo) or (e is InputEventMouseButton and e.pressed) \
		or (e is InputEventJoypadButton and e.pressed)
	if press:
		get_viewport().set_input_as_handled()
		skip()


## Strada fatta nel pozzo: parte piano, corre, rallenta appena alla fine.
static func travelled(at: float) -> float:
	var k := clampf(at / LENGTH, 0, 1)
	return TRAVEL * (k * k * (1.8 - 0.8 * k))


func _wall(i: int, scroll: float, y0: float, y1: float) -> void:
	if y1 <= y0:
		return
	var y := y0
	while y < y1:
		var src := fposmod(y + scroll, H)
		var h := minf(H - src, y1 - y)
		draw_texture_rect_region(_walls[i], Rect2(0, y, W, h), Rect2(0, src, W, h), Color(0.82, 0.82, 0.86))
		y += h


## Dove sta chi cade, `at` secondi dopo l'inizio.
func _fall(at: float) -> Vector2:
	return Vector2(W / 2 + sin(at * 2.1) * 26 + sin(at * 5.3) * 3, lerpf(-30, 150, smoothstep(0.0, 1.0, at / 1.1)) + maxf(0, at - 2.7) * 260)


## Quanto è capovolto (0 in piedi, PI di testa), a scatti di 15 gradi come nel tuffo.
static func _turn(at: float) -> float:
	var k := 1 - smoothstep(0.85, 1.35, at) + smoothstep(2.35, 2.75, at)
	return snappedf(PI * 0.94 * k + sin(at * 2.1 + 0.6) * 0.18, PI / 12)


func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color.BLACK)
	var s := roundf(travelled(t))
	var seam := roundf(H / 2.0 + travelled(LENGTH * SEAM_AT) - s)
	_wall(0, s, 0, clampf(seam, 0, H))
	_wall(1, s, clampf(seam, 0, H), H)
	var col := PixelArt.col(Passages.color(to))
	# La soglia fra i due luoghi: una cornice con la luce di quello sotto.
	if seam > -30 and seam < H + 30:
		draw_rect(Rect2(0, seam - 5, W, 10), Color("#0b1526"))
		draw_rect(Rect2(0, seam - 5, W, 1), Color(col, 0.9))
		draw_rect(Rect2(0, seam + 3, W, 1), Color(col, 0.45))
		for i in 12:
			draw_rect(Rect2(0, seam + 5 + i * 2, W, 2), Color(col, 0.16 * (1 - i / 12.0)))
	if from == "sagrato":
		_water(s)
		_fallers(col)
		_card(col)
		_dark()
		return
	# Aria: scie sottili verso l'alto, più lunghe quando si corre.
	var speed := (travelled(t + 0.02) - travelled(t)) / 0.02
	for i in 34:
		var h := fposmod(sin(i * 91.7) * 43758.5, 1.0)
		var x := floorf(fposmod(i * 61.8, W))
		var len := 4 + speed * (0.02 + 0.03 * h)
		var y := fposmod(h * 400 - s * (1.2 + h), H + 60.0) - 40
		draw_rect(Rect2(x, roundf(y), 1, roundf(len)), Color(col, 0.10 + 0.22 * h))
	_fallers(col)
	_card(col)
	_dark()


## Sott'acqua (dal Sagrato alla Navata): la superficie con la luce della vetrata si allontana, i raggi si perdono,
## le bolle salgono.
func _water(s: float) -> void:
	draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.22, 0.36, 0.42))
	var top := 46.0 - s * 0.35
	var light := clampf(1 - s / 900.0, 0, 1)
	for i in 7:
		var x := 90.0 + i * 50 + sin(t * 0.7 + i * 1.9) * 14
		var wd := 12.0 + 8 * sin(i * 2.3)
		var lean := (x - 240) * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(x, top), Vector2(x + wd, top), Vector2(x + wd * 2.2 + lean, H), Vector2(x - wd + lean, H)]),
			Color(1, 0.84, 0.5, 0.10 * light))
	if top > -12:
		draw_rect(Rect2(0, 0, W, maxf(0, top)), Color("#f3d98a", 0.55))
		for x in range(0, W, 4):
			var y := roundf(top + sin(x * 0.07 + t * 3) * 2.5 + sin(x * 0.19 - t * 2) * 1.5)
			draw_rect(Rect2(x, y, 4, 2), Color("#fffbe0", 0.9))
			draw_rect(Rect2(x, y + 2, 4, 3), Color("#86cfcf", 0.5))
	for i in 46:
		var h := fposmod(sin(i * 91.7) * 43758.5, 1.0)
		# Metà delle bolle sale dal corpo, le altre dal fondo.
		var x := fposmod(i * 61.8, W) if i % 2 else 240 + (h - 0.5) * 70
		var y := fposmod(h * 400 - s * (0.5 + h * 0.5) - t * 40, H + 30.0) - 15
		var r := 1 + int(h * 3)
		x = roundf(x + sin(t * 3 + i) * 3)
		y = roundf(y)
		if y < top:
			continue
		if r == 1:
			draw_rect(Rect2(x, y, 1, 1), Color("#c9f0dc", 0.7))
		else:
			draw_rect(Rect2(x - r, y - r + 1, r * 2, r * 2 - 2), Color("#86cfcf", 0.28))
			draw_rect(Rect2(x - r + 1, y - r, r * 2 - 2, r * 2), Color("#86cfcf", 0.28))
			draw_rect(Rect2(x - r + 1, y - r + 1, 1, 1), Color("#f6fbe6", 0.9))


func _fallers(col: Color) -> void:
	draw_texture_rect(PixelArt.glow(120), Rect2(_fall(t) - Vector2(80, 90), Vector2(160, 160)), false, Color(col, 0.22))
	# Le Voci dietro, poi l'eroe: stessa caduta, in ritardo.
	for i in range(voices, -1, -1):
		var at := t - i * DELAY
		if at <= 0:
			continue
		var p := _fall(at) - Vector2(0, i * 24)
		var tint: Variant = null if i == 0 else Fx.voice_color(i - 1)
		var tex: Texture2D
		if PixelArt.has_hero_anim(hero):
			var turn := _turn(at)
			tex = PixelArt.hero_frame_at(hero, PixelArt.hero_frame_index("dive_fly" if turn > PI / 4 else "idle", at * 1000), tint, 2)
		else:
			tex = PixelArt.sprite("char_" + hero, tint)
		draw_set_transform(p.round(), _turn(at))
		draw_texture(tex, -(tex.get_size() / 2).round(), Color(1, 1, 1, 1.0 if i == 0 else 0.6 - i * 0.07))
		draw_set_transform(Vector2.ZERO)


func _dark() -> void:
	var dark := maxf(1 - t / FADE, 1 - (LENGTH - t) / FADE)
	if dark > 0:
		draw_rect(Rect2(0, 0, W, H), Color(0, 0, 0, clampf(dark, 0, 1)))


## Nome del bioma, una riga di storia e i cinque movimenti.
func _card(col: Color) -> void:
	var a := smoothstep(0.5, 0.9, t)
	if a <= 0:
		return
	var ids: Array = GameData.BIOMES.map(func(b): return b.id)
	var at := ids.find(to)
	for i in 18:
		draw_rect(Rect2(0, i * 4, W, 4), Color(0, 0, 0, 0.62 * a * (1 - i / 18.0)))
		draw_rect(Rect2(0, H - 4 - i * 4, W, 4), Color(0, 0, 0, 0.78 * a * (1 - i / 18.0)))
	PixelArt.text_shadow(self, GameData.t("passage.movement", {"n": NUMERALS[at]}), W / 2, 20, Color("#c9bda0", a), 1, 1)
	PixelArt.text_shadow(self, GameData.t("hud.biome.%s" % to), W / 2, 30, Color(col, a), 3, 1)
	PixelArt.big_text(self, GameData.t("passage.%s.line" % to), W / 2, 248, Color("#f1e6c0", a * smoothstep(0.9, 1.3, t)), 1, 1)
	var x0 := W / 2 - 80
	for i in 5:
		draw_rect(Rect2(x0 - 16, 218 + i * 5, 192, 1), Color("#8c95bd", 0.55 * a))
	for i in ids.size():
		var p := Vector2(x0 + i * 40, 218 + i * 5)
		var now := i == at
		var c := Color("#ffcf5c") if i < at else (col if now else Color("#4a5276"))
		if now:
			draw_texture_rect(PixelArt.glow(40), Rect2(p - Vector2(14, 14), Vector2(28, 28)), false, Color(col, a * (0.5 + 0.3 * sin(t * 7))))
		draw_rect(Rect2(p.x - 2, p.y - 2, 5, 4), Color(c, a))
		draw_rect(Rect2(p.x - 3, p.y - 1, 7, 2), Color(c, a))
		draw_rect(Rect2(p.x + 3, p.y - 11, 1, 10), Color(c, a))
