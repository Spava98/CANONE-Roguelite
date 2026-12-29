class_name Hud
extends CanvasLayer
## HUD e pannelli in pixel art a 480×270 (porting di drawHud in render.ts; i pannelli sostituiscono le schermate HTML
## della versione browser con lo stesso font pixel). Scelte con 1-3, clic o frecce + Invio.

signal chosen(index: int)
signal restart_requested

const VIEW_W := 480
const VIEW_H := 270
const INK := Color("#05060c")
const LOW_HP := 0.25
const CREAM := "#f1e6c0"

var w: World
var fx: Fx
var paused := false
var pad := false
var partitura_key := "Q"
var interact_key := "E"
## Scena nel Sagrato (SagratoView): bande nere, 0–1, e resto dell'HUD nascosto.
const BAR := 30
var scene := false
var bars := 0.0
## Echi del profilo (HUD del Sagrato).
var echi := 0
## Pannelli di fine run disegnati qui (solo senza menu: l'App mostra il riepilogo).
var end_panels := true
## Suggerimento del tutorial a schermo ("" nessuno).
var hint_text := ""

var _c: Node2D
var _low_hp_vignette: Texture2D
var _dash_was_ready := true
var _dash_flash := 0
## Pannello aperto: "", "event", "dead", "victory"; con le aree cliccabili e la voce evidenziata.
var _panel := ""
var _hits: Array[Rect2] = []
var _sel := 0
var _nav := PadNav.new()
## Camera della vista (WorldView.cam): per mettere il pannello della porta accanto alla porta.
var cam := Vector2.ZERO


func _ready() -> void:
	layer = 10
	_c = Node2D.new()
	_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_c)
	_c.draw.connect(_draw)
	var g := Gradient.new()
	g.set_color(0, Color(0.86, 0.12, 0.235, 0))
	g.set_color(1, Color(0.86, 0.12, 0.235, 0.65))
	g.set_offset(0, 80.0 / 280.0)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(0.5 + 280.0 / VIEW_W, 0.5)
	t.width = VIEW_W
	t.height = VIEW_H
	_low_hp_vignette = t


func _process(_delta: float) -> void:
	if w == null:
		return
	var kind := ""
	if w.phase == "event" and w.event != null:
		kind = "event"
	elif w.phase == "dead" and w.over_ticks > 40 and end_panels:
		kind = "dead"
	elif w.phase == "victory" and end_panels:
		kind = "victory"
	if kind != _panel:
		_panel = kind
		_sel = 0
		_nav.hold()
	if paused:
		# Gli eventi del pad vanno al menu: qui si segue solo cosa resta premuto.
		_nav.sync()
	elif _panel != "":
		_move(_nav.tick())
	_c.queue_redraw()


func _move(d: Vector2i) -> void:
	_sel = clampi(_sel + d.x + d.y, 0, maxi(0, _hits.size() - 1))


func _input(event: InputEvent) -> void:
	# La levetta si segue anche a pannello chiuso, per distinguere una nuova spinta da una già in corso.
	var step := _nav.feed(event)
	if _panel == "" or paused:
		return
	if step != Vector2i.ZERO:
		_move(step)
	elif event is InputEventJoypadMotion or (event is InputEventJoypadButton and PadNav.DPAD.has(event.button_index)):
		return
	elif event is InputEventMouseMotion:
		var m := _c.get_local_mouse_position()
		for i in _hits.size():
			if _hits[i].has_point(m):
				_sel = i
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var m := _c.get_local_mouse_position()
		for i in _hits.size():
			if _hits[i].has_point(m):
				_activate(i)
				get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"ui_left") or event.is_action_pressed(&"ui_up"):
		_move(Vector2i.LEFT)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_down"):
		_move(Vector2i.RIGHT)
	elif event.is_action_pressed(&"ui_accept"):
		_activate(_sel)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode - KEY_1
		if k >= 0 and k < 9 and _panel == "event":
			_activate(k)


func _activate(i: int) -> void:
	if i < 0 or i >= _hits.size():
		return
	if _panel == "dead" or _panel == "victory":
		restart_requested.emit()
	elif _panel == "event" and not RunEvents.option_valid(w, w.event.options[i]):
		return
	else:
		chosen.emit(i)


static func _col(v: Variant, a := -1.0) -> Color:
	var c := PixelArt.col(v)
	if a >= 0:
		c.a = a
	return c


func _icon(name: String, color: Variant, cx: float, cy: float) -> void:
	var tex := PixelArt.icon(name, color)
	var s := tex.get_size()
	_c.draw_texture(tex, Vector2(roundi(cx - (s.x - 1) / 2), roundi(cy - (s.y - 1) / 2)))


