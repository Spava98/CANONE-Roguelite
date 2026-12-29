class_name MenuScreen
extends Control
## Una schermata di menu in pixel art a 480×270: titolo, righe d'informazione, voci (PixelButton) e la
## descrizione della voce col focus. Navigazione nativa: il focus dei Control di Godot si sposta nelle
## quattro direzioni cercando la voce più vicina sullo schermo (con giro da capo), con frecce, tasti di
## movimento scelti nei Comandi, d-pad e levetta; Invio/A sceglie, Esc/B torna indietro, il mouse punta.
## Le voci `adjustable` usano sinistra/destra per cambiare valore (Opzioni). Le liste lunghe scorrono.

signal picked(id: String)
signal adjusted(id: String, dir: int)
signal back_requested
## Tasto non di navigazione (codice del browser, es. "KeyR", "Backspace"), per le scorciatoie di schermata.
signal key(code: String)
## Il focus è passato a un'altra voce.
signal focus_moved(id: String)
## Sinistra/destra in una riga di scelte (`choice_rows`) hanno portato a questa voce. Il solo passaggio del mouse no.
signal chosen(id: String)
## Che dispositivo si sta usando (vero: gamepad), a ogni comando.
signal device(pad: bool)

const W := 480
const H := 270
const INK := Color("#05060c")
const GOLD := "#ffcf5c"
const CREAM := "#f1e6c0"
const MUTED := "#8c95bd"

var title := ""
var title_color: Variant = GOLD
var info := ""
var message := ""
var message_color: Variant = GOLD
var hint := ""
## Testo al posto della descrizione della voce col focus (se non vuoto).
var desc_override := ""
var desc_color: Variant = CREAM
## Riquadro del pannello scuro; vuoto: nessun pannello (la scena dietro resta visibile).
var panel := Rect2(60, 14, 360, 242)
## Falso: niente riquadro e testi allineati a sinistra (menu principale, sopra la cattedrale).
var frame := true
var show_desc := true
## Dove scrivere la descrizione (y) e quante righe al massimo.
var desc_y := 206
var desc_lines := 4
## Disegno aggiuntivo della schermata (riceve questo Control).
var drawer: Callable
## Mentre è vero, ogni tasto va a `key` (riassegnazione dei Comandi).
var capture := false
## Opacità dello sfondo scuro su tutto lo schermo (sopra il gioco in pausa, per esempio).
var dim := 0.0
## Falso: i tasti di movimento dei Comandi non spostano il focus (si sta scrivendo un seed).
var nav_keys := true

var _buttons: Array[PixelButton] = []
var _clip: Control
var _inner: Control
var _list_rect := Rect2()
var _row_h := 13
## Righe di voci delle sezioni (`sections`): su e giù passano alla riga accanto, senza saltare quelle corte.
var _rows: Array = []
## Righe di scelte (Leggio): su e giù cambiano riga e tornano sulla voce già scelta, sinistra e destra
## restano nella riga. Ogni riga è un Array di PixelButton.
var choice_rows: Array = []
## Vero mentre `picked` arriva da un clic (il mouse sceglie senza passare alla riga dopo).
var by_mouse := false

## Condiviso fra le schermate: una direzione tenuta premuta continua anche se la schermata si ricostruisce.
static var _nav := PadNav.new()


func _init() -> void:
	size = Vector2(W, H)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	get_viewport().gui_focus_changed.connect(_on_focus)
	_nav.sync()


## Voci in colonna. `items`: [{id, label, desc?, color?, primary?, disabled?, adjustable?, meter?}].
## opts: x, y, w, row (altezza), rows (righe visibili prima di scorrere), align.
func list(items: Array, opts := {}) -> void:
	var x: float = opts.get("x", panel.position.x + 12)
	var y: float = opts.get("y", panel.position.y + 34)
	var w: float = opts.get("w", panel.size.x - 24)
	_row_h = opts.get("row", 13)
	var rows: int = opts.get("rows", items.size())
	_list_rect = Rect2(x, y, w, _row_h * mini(rows, items.size()))
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.position = _list_rect.position
	_clip.size = _list_rect.size
	add_child(_clip)
	_inner = Control.new()
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.size = Vector2(w, _row_h * items.size())
	_clip.add_child(_inner)
	for i in items.size():
		var it: Dictionary = items[i]
		var b := button(it)
		b.align = opts.get("align", 0)
		add(b, Rect2(0, i * _row_h, w, _row_h - 1), _inner)


