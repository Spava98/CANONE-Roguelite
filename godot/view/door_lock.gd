class_name DoorLock
## Il blocco delle porte a chiave, uguale in tutti i biomi: uno spartito inchiodato alla porta, tenuto da due catene
## che scendono a V fino a un lucchetto. Sul pentagramma manca la chiave di violino: al suo posto c'è un'impronta
## vuota, che pulsa d'oro quando l'eroe ha in tasca la chiave che la riempie.
## Solo vista: la porta la apre la sim (`doorUnlock`), qui si disegna soltanto.

const INK := Color("#080a14")
const PAPER := Color("#e6d9b8")
const PAPER_HI := Color("#fbf3dc")
const PAPER_LO := Color("#b39f78")
const STAFF := Color("#a08a68")
const NOTE := Color("#241826")
const GOLD := Color("#ffcf5c")
const GOLD_LO := Color("#a8702a")
const STEEL := Color("#cdd4e6")
const STEEL_LO := Color("#4d5370")
## Mezza larghezza e altezza del foglio, contorno escluso.
const HW := 9
const PH := 12
## Tempi del disegno dell'apertura (la vista li scala sulla durata della sim, World.UNLOCK_TICKS): lucchetto che salta, catene che cadono, spartito che si accende e si arrotola.
const UNLOCK_TICKS := 78
const POP := 16
const ROLL := 50

const CLEF := [
	"..#.",
	".#.#",
	".#.#",
	".##.",
	"##..",
	"#.#.",
	"####",
	".##.",
	"..#.",
	".#..",
]
## Note sul pentagramma: colonna e riga della testa (2×2), gambo in su.
const NOTES := [[7, 7], [11, 5], [15, 6]]


## Dispone il disegno sulla porta: si disegna sempre come per la porta in alto, attorno a (0,0), e qui si gira di
## quarti esatti. Il lato alto del foglio guarda fuori dalla stanza, il lucchetto e ciò che cade guardano dentro.
static func _place(c: CanvasItem, d: Dictionary) -> void:
	var x := roundi(d.x)
	var y := roundi(d.y)
	var t: Transform2D
	# I rettangoli occupano [n, n+1): girando, l'origine si sposta di un pixel per restare centrata sulla porta.
	match String(d.get("side", "n")):
		"n": t = Transform2D(Vector2(1, 0), Vector2(0, 1), Vector2(x, y - 12))
		"s": t = Transform2D(Vector2(-1, 0), Vector2(0, -1), Vector2(x + 1, y + 8))
		"w": t = Transform2D(Vector2(0, -1), Vector2(1, 0), Vector2(x - 8, y + 1))
		_: t = Transform2D(Vector2(0, 1), Vector2(-1, 0), Vector2(x + 8, y))
	c.draw_set_transform_matrix(t)


static func _px(c: CanvasItem, x: int, y: int, w: int, h: int, col: Color) -> void:
	c.draw_rect(Rect2(x, y, w, h), col)


## Porta ancora chiusa. `lit`: stanza vinta; `has_key`: l'eroe ha una chiave; `shake`: spinta senza chiave.
static func draw(c: CanvasItem, d: Dictionary, lit: bool, has_key: bool, shake: int, tick: int) -> void:
	_place(c, d)
	var at := Vector2i(shake, 0)
	var dim := 0.0 if lit else 0.4
	var glow := 0.0
	if lit and has_key:
		glow = 0.55 + 0.45 * sin(tick * 0.1)
	_sheet(c, at, PH, dim, glow, 1.0)
	_chains(c, at, dim, 0.0, 1.0)
	_padlock(c, at + Vector2i(0, 8), dim, 1.0, false)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


## Apertura in corso sulla porta davanti all'eroe, al tempo `t` (0..UNLOCK_TICKS): la durata vera è World.UNLOCK_TICKS.
static func draw_unlock(c: CanvasItem, d: Dictionary, t: int) -> void:
	if t < 0 or t >= UNLOCK_TICKS:
		return
	_place(c, d)
	_unlock_parts(c, t)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


static func _unlock_parts(c: CanvasItem, t: int) -> void:
	var at := Vector2i.ZERO
	# Lo spartito: la chiave di violino si riempie d'oro, poi il foglio si arrotola verso l'alto.
	var gold := clampf(t / float(POP), 0, 1)
	var roll := clampf((t - ROLL) / 18.0, 0, 1)
	var a := 1.0 - clampf((t - ROLL - 18) / 10.0, 0, 1)
	var halo := clampf((t - POP) / 10.0, 0, 1) * a
	for k in 3:
		_px(c, at.x - HW - 3 - k * 2, at.y - 9 - k, HW * 2 + 7 + k * 4, roundi(PH * (1 - roll)) + 5 + k * 2, Color(GOLD, 0.10 * halo))
	_sheet(c, at, roundi(PH * (1 - roll)), 0.0, 0.0 if t < 4 else gold, a, roll > 0)
	var f := t - POP
	if f < 0:
		_chains(c, at, 0.0, 0.0, 1.0)
		_padlock(c, at + Vector2i((1 if (t >> 1) % 2 == 0 else -1) if t > 6 else 0, 8), 0.0, 1.0, false)
		return
	# Lucchetto aperto che salta e ricade, catene che si staccano e cadono.
	var fa := 1.0 - clampf((f - 14) / 14.0, 0, 1)
	if fa > 0:
		_chains(c, at, 0.0, f * f * 0.05, fa)
		_padlock(c, at + Vector2i(roundi(f * 0.45), 8 + roundi(-1.6 * f + f * f * 0.09)), 0.0, fa, true)