func _bar(x: float, y: float, wid: float, k: float, color: Color) -> void:
	_c.draw_rect(Rect2(x - 1, y - 1, wid + 2, 5), INK)
	_c.draw_rect(Rect2(x, y, wid, 3), _col("#1a2440"))
	_c.draw_rect(Rect2(x, y, roundi(wid * clampf(k, 0, 1)), 3), color)


func _text(s: String, x: float, y: float, color: Variant, scale := 1, align := 0) -> void:
	PixelArt.text_shadow(_c, s, x, y, color, scale, align)


func _draw() -> void:
	if w == null:
		return
	_hits.clear()
	_draw_hud()
	if fx != null and fx.fade > 0:
		_c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(INK, fx.fade))
	match _panel:
		"event":
			_draw_event()
		"dead", "victory":
			_draw_end()
	if hint_text != "" and _panel == "" and not paused:
		var lines := PixelArt.wrap(PixelArt.plain(hint_text), 300)
		var hh := lines.size() * 10 + 6
		var r := Rect2(VIEW_W / 2 - 160, VIEW_H - 30 - hh, 320, hh)
		_frame(r, _col("#9be7ff"))
		for i in lines.size():
			PixelArt.big_text(_c, lines[i], VIEW_W / 2, r.position.y + 3 + i * 10, CREAM, 1, 1)
	if paused:
		_c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(INK, 0.6))
		PixelArt.big_text(_c, GameData.t("pause.title").to_upper(), VIEW_W / 2, 120, CREAM, 2, 1)
		PixelArt.text_shadow(_c, "ESC", VIEW_W / 2, 150, "#8c95bd", 1, 1)


# ─── HUD (drawHud) ─────────────────────────────────────────────────────

