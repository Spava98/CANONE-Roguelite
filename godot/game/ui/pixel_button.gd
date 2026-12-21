class_name PixelButton
extends Control
## Voce dei menu in pixel art: un Control con il focus di Godot (tastiera, gamepad e mouse lo spostano),
## disegnato con il font delle schermate. Può essere una riga di lista o una carta (icona sopra, nome sotto).
## Il MenuScreen che la contiene decide la navigazione e legge `id`, `desc` e `adjustable`.

signal pressed

var id := ""
var label := ""
var desc := ""
var color: Variant = "#f1e6c0"
var primary := false
var disabled := false
var locked := false
## Scelta attiva in una riga di carte (Leggio): bordo pieno anche senza focus.
var selected := false
## Le frecce sinistra/destra cambiano il valore invece di spostare il focus (Opzioni, Contrappunto).
var adjustable := false
## Riempimento 0–1 di una barra sotto la voce (volumi); < 0 niente barra.
var meter := -1.0
var icon: Texture2D = null
var card := false
## Carta senza nome sotto (inventario): l'icona sta al centro.
var bare := false
## Colore dell'aura attorno all'icona (rarità dell'oggetto); null: nessuna.
var aura: Variant = null
var align := 0


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	mouse_entered.connect(func(): if focus_mode != Control.FOCUS_NONE: grab_focus())


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		grab_focus()
		pressed.emit()
		accept_event()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var focus := has_focus()
	var col := PixelArt.col(color)
	if disabled or locked:
		col = Color(col.r * 0.5 + 0.2, col.g * 0.5 + 0.2, col.b * 0.5 + 0.25, 0.7)
	if bare:
		_draw_bare(focus)
		return
	if card:
		draw_rect(r, Color(0.04, 0.05, 0.1, 0.92))
		var border := PixelArt.col(color) if (focus or selected) else Color(0.25, 0.28, 0.4)
		if locked and not focus:
			border = Color(0.18, 0.19, 0.26)
		draw_rect(r.grow(-0.5), border, false, 1.0)
		if focus:
			draw_rect(r.grow(-2.5), Color(border, 0.5), false, 1.0)
		if icon != null:
			var s := icon.get_size()
			var k := maxi(1, mini(2, int(minf((size.x - 6) / s.x, (size.y - 16) / s.y))))
			var name_h := 12 if label != "" else 0
			var pos := Vector2(roundi((size.x - s.x * k) / 2), roundi((size.y - name_h - s.y * k) / 2) + (1 if name_h > 0 else 0))
			if aura != null and not locked:
				PixelArt.draw_aura(self, icon, pos, aura, Time.get_ticks_msec() * 0.06, k)
			draw_texture_rect(icon, Rect2(pos, s * k), false, Color(0.25, 0.25, 0.3, 0.9) if locked else Color.WHITE)
		if locked:
			PixelArt.text_shadow(self, "?", size.x / 2, size.y / 2 - 8, "#5a6080", 1, 1)
		var name := label if PixelArt.big_width(label) <= size.x - 4 else _fit(label, int(size.x) - 4)
		PixelArt.big_text(self, name, size.x / 2, size.y - 11, col, 1, 1)
		return
	if focus:
		var glow := Color(1, 0.76, 0.36, 0.3 if primary else 0.22)
		if align == 0:
			# Luce che sfuma verso destra, come quella della vetrata.
			var end := Color(glow, 0.0)
			draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]), PackedColorArray([glow, end, end, glow]))
		else:
			draw_rect(r, glow)
		draw_rect(Rect2(0, 0, 2, size.y), PixelArt.col("#ffcf5c"))
	elif primary and align != 0:
		draw_rect(r, Color(1, 1, 1, 0.05))
	if selected:
		# Scelta corrente di una riga del Leggio: cornice del suo colore.
		draw_rect(r.grow(-0.5), Color(col, 0.8), false, 1.0)
	var tx := 6.0 if align == 0 else size.x / 2
	var ty := roundi((size.y - 10) / 2.0)
	var text := label if PixelArt.big_width(label) <= size.x - 8 else _fit(label, int(size.x) - 8)
	PixelArt.big_text(self, text, tx, ty, PixelArt.col("#ffcf5c") if focus and not disabled else col, 1, align)
	if meter >= 0:
		var mw := 60.0
		var mx := size.x - mw - 6
		var my := size.y - 4
		draw_rect(Rect2(mx, my, mw, 2), Color(0.1, 0.14, 0.25))
		draw_rect(Rect2(mx, my, roundf(mw * clampf(meter, 0, 1)), 2), PixelArt.col("#9be7ff"))


## Oggetto dell'inventario: l'icona con la sua aura, senza riquadro; col focus, quattro angoli bianchi.
func _draw_bare(focus: bool) -> void:
	var pos := ((size - icon.get_size()) / 2).round()
	if aura != null and not locked:
		PixelArt.draw_aura(self, icon, pos, aura, Time.get_ticks_msec() * 0.06)
	draw_texture(icon, pos, Color(0.45, 0.45, 0.55, 0.8) if locked else Color.WHITE)
	if focus:
		for cx in [0.0, size.x - 1]:
			for cy in [0.0, size.y - 1]:
				draw_rect(Rect2(cx if cx == 0 else cx - 4, cy, 5, 1), Color.WHITE)
				draw_rect(Rect2(cx, cy if cy == 0 else cy - 4, 1, 5), Color.WHITE)


## L'aura respira: finché c'è, la voce si ridisegna.
func _process(_d: float) -> void:
	if aura != null and is_visible_in_tree():
		queue_redraw()


## Taglia un testo con i puntini perché stia in `w` pixel.
static func _fit(s: String, w: int) -> String:
	while s.length() > 1 and PixelArt.big_width(s + "…") > w:
		s = s.substr(0, s.length() - 1)
	return s + "…"