## Griglia di caselle che scorre per righe. opts: x, y, cols, cell (Vector2), rows (righe visibili).
func grid(items: Array, opts := {}) -> void:
	var cols: int = opts.get("cols", 8)
	var cell: Vector2 = opts.get("cell", Vector2(32, 26))
	var rows_total := ceili(items.size() / float(cols))
	var rows: int = opts.get("rows", rows_total)
	_row_h = int(cell.y)
	_list_rect = Rect2(opts.get("x", panel.position.x + 12), opts.get("y", panel.position.y + 34), cell.x * cols, cell.y * mini(rows, rows_total))
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.position = _list_rect.position
	_clip.size = _list_rect.size
	add_child(_clip)
	_inner = Control.new()
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inner.size = Vector2(cell.x * cols, cell.y * rows_total)
	_clip.add_child(_inner)
	for i in items.size():
		add(button(items[i]), Rect2((i % cols) * cell.x, (i / cols) * cell.y, cell.x - 2, cell.y - 2), _inner)


## Sezioni con un titolo e una griglia di caselle, una sotto l'altra, che scorrono insieme (gli oggetti della run).
## `secs`: [{label, color, items}]. opts: x, y, w, h (area visibile), cell (Vector2).
func sections(secs: Array, opts := {}) -> void:
	var cell: Vector2 = opts.get("cell", Vector2(24, 22))
	var w: float = opts.get("w", panel.size.x - 24)
	var cols := maxi(1, int(w / cell.x))
	_row_h = int(cell.y)
	_list_rect = Rect2(opts.get("x", panel.position.x + 12), opts.get("y", panel.position.y + 34), w, opts.get("h", 180.0))
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.position = _list_rect.position
	_clip.size = _list_rect.size
	add_child(_clip)
	_inner = Control.new()
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_inner)
	var heads := []
	var y := 0.0
	for sec in secs:
		heads.append([sec, y])
		var top := y
		y += 11
		for i in sec.items.size():
			if i % cols == 0:
				_rows.append([])
			var b := button(sec.items[i])
			b.bare = true
			# Col focus sulla prima riga si vede anche il titolo della sezione.
			if i < cols:
				b.set_meta("top", top)
			add(b, Rect2((i % cols) * cell.x, y + (i / cols) * cell.y, cell.x - 2, cell.y - 2), _inner)
			_rows[-1].append(b)
		y += ceili(sec.items.size() / float(cols)) * cell.y + 3
	_inner.size = Vector2(w, maxf(0, y - 5))
	_inner.draw.connect(func() -> void:
		for h in heads:
			var tw := PixelArt.big_width(h[0].label)
			PixelArt.big_text(_inner, h[0].label, 0, h[1], h[0].color)
			_inner.draw_rect(Rect2(tw + 4, h[1] + 5, maxf(0, w - tw - 8), 1), Color(PixelArt.col(h[0].color), 0.3)))


func _neighbor_row(from: PixelButton, d: Vector2i) -> PixelButton:
	for r in _rows.size():
		var i: int = _rows[r].find(from)
		if i < 0:
			continue
		if d.y != 0:
			var row: Array = _rows[posmod(r + d.y, _rows.size())]
			return row[mini(i, row.size() - 1)]
		# Sinistra e destra scorrono tutte le caselle in ordine di lettura.
		return _buttons[posmod(_buttons.find(from) + d.x, _buttons.size())]
	return null


## Una voce dalle chiavi di un dizionario (vedi `list`).
static func button(it: Dictionary) -> PixelButton:
	var b := PixelButton.new()
	b.id = it.get("id", "")
	b.label = it.get("label", "")
	b.desc = it.get("desc", "")
	b.color = it.get("color", CREAM)
	b.primary = it.get("primary", false)
	b.disabled = it.get("disabled", false)
	b.locked = it.get("locked", false)
	b.selected = it.get("selected", false)
	b.adjustable = it.get("adjustable", false)
	b.meter = it.get("meter", -1.0)
	b.icon = it.get("icon")
	b.card = it.get("card", false)
	b.short = it.get("short", "")
	b.aura = it.get("aura")
	b.choice = it.get("choice", false)
	return b


func add(b: PixelButton, r: Rect2, parent: Control = null) -> PixelButton:
	b.position = r.position
	b.size = r.size
	(parent if parent != null else self).add_child(b)
	_buttons.append(b)
	b.pressed.connect(func() -> void:
		by_mouse = true
		_pick(b)
		by_mouse = false)
	return b


func buttons() -> Array[PixelButton]:
	return _buttons


func focused() -> PixelButton:
	var f := get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	return f if f is PixelButton and _buttons.has(f) else null


func focused_id() -> String:
	var f := focused()
	return f.id if f != null else ""


func focused_index() -> int:
	return _buttons.find(focused())