func _draw_hud() -> void:
	if w.mode == "hub":
		# La scena di chi torna: solo le bande e la scritta.
		if scene:
			_c.draw_rect(Rect2(0, 0, VIEW_W, roundi(BAR * bars)), INK)
			_c.draw_rect(Rect2(0, VIEW_H - roundi(BAR * bars), VIEW_W, BAR), INK)
			_draw_banner()
			return
		_text(GameData.t("hud.biome.sagrato"), VIEW_W - 8, 4, CREAM, 1, 2)
		_text("%s %d" % [GameData.t("hud.echi"), echi], 8, 4, "#c4a6ff")
		# Con chi e con cosa si parte varcando il Portale.
		var who := GameData.t("char.corifea.name" if w.character == "corifea" else "unlock.char_%s.name" % w.character)
		_text("%s - %s" % [who.replace("’", "'"), GameData.t(w.weapon.nameKey)], VIEW_W / 2, 4, w.weapon.color, 1, 1)
		_text(GameData.t("hud.hub.pad" if pad else "hud.hub.keys", {"interact": interact_key}), VIEW_W / 2, VIEW_H - 10, "#8c95bd", 1, 1)
		return
	var p := w.player
	var low_hp := p.hp > 0 and p.hp / p.max_hp <= LOW_HP
	if low_hp:
		var k := 0.5 + 0.5 * sin(float(w.tick) / T.beat_ticks * TAU)
		_c.draw_texture(_low_hp_vignette, Vector2.ZERO, Color(1, 1, 1, (0.35 + 0.35 * k) * (0.4 + 0.6 * T.flash_scale)))
	var bw := 92
	_c.draw_rect(Rect2(6, 3, bw + 4, 9), INK)
	_c.draw_rect(Rect2(8, 5, bw, 5), _col("#2a1420"))
	_c.draw_rect(Rect2(8, 5, roundi(bw * clampf(fx.hp_lag / p.max_hp, 0, 1)), 5), Color.WHITE)
	var hpw := roundi(bw * clampf(p.hp / p.max_hp, 0, 1))
	_c.draw_rect(Rect2(8, 5, hpw, 5), _col("#ff2a4a" if low_hp and (w.tick >> 4) % 2 else "#e0566f"))
	_c.draw_rect(Rect2(8, 5, hpw, 1), _col("#ff9db0"))
	_text("%d/%d" % [ceili(p.hp), int(p.max_hp)], bw + 14, 5, "#ff5a7a" if low_hp else CREAM)

	var ready := p.dash_cd <= 0 and p.state != "dash"
	if ready and not _dash_was_ready:
		_dash_flash = 10
	_dash_was_ready = ready
	var dcol := "#6fd6ff" if ready else "#2d5a78"
	_icon("dash", dcol, 9, 16)
	_bar(14, 15, 30, 1.0 if ready else 1.0 - p.dash_cd / maxf(1, w.stats.dashCooldown), _col(dcol))
	if _dash_flash > 0:
		_c.draw_rect(Rect2(13, 14, 32, 5), Color(1, 1, 1, _dash_flash / 10.0))
		_dash_flash -= 1
	var part = GameData.PARTITURA_BY_ID.get(w.partitura) if w.partitura != null else null
	var cost: float = part.cost * w.stats.partituraCost if part != null else 100.0
	var score_ready: bool = part != null and p.fiato >= cost
	var fiato_col := ("#ffffff" if (w.tick >> 3) % 2 else "#9be7ff") if score_ready else "#4a86b0"
	_icon("breath", "#9be7ff" if score_ready else "#4a86b0", 53, 16)
	_bar(58, 15, 30, p.fiato / 100.0, _col(fiato_col))
	if part != null:
		_c.draw_rect(Rect2(58 + roundi(30 * clampf(cost / 100.0, 0, 1)), 14, 1, 5), _col(CREAM))
		_icon("score", part.color, 150, 7)
		_text(GameData.t("hud.partitura.%s" % part.id), 157, 5, part.color if score_ready else "#6b7299")
		if score_ready:
			_text("LB" if pad else partitura_key, 145, 13, "#ffffff", 1, 1)

	if not w.buffs.is_empty():
		var list := []
		var total := 0
		for b in w.buffs:
			var kind: String = {"damage": "crescendo", "unison": "unisono", "voice": "coda"}.get(b.kind, "tremolo")
			var def: Dictionary = GameData.PARTITURA_BY_ID[kind]
			var label := GameData.t("hud.partitura.%s" % kind)
			var beats: float = def.get("buff", {}).get("beats", 4)
			var wid := PixelArt.text_width(label)
			list.append([label, def.color, b.t / (beats * T.beat_ticks), wid])
			total += wid
		var x := VIEW_W / 2.0 - (total + 10 * (list.size() - 1)) / 2.0
		for b in list:
			_text(b[0], x, 30, b[1])
			_c.draw_rect(Rect2(roundi(x), 37, b[3], 1), _col("#1a2440"))
			_c.draw_rect(Rect2(roundi(x), 37, roundi(b[3] * clampf(b[2], 0, 1)), 1), _col(b[1]))
			x += b[3] + 10

	_icon("note", "#ffd27a", 9, 25)
	_text(str(w.notes), 14, 23, "#ffd27a")
	if w.mode == "run":
		_icon("key", "#ffcf5c" if w.keys > 0 else "#6b7299", 9, 36)
		_text(str(w.keys), 14, 33, "#ffcf5c" if w.keys > 0 else "#6b7299")
	var vl := GameData.t("hud.voices")
	_text(vl, 40, 23, "#8c95bd")
	for i in w.voices.size():
		_c.draw_rect(Rect2(42 + vl.length() * 4 + i * 6, 23, 4, 5), _col(Fx.voice_color(i) if w.voices[i].active else "#2a2f4d"))

	var right_y := 12
	if w.mode == "run":
		var n := int(w.map.n)
		var label := "%s  %s %d/%d" % [GameData.t("hud.biome.%s" % w.biome.id), GameData.t("hud.choices"), mini(int(w.map.choices), n), n] if n > 0 else GameData.t("hud.biome.%s" % w.biome.id)
		_text(label, VIEW_W - 8, 4, CREAM, 1, 2)
		# Minimappa: le stanze intorno, come in Isaac. Trasparente quando l'eroe ci passa sotto.
		var mr := Rect2(VIEW_W - 8 - MINI_W, 13, MINI_W, MINI_H)
		var hero := Vector2(p.x, p.y) - cam
		var under := mr.grow(10).has_point(hero)
		draw_map(_c, w, mr, 2, 0.35 if under else 1.0)
		right_y = int(mr.end.y) + 3
	_text("%s %d" % [GameData.t("hud.kills"), w.kills], VIEW_W - 8, right_y, "#8c95bd", 1, 2)
	# Contro un boss, finché manca il Solista, si contano gli Accordi di questo scontro: al primo il numero si spegne.
	var alone := Feats.counting(w)
	_text("%s %d" % [GameData.t("hud.chords"), w.room_chords if alone else w.chords], VIEW_W - 8, right_y + 8,
		"#ffcf5c" if not alone else (CREAM if w.room_chords == 0 else "#5a6080"), 1, 2)
	if w.countdown > 0 and not w.cleared:
		var secs := ceili(w.countdown / 60.0)
		_text("%s %d" % [GameData.t("hud.countdown"), secs], VIEW_W / 2, 18, "#ff5a7a" if secs <= 10 else CREAM, 2, 1)

	var boss := w.boss
	if boss != null and not boss.dead:
		var bwid := 200
		var x0 := VIEW_W / 2 - bwid / 2
		var bdef: Dictionary = GameData.BOSSES[boss.boss.id if boss.boss != null else "organaro"]
		_text(GameData.t(bdef.hudKey), VIEW_W / 2, 2, "#c8d8ff", 1, 1)
		_c.draw_rect(Rect2(x0 - 2, 9, bwid + 4, 6), INK)
		_c.draw_rect(Rect2(x0, 10, bwid, 4), _col("#1a2440"))
		var phase: int = boss.boss.phase if boss.boss != null else 1
		_c.draw_rect(Rect2(x0, 10, roundi(bwid * clampf(boss.hp / boss.max_hp, 0, 1)), 4), _col("#6fd6ff" if phase > 1 else ("#c89aff" if bdef.get("mini", false) else "#7fb0ff")))
		var phases: Array = bdef.phases
		for i in range(1, phases.size()):
			_c.draw_rect(Rect2(roundi(x0 + bwid * phases[i].at), 9, 1, 6), _col(CREAM))

	var beat := (w.tick / T.beat_ticks) % 4
	var ph := float(w.tick % T.beat_ticks) / T.beat_ticks
	var my := VIEW_H - 11
	# Metronomo del battito: in basso al centro, ma nell'angolo in basso a sinistra quando la stanza ha una
	# porta in basso, aperta o murata (mappa esplorabile), per non coprirla.
	var mx := VIEW_W / 2.0 - 18
	# Conta anche le porte murate dei rami scartati (closed), che la vista disegna nel muro.
	if w.mode == "run" and w.node.has("doors"):
		for d in w.node.doors:
			if d.side == "s" and (not d.dead or d.get("closed", false)) and absf(MapGen.door_pos(w.node, d).x - cam.x - VIEW_W / 2.0) < 40:
				mx = 10
	for i in 4:
		var on := i == beat
		var size := 5 + roundi(fx.beat_pulse * 2) if on else 5
		_c.draw_rect(Rect2(roundi(mx + i * 10 - (size - 5) / 2.0), roundi(my - (size - 5) / 2.0), size, size), _col("#ffcf5c" if on else "#2a2f4d"))
	_c.draw_rect(Rect2(mx, my + 7, 35, 1), _col("#4a5488"))
	_c.draw_rect(Rect2(roundi(mx + ph * 34), my + 6, 2, 3), _col("#ffcf5c"))
	if w.stress:
		_text("%s %d/%d" % [GameData.t("hud.stress"), w.enemies.size(), w.projectiles.size()], VIEW_W / 2, 30, "#ff5a7a", 1, 1)
	_draw_banner()