## Il foglio, `h` righe visibili; `gold` accende la chiave di violino (0 = impronta vuota).
static func _sheet(c: CanvasItem, at: Vector2i, h: int, dim: float, gold: float, a: float, rolling := false) -> void:
	var x0 := at.x - HW
	var y0 := at.y - 6
	var w := HW * 2 + 1
	if h > 0:
		_px(c, x0 - 1, y0 - 1, w + 2, h + 2, Color(INK, a))
		_px(c, x0, y0, w, h, Color(PAPER.darkened(dim), a))
		_px(c, x0, y0, w, 1, Color(PAPER_HI.darkened(dim), a))
		_px(c, x0 + w - 1, y0, 1, h, Color(PAPER_LO.darkened(dim), a))
		for i in 5:
			if 2 + i * 2 < h:
				_px(c, x0 + 1, y0 + 2 + i * 2, w - 2, 1, Color(STAFF.darkened(dim), a))
		for n in NOTES:
			if n[1] + 1 < h:
				_px(c, x0 + n[0], y0 + n[1], 2, 2, Color(NOTE, a))
				_px(c, x0 + n[0] + 1, y0 + n[1] - 4, 1, 4, Color(NOTE, a))
		for r in mini(CLEF.size(), h - 1):
			for k in 4:
				if CLEF[r][k] == "#":
					var col := PAPER_LO.darkened(dim + 0.12).lerp(Color("#c47a10"), gold)
					_px(c, x0 + 1 + k, y0 + 1 + r, 1, 1, Color(col, a))
	if rolling:
		_px(c, x0 - 2, y0 + h - 1, w + 4, 4, Color(INK, a))
		_px(c, x0 - 1, y0 + h, w + 2, 2, Color(PAPER_LO, a))
		_px(c, x0 - 1, y0 + h, w + 2, 1, Color(PAPER_HI, a))


## Due catene dagli spigoli della porta al lucchetto (una V: la X è delle porte murate).
static func _chains(c: CanvasItem, at: Vector2i, dim: float, drop: float, a: float) -> void:
	for s in [-1, 1]:
		for i in 10:
			var x: int = at.x + s * (12 - i)
			var y := at.y + 1 + roundi(i * 0.7) + roundi(drop * (1.0 + i * 0.06))
			_px(c, x, y - 1, 1, 4, Color(INK, a))
			var hi := i % 3 != 2
			_px(c, x, y, 1, 2, Color((STEEL_LO if not hi else STEEL).darkened(dim), a))
			if i % 3 == 1:
				_px(c, x, y + 1, 1, 1, Color(STEEL_LO.darkened(dim), a))
		# Chiodo che tiene la catena alla porta.
		if drop == 0.0:
			_px(c, at.x + s * 12 - 1, at.y, 3, 3, INK)
			_px(c, at.x + s * 12, at.y + 1, 1, 1, GOLD.darkened(dim))


## Lucchetto piccolo d'oro (7×6) con l'arco d'acciaio; `sprung`: arco aperto.
static func _padlock(c: CanvasItem, at: Vector2i, dim: float, a: float, sprung: bool) -> void:
	var x := at.x
	var y := at.y
	var lift := 2 if sprung else 0
	if sprung:
		# Aperto: solo il contorno dell'arco, dentro si vede lo sfondo.
		_px(c, x - 3, y - 4 - lift, 7, 3, Color(INK, a))
		_px(c, x - 3, y - 4 - lift, 3, 5 + lift, Color(INK, a))
	else:
		_px(c, x - 3, y - 4, 7, 5, Color(INK, a))
	_px(c, x - 2, y - 3 - lift, 5, 1, Color(STEEL.darkened(dim), a))
	_px(c, x - 2, y - 2 - lift, 1, 3 + lift, Color(STEEL.darkened(dim), a))
	if not sprung:
		_px(c, x + 2, y - 2, 1, 3, Color(STEEL.darkened(dim), a))
	_px(c, x - 4, y, 9, 7, Color(INK, a))
	_px(c, x - 3, y + 1, 7, 5, Color(GOLD.darkened(dim + 0.1), a))
	_px(c, x - 3, y + 1, 7, 1, Color(GOLD.lightened(0.45).darkened(dim), a))
	_px(c, x - 3, y + 5, 7, 1, Color(GOLD_LO.darkened(dim), a))
	_px(c, x, y + 2, 1, 3, Color(INK, a))