func focus_index(i: int) -> void:
	if _buttons.is_empty():
		return
	var b := _buttons[clampi(i, 0, _buttons.size() - 1)]
	if b.is_inside_tree():
		b.grab_focus()
	else:
		b.ready.connect(b.grab_focus, CONNECT_ONE_SHOT)


func focus_id(id: String) -> void:
	for i in _buttons.size():
		if _buttons[i].id == id:
			focus_index(i)
			return
	focus_index(0)


func _pick(b: PixelButton) -> void:
	if not b.disabled:
		picked.emit(b.id)


func _on_focus(c: Control) -> void:
	if not (c is PixelButton and _buttons.has(c)):
		return
	# Lista che scorre: la voce col focus resta visibile.
	if _inner != null and c.get_parent() == _inner:
		var top := -_inner.position.y
		var first: float = c.get_meta("top", c.position.y)
		if first < top:
			_inner.position.y = -first
		elif c.position.y + _row_h > top + _list_rect.size.y:
			_inner.position.y = -(c.position.y + _row_h - _list_rect.size.y)
	queue_redraw()
	focus_moved.emit(c.id)


# ─── Input ─────────────────────────────────────────────────────────────

func _dir(e: InputEvent) -> Vector2i:
	if e is InputEventJoypadButton or e is InputEventJoypadMotion:
		return _nav.feed(e)
	for pair in [[&"ui_up", Vector2i.UP], [&"ui_down", Vector2i.DOWN], [&"ui_left", Vector2i.LEFT], [&"ui_right", Vector2i.RIGHT]]:
		if e.is_action_pressed(pair[0], true):
			return pair[1]
	# I tasti di movimento scelti nei Comandi muovono anche i menu (solo tastiera: il gamepad ha già ui_*).
	if e is InputEventKey and nav_keys:
		for pair in [[&"up", Vector2i.UP], [&"down", Vector2i.DOWN], [&"left", Vector2i.LEFT], [&"right", Vector2i.RIGHT]]:
			if InputMap.has_action(pair[0]) and e.is_action_pressed(pair[0], true):
				return pair[1]
	return Vector2i.ZERO


func _input(e: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if (e is InputEventJoypadButton and e.pressed) or (e is InputEventJoypadMotion and e.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y] and absf(e.axis_value) > 0.5):
		device.emit(true)
	elif (e is InputEventKey or e is InputEventMouseButton) and e.pressed or (e is InputEventMouseMotion and e.relative.length() > 1):
		device.emit(false)
	if capture:
		if e is InputEventKey and e.pressed and not e.echo:
			key.emit(KeyMap.code_of(e))
			get_viewport().set_input_as_handled()
		return
	var d := _dir(e)
	if d != Vector2i.ZERO:
		get_viewport().set_input_as_handled()
		_move(d)
		return
	if e is InputEventMouseButton and e.pressed and not _rows.is_empty() and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var step := _row_h * (-1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1)
		_inner.position.y = clampf(_inner.position.y - step, minf(0, _list_rect.size.y - _inner.size.y), 0)
		get_viewport().set_input_as_handled()
		return
	if e.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		var f := focused()
		if f != null:
			_pick(f)
		return
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		back_requested.emit()
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var code := KeyMap.code_of(e)
		if code != "":
			key.emit(code)
	elif e is InputEventJoypadButton and e.pressed:
		key.emit("Pad%d" % e.button_index)


func _move(d: Vector2i) -> void:
	var f := focused()
	if f == null:
		focus_index(0)
	elif f.adjustable and d.x != 0:
		adjusted.emit(f.id, d.x)
		queue_redraw()
	elif not choice_rows.is_empty():
		_move_choice(f, d)
	else:
		var n := _neighbor(f, d)
		if n != null:
			n.grab_focus()


func _move_choice(from: PixelButton, d: Vector2i) -> void:
	for r in choice_rows.size():
		var i: int = choice_rows[r].find(from)
		if i < 0:
			continue
		if d.y != 0:
			var row: Array = choice_rows[posmod(r + d.y, choice_rows.size())]
			var now := row.filter(func(b): return b.selected)
			(row[0] if now.is_empty() else now[0]).grab_focus()
		elif choice_rows[r].size() > 1:
			var n: PixelButton = choice_rows[r][posmod(i + d.x, choice_rows[r].size())]
			n.grab_focus()
			chosen.emit(n.id)
		return