func _draw_banner() -> void:
	if fx.banner_life > 0:
		var k := fx.banner_life / fx.banner_max
		var a := minf(1, minf(k * 3, (1 - k) * 8 + 0.1))
		if w.mode == "hub":
			# Nella banda sotto, col carattere dei dialoghi: quello piccolo non ha gli accenti («è tornato»).
			PixelArt.big_text(_c, fx.banner, VIEW_W / 2, VIEW_H - BAR + 4, Color(fx.banner_color, a), 2, 1)
		else:
			_text(fx.banner, VIEW_W / 2, 52, Color(fx.banner_color, a), 3, 1)


# ─── Pannelli ──────────────────────────────────────────────────────────

func _frame(r: Rect2, border: Color, fill := Color(0.04, 0.05, 0.1, 0.94)) -> void:
	_c.draw_rect(r.grow(1), INK)
	_c.draw_rect(r, fill)
	_c.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), border, false, 1.0)


func _draw_event() -> void:
	var ev: Dictionary = w.event
	_c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(INK, 0.72))
	var x0 := 192.0
	var cw := 238.0
	var text := PixelArt.wrap(PixelArt.plain(GameData.t("event.%s.text" % ev.id)), int(cw))
	# Prima le misure (testo, scelte), poi il riquadro alto quanto serve, centrato in verticale.
	var tail := RegEx.create_from_string("\\s*\\([^)]*\\)\\s*$")
	var rows := []
	var oh := 0.0
	for i in ev.options.size():
		var opt: Dictionary = ev.options[i]
		var ok := RunEvents.option_valid(w, opt)
		var chips := _event_chips(opt)
		var chips_w := 0.0
		for ch in chips:
			chips_w += _chip_width(ch) + 3
		var label := "%d. %s" % [i + 1, tail.sub(PixelArt.plain(GameData.t("event.%s.%s" % [ev.id, opt.id])), "")]
		var lines := PixelArt.wrap(label, int(cw - 14 - chips_w))
		var why := "" if ok else _event_lack(opt)
		var h := lines.size() * 11 + 6 + (10 if why != "" else 0)
		rows.append([opt, ok, chips, lines, why, h])
		oh += h + 4
	var body := maxf(132.0, text.size() * 11 + 8 + oh)
	var ph := 32 + body + 22
	var top := roundf((VIEW_H - ph) / 2)
	_frame(Rect2(40, top, 400, ph), _col("#c4a6ff", 0.6))
	PixelArt.big_text(_c, GameData.t("event.%s.title" % ev.id), VIEW_W / 2, top + 8, "#c4a6ff", 2, 1)
	_draw_event_portrait(ev.id, Rect2(50, top + 32, 132, 132))
	var y := top + 32
	for line in text:
		PixelArt.big_text(_c, line, x0, y, CREAM)
		y += 11
	y += 8
	for i in rows.size():
		var row: Array = rows[i]
		var ok: bool = row[1]
		var chips: Array = row[2]
		var r := Rect2(x0, y, cw, row[5])
		_hits.append(r)
		var sel = i == _sel
		_frame(r, _col("#c4a6ff") if sel and ok else _col("#4a5488"), Color(0.08, 0.07, 0.16, 0.97) if sel else Color(0.04, 0.05, 0.1, 0.94))
		var ly := y + 3
		for line in row[3]:
			PixelArt.big_text(_c, line, r.position.x + 4, ly, CREAM if ok else "#4a5488")
			ly += 11
		if row[4] != "":
			PixelArt.text_shadow(_c, String(row[4]).to_upper(), r.position.x + 12, ly + 1, "#ff6b6b", 1)
		var cx := r.end.x - 4
		for k in range(chips.size() - 1, -1, -1):
			cx -= _chip_width(chips[k])
			_draw_chip(chips[k], cx, y + 4, ok)
			cx -= 3
		y = r.end.y + 4
	PixelArt.text_shadow(_c, "1-%d / CLIC" % ev.options.size(), 116, top + ph - 12, "#4a5488", 1, 1)


## Il ritratto: la scena rifatta in attesa ingrandita 2×, su un fondo di navata; se non c'è, la scena vecchia o un "?".
func _draw_event_portrait(id: String, r: Rect2) -> void:
	_frame(r, _col("#c4a6ff", 0.6), Color("#0d1122"))
	var inner := r.grow(-2)
	_c.draw_rect(Rect2(inner.position.x, inner.end.y - 34, inner.size.x, 34), Color("#1a2036"))
	_c.draw_rect(Rect2(inner.position.x, inner.end.y - 34, inner.size.x, 1), Color("#262e4a"))
	var t := w.tick * 1000.0 / 60.0
	if PixelArt.has_event2(id):
		var info := PixelArt.event2_info(id)
		var foot := inner.end.y - 12
		var ex := inner.position.x + inner.size.x / 2
		_c.draw_set_transform(Vector2(ex, foot), 0, Vector2(2, 2))
		var sh := PackedVector2Array()
		for k in 16:
			var a := k * TAU / 16
			sh.append(Vector2(cos(a) * 22, sin(a) * 3.5))
		_c.draw_colored_polygon(sh, Color(INK, 0.5))
		_c.draw_texture(PixelArt.event2_frame(id, "idle", t), Vector2(-int(info.w) / 2, -int(info.foot)))
		_c.draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	else:
		var old := PixelArt.event_frame(id, w.tick / 8, false)
		if w.event.has("biome"):
			# Frammento di storia: il foglio ritrovato, ingrandito.
			var sheet := PixelArt.category_icon("partitura")
			var ss := sheet.get_size() * 3
			_c.draw_texture_rect(sheet, Rect2((inner.get_center() - ss / 2).round(), ss), false)
		elif old != null:
			var sz := old.get_size() * 2
			_c.draw_texture_rect(old, Rect2(inner.position.x + (inner.size.x - sz.x) / 2, inner.end.y - 10 - sz.y, sz.x, sz.y), false)
		else:
			PixelArt.big_text(_c, "?", inner.position.x + inner.size.x / 2, inner.position.y + 44, "#c8d0ff", 4, 1)


## Le icone di una scelta: prima i costi (rossi), poi gli esiti. Ogni chip è [icona, colore, testo].
func _event_chips(opt: Dictionary) -> Array:
	var out := []
	var cost = opt.get("cost")
	if cost is Dictionary:
		if cost.get("notes"):
			out.append(["notes", "#ff6b6b", "-%d" % int(cost.notes)])
		if cost.get("hp"):
			out.append(["heal", "#ff6b6b", "-%d" % int(cost.hp)])
		if cost.get("relic"):
			out.append(["relic", "#ff6b6b", "-"])
	_outcome_chips(opt.get("outcomes", []), out)
	return out