## La voce più vicina in direzione `d` (centro contro centro, penalizzando lo scarto laterale, prima nel cono di 45°);
## se non ce n'è, il giro da capo: la più lontana dalla parte opposta, sulla stessa linea.
func _neighbor(from: PixelButton, d: Vector2i) -> PixelButton:
	if not _rows.is_empty():
		return _neighbor_row(from, d)
	var o := from.get_global_rect().get_center()
	var best: PixelButton = null
	var best_s := INF
	var wrap: PixelButton = null
	var wrap_s := INF
	for b in _buttons:
		if b == from or not b.is_visible_in_tree() or b.focus_mode == Control.FOCUS_NONE:
			continue
		var p := b.get_global_rect().get_center() - o
		var along := p.x * d.x + p.y * d.y
		var side := absf(p.y if d.x != 0 else p.x)
		if along > 0.5:
			# Prima le voci dentro un cono di 45° nella direzione scelta, poi le altre.
			var s := along + side * 2.0 + (0.0 if side <= along else 10000.0)
			if s < best_s:
				best_s = s
				best = b
		elif along < -0.5:
			var s := along + side * 4.0
			if s < wrap_s:
				wrap_s = s
				wrap = b
	return best if best != null else wrap


# ─── Disegno ───────────────────────────────────────────────────────────

func _process(_d: float) -> void:
	queue_redraw()
	if is_visible_in_tree() and not capture:
		var d := _nav.tick()
		if d != Vector2i.ZERO:
			_move(d)


## Riquadro: pietra quasi nera, bordo blu della cattedrale, filetto d'oro interrotto da un rombo agli angoli.
func _draw_panel() -> void:
	var p := panel
	draw_rect(p, Color(0.012, 0.02, 0.045, 0.93))
	draw_rect(p.grow(-0.5), Color("#1e3e5b"), false, 1.0)
	var g := Color("#a5742f")
	var i := p.grow(-2)
	var a := Color(g, 0.55)
	draw_rect(Rect2(i.position.x + 6, i.position.y, i.size.x - 12, 1), a)
	draw_rect(Rect2(i.position.x + 6, i.end.y - 1, i.size.x - 12, 1), a)
	draw_rect(Rect2(i.position.x, i.position.y + 6, 1, i.size.y - 12), a)
	draw_rect(Rect2(i.end.x - 1, i.position.y + 6, 1, i.size.y - 12), a)
	for x in [i.position.x + 1, i.end.x - 4]:
		for y in [i.position.y + 1, i.end.y - 4]:
			draw_rect(Rect2(x + 1, y, 1, 3), g)
			draw_rect(Rect2(x, y + 1, 3, 1), g)
			draw_rect(Rect2(x + 1, y + 1, 1, 1), Color("#ffe9a0"))


func _draw() -> void:
	if dim > 0:
		draw_rect(Rect2(0, 0, W, H), Color(INK, dim))
	if panel.size.x > 0 and frame:
		_draw_panel()
	var cx := panel.get_center().x if panel.size.x > 0 else W / 2.0
	var al := 1
	if not frame:
		cx = panel.position.x + 12
		al = 0
	var y := panel.position.y + 6
	if title != "":
		PixelArt.big_text(self, title, cx, y, title_color, 1, 1)
		y += 13
	if info != "":
		for line in PixelArt.wrap(PixelArt.plain(info), int(panel.size.x) - 24):
			PixelArt.text_shadow(self, line, cx, y, MUTED, 1, 1)
			y += 7
	if _inner != null and _inner.size.y > _list_rect.size.y:
		# Frecce di scorrimento.
		if _inner.position.y < 0:
			PixelArt.text_shadow(self, "↑", _list_rect.end.x - 6, _list_rect.position.y - 6, MUTED)
		if _inner.position.y + _inner.size.y > _list_rect.size.y + 1:
			PixelArt.text_shadow(self, "↓", _list_rect.end.x - 6, _list_rect.end.y + 1, MUTED)
	if drawer.is_valid():
		drawer.call(self)
	var dy := desc_y
	if message != "":
		for line in PixelArt.wrap(PixelArt.plain(message), int(panel.size.x) - 24):
			PixelArt.big_text(self, line, cx, dy - 12, message_color, 1, al)
			dy += 10
	if show_desc:
		var f := focused()
		var text := desc_override if desc_override != "" else (f.desc if f != null else "")
		if text != "":
			var lines := PixelArt.wrap(PixelArt.plain(text), int(panel.size.x) - 24)
			for i in mini(lines.size(), desc_lines):
				PixelArt.big_text(self, lines[i], cx, dy + i * 10, desc_color if i == 0 or desc_override == "" else CREAM, 1, al)
	if hint != "":
		PixelArt.text_shadow(self, PixelArt.plain(hint), cx, panel.end.y - 9 if panel.size.x > 0 else H - 10, MUTED, 1, al)