func _outcome_chips(list: Array, out: Array) -> void:
	for o in list:
		match o.kind:
			"healFrac":
				out.append(["heal", "#7ee08a", "%d%%" % roundi(float(o.frac) * 100)])
			"damage":
				out.append(["heal", "#ff6b6b", "-%d" % int(o.amount)])
			"maxHp":
				out.append(["heart_broken" if o.amount < 0 else "heal", "#ff6b6b" if o.amount < 0 else "#7ee08a", "%+d" % int(o.amount)])
			"notes":
				out.append(["notes", "#ffcf5c", "+%d" % int(o.amount)])
			"relic":
				out.append(["relic", GameData.RELIC_RARITY_COLOR.get(o.get("rarity", "common"), "#c8d0ff"), ""])
			"dissonance":
				out.append(["dissonance", "#b05cff", ""])
			"removeDissonance":
				out.append(["dissonance", "#7ee08a", "-"])
			"partitura":
				out.append(["partitura", "#9be7ff", ""])
			"fight":
				out.append(["fight", "#ff8a3d", ""])
				_outcome_chips(o.get("reward", []), out)
			"gamble":
				out.append(["gamble", CREAM, "%d%%" % roundi(float(o.get("chance", 0.5)) * 100)])
				_outcome_chips(o.get("win", []), out)


func _chip_width(ch: Array) -> float:
	var s: String = ch[2]
	return 8.0 + (PixelArt.text_width(s) + 1 if s != "" else 0)


func _draw_chip(ch: Array, x: float, y: float, ok: bool) -> void:
	var col: Variant = ch[1] if ok else "#4a5488"
	var s: String = ch[2]
	var ix := x
	if s != "":
		PixelArt.text_shadow(_c, s, x, y + 1, col, 1)
		ix += PixelArt.text_width(s) + 1
	_c.draw_texture(PixelArt.icon(ch[0], col), Vector2(ix, y))


## Perché una scelta non si può fare: le stringhe event.lack.*.
func _event_lack(opt: Dictionary) -> String:
	var c: Dictionary = opt.get("cost", {})
	if c.has("notes") and w.notes < c.notes:
		return GameData.t("event.lack.notes", {"n": int(c.notes) - w.notes})
	if c.has("hp") and w.player.hp <= c.hp:
		return GameData.t("event.lack.hp")
	if c.get("relic"):
		return GameData.t("event.lack.relic")
	return ""


func _draw_end() -> void:
	_c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(INK, 0.78))
	var dead := _panel == "dead"
	PixelArt.big_text(_c, GameData.t("summary.dead" if dead else "summary.victory"), VIEW_W / 2, 70, "#ff6b6b" if dead else "#ffcf5c", 3, 1)
	var stats := PixelArt.plain(GameData.t("summary.stats", {"room": int(w.node.layer) + 1, "rooms": w.total_rooms, "time": "%d:%02d" % [w.tick / 3600, (w.tick / 60) % 60], "kills": w.kills, "chords": w.chords, "notes": w.notes}))
	var y := 120.0
	for line in PixelArt.wrap(stats, 420):
		PixelArt.big_text(_c, line, VIEW_W / 2, y, CREAM, 1, 1)
		y += 11
	PixelArt.big_text(_c, PixelArt.plain(GameData.t("summary.seed", {"seed": w.seed_text})), VIEW_W / 2, y + 4, "#8c95bd", 1, 1)
	var r := Rect2(VIEW_W / 2 - 70, 180, 140, 18)
	_hits.append(r)
	_frame(r, _col("#ffcf5c"))
	PixelArt.big_text(_c, GameData.t("menu.newrun"), VIEW_W / 2, 184, "#ffcf5c", 1, 1)


# ─── Mappa esplorabile: minimappa ───────────────────────────────────────

const MINI_W := 60
const MINI_H := 50
## Una cella della minimappa [larghezza, altezza, spazio]: nello spazio passano i corridoi fra le stanze collegate.
const MAP_MINI := [9, 7, 3]
## Le misure per la mappa intera, dalla più grande: si usa la prima che ci sta.
const MAP_FULL := [[19, 15, 4], [13, 11, 4], [11, 9, 4], [9, 7, 4], [9, 7, 3], [7, 5, 2]]


const HIDDEN_OFFER := {"kind": "combat", "reward": "none"}


## Disegna la mappa del bioma in `r`: le celle entro `radius` dalla stanza di adesso (−1: tutta la mappa, centrata).
## Attuale bianca, visitate grigie, viste solo col bordo. Dietro ogni porta ancora da aprire, la cella con l'icona
## del tipo offerto, vuota se è un combattimento normale o se la stanza di adesso non è ancora pulita; le stanze scartate restano sbarrate da una X rossa, con la loro icona.
static func draw_map(c: CanvasItem, w: World, r: Rect2, radius: int, alpha := 1.0) -> void:
	var m := w.map
	c.draw_rect(r, Color(INK, 0.55 * alpha))
	var cur: Dictionary = w.node
	if cur.get("offgrid", false):
		for n in m.nodes:
			if int(n.id) == int(cur.doors[0].to):
				cur = n
	var dims: Array = MAP_MINI
	var focus := Vector2(float(cur.cell[0]) + (float(cur.size[0]) - 1) / 2, float(cur.cell[1]) + (float(cur.size[1]) - 1) / 2)
	if radius < 0:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for n in m.nodes:
			if n.offgrid:
				continue
			lo = Vector2(minf(lo.x, n.cell[0]), minf(lo.y, n.cell[1]))
			hi = Vector2(maxf(hi.x, n.cell[0] + n.size[0] - 1), maxf(hi.y, n.cell[1] + n.size[1] - 1))
			# Anche le stanze ancora da aprire devono starci.
			for d in n.doors:
				if d.get("offer") != null:
					var o := Vector2(MapGen._v(d.cell) + MapGen.DIR[d.side])
					lo = lo.min(o)
					hi = hi.max(o)
		for key in m.ghosts:
			var g: PackedStringArray = String(key).split(",")
			lo = Vector2(minf(lo.x, float(g[0])), minf(lo.y, float(g[1])))
			hi = Vector2(maxf(hi.x, float(g[0])), maxf(hi.y, float(g[1])))
		focus = (lo + hi) / 2
		var span := hi - lo + Vector2.ONE
		for q in MAP_FULL:
			dims = q
			if span.x * (q[0] + q[2]) - q[2] <= r.size.x - 2 and span.y * (q[1] + q[2]) - q[2] <= r.size.y - 2:
				break
	var center := r.get_center()
	var seen := {}
	for n in m.nodes:
		if n.visited:
			for d in n.doors:
				if int(d.to) >= 0:
					seen[int(d.to)] = true
	for n in m.nodes:
		if n.offgrid or not (n.visited or seen.has(int(n.id))):
			continue
		var box := _map_box(center, focus, dims, MapGen._v(n.cell), MapGen._v(n.size))
		if not r.grow(-1).encloses(box) and not r.intersects(box):
			continue
		box = box.intersection(r.grow(-1))
		if box.size.x < 1 or box.size.y < 1:
			continue
		var here := int(n.id) == int(cur.id)
		if here:
			c.draw_rect(box, Color(1, 1, 1, alpha))
		elif n.visited:
			c.draw_rect(box, Color(0.55, 0.58, 0.74, 0.9 * alpha))
		else:
			c.draw_rect(box, Color(0.29, 0.33, 0.53, 0.9 * alpha), false, 1.0)
		var ic := WorldView.node_icon(n)
		if ic[0] != "" and box.size.x >= 7:
			var tex := PixelArt.icon(ic[0], ic[1])
			var ts := tex.get_size()
			var at := box.get_center() - (ts - Vector2.ONE) / 2
			c.draw_texture(tex, Vector2(roundf(at.x), roundf(at.y)), Color(1, 1, 1, alpha))
		if not n.visited:
			continue
		var left := left_behind(w, n)
		if left != "":
			_map_left(c, box, left, ic[0] != "", alpha)
		for d in n.doors:
			# Il corridoio nello spazio fra le due celle: grigio se collegate, d'oro verso una stanza da aprire,
			# spento verso una scartata.
			var t: Vector2i = MapGen._v(d.cell) + MapGen.DIR[d.side]
			var col := Color(1, 0.82, 0.48, alpha)
			if int(d.to) >= 0:
				if m.nodes[int(d.to)].offgrid:
					continue
				col = Color(0.4, 0.43, 0.6, 0.9 * alpha)
			elif d.dead:
				if not m.ghosts.has(MapGen._ck(t)):
					continue
				col = Color(0.29, 0.33, 0.53, 0.5 * alpha)
			# Fra due stanze visitate lo disegna solo la prima, se no si somma la trasparenza.
			if int(d.to) >= 0 and int(d.to) < int(n.id) and m.nodes[int(d.to)].visited:
				continue
			var link := _map_link(_map_box(center, focus, dims, MapGen._v(d.cell)), d.side, dims[2]).intersection(r.grow(-1))
			if link.has_area():
				c.draw_rect(link, col)
			var off = d.get("offer")
			if off != null and not d.dead:
				# In combattimento le porte di qui non dicono dove portano: la cella resta vuota.
				var hidden: bool = here and not DoorSigns.known(w)
				_map_cell(c, r, _map_box(center, focus, dims, t), WorldView.offer_node(HIDDEN_OFFER if hidden else off), false, alpha, not hidden and off.get("locked", false))
	for key in m.ghosts:
		var parts: PackedStringArray = String(key).split(",")
		_map_cell(c, r, _map_box(center, focus, dims, Vector2i(int(parts[0]), int(parts[1]))), WorldView.offer_node({"kind": m.ghosts[key], "reward": "none"}), true, alpha)


## Il rettangolo di una stanza sulla mappa. `dims` = [larghezza, altezza, spazio] di una cella.
static func _map_box(center: Vector2, focus: Vector2, dims: Array, cell: Vector2i, size := Vector2i.ONE) -> Rect2:
	var body := Vector2(dims[0], dims[1])
	var gap := Vector2.ONE * float(dims[2])
	var pitch := body + gap
	return Rect2((center + (Vector2(cell) - focus) * pitch - body / 2).round(), Vector2(size) * pitch - gap)


## Il corridoio che esce dalla cella `box` dal lato `side`, lungo quanto lo spazio fra le celle.
static func _map_link(box: Rect2, side: String, gap: int) -> Rect2:
	var mid := (box.get_center() - Vector2(1.5, 1.5)).round()
	match side:
		"n": return Rect2(mid.x, box.position.y - gap, 3, gap)
		"s": return Rect2(mid.x, box.end.y, 3, gap)
		"w": return Rect2(box.position.x - gap, mid.y, gap, 3)
	return Rect2(box.end.x, mid.y, gap, 3)


## Cosa è rimasto da raccogliere in una stanza già visitata (o nella sua stanza segreta), dal più prezioso: "relic",
## "score", "key", "heal", "notes"; "" se niente. Vale anche per i banchi non comprati (non per il cambio merce).
## La stanza in cui si è non conta: quello che c'è si vede.
static func left_behind(w: World, n: Dictionary) -> String:
	var found := {}
	var rooms := [n]
	if int(n.get("secretId", -1)) >= 0:
		rooms.append(w.map.nodes[int(n.secretId)])
	if n.has("hiddenId"):
		rooms.append(w.map.nodes[int(n.hiddenId)])
	for q in rooms:
		if int(q.id) == int(w.node.id) or q.get("state") == null:
			continue
		for pk in q.state.pickups:
			if not pk.dead:
				var kind: String = pk.kind
				found["notes" if kind in ["note", "pile"] else kind] = true
		for ped in q.state.pedestals:
			if not ped.sold and (ped.kind in ["heal", "key"] or ped.relic != null):
				found[ped.kind if ped.kind in ["heal", "key"] else "relic"] = true
	for k in ["relic", "score", "key", "heal", "notes"]:
		if found.has(k):
			return k
	# Un tipo di oggetto nuovo si segnala comunque.
	return "" if found.is_empty() else "relic"


## Il segno di un oggetto lasciato: la sua icona nella cella; dove c'è già l'icona della stanza, o la
## cella è tagliata dal bordo della minimappa, un bollino nell'angolo.
static func _map_left(c: CanvasItem, box: Rect2, kind: String, badge: bool, alpha: float) -> void:
	var col: String = {"relic": "#ffcf5c", "score": "#9be7ff", "heal": "#ff6b81", "notes": "#ffd27a", "key": "#ffcf5c"}[kind]
	if badge or box.size.x < 7 or box.size.y < 7:
		var b := Rect2(box.end.x - 3, box.position.y - 1, 4, 4)
		c.draw_rect(b, Color(INK, alpha))
		c.draw_rect(b.grow(-1), Color(Color(col), alpha))
		return
	# La chiave intera è più alta della cella: sulla mappa ne sta una piccola.
	if kind == "key":
		kind = "key_small"
	var tex := PixelArt.icon(kind, col)
	var at := box.get_center() - (tex.get_size() - Vector2.ONE) / 2
	var dark := PixelArt.icon(kind, "#05070f")
	c.draw_texture(dark, Vector2(roundf(at.x) + 1, roundf(at.y)), Color(1, 1, 1, alpha))
	c.draw_texture(tex, Vector2(roundf(at.x), roundf(at.y)), Color(1, 1, 1, alpha))


## Una cella di stanza non ancora nata sulla mappa: l'offerta di una porta, o (`crossed`) una stanza scartata.
static func _map_cell(c: CanvasItem, r: Rect2, box: Rect2, n: Dictionary, crossed: bool, alpha: float, locked := false) -> void:
	if not r.grow(-1).encloses(box):
		return
	# Chiusa a chiave: bordo d'oro.
	c.draw_rect(box, Color(Color("#ffb52e"), alpha) if locked else Color(0.29, 0.33, 0.53, (0.5 if crossed else 0.9) * alpha), false, 1.0)
	var ic := WorldView.node_icon(n)
	if ic[0] != "":
		var tex := PixelArt.icon(ic[0], ic[1])
		var ts := tex.get_size()
		var at := box.get_center() - (ts - Vector2.ONE) / 2
		c.draw_texture(tex, Vector2(roundf(at.x), roundf(at.y)), Color(1, 1, 1, (0.45 if crossed else 1.0) * alpha))
	if crossed:
		var red := Color(0.85, 0.22, 0.26, alpha)
		c.draw_line(box.position, box.end - Vector2.ONE, red, 1.0)
		c.draw_line(Vector2(box.end.x - 1, box.position.y), Vector2(box.position.x, box.end.y - 1), red, 1.0)
