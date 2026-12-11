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
## Pannello aperto: "", "choice", "event", "dead", "victory"; con le aree cliccabili e la voce evidenziata.
var _panel := ""
var _hits: Array[Rect2] = []
var _sel := 0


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
	if w.phase == "choice" and w.choice != null:
		kind = "choice"
	elif w.phase == "event" and w.event != null:
		kind = "event"
	elif w.phase == "dead" and w.over_ticks > 40 and end_panels:
		kind = "dead"
	elif w.phase == "victory" and end_panels:
		kind = "victory"
	if kind != _panel:
		_panel = kind
		_sel = 0
	_c.queue_redraw()


func _input(event: InputEvent) -> void:
	if _panel == "" or paused:
		return
	if event is InputEventMouseMotion:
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
		_sel = maxi(0, _sel - 1)
	elif event.is_action_pressed(&"ui_right") or event.is_action_pressed(&"ui_down"):
		_sel = mini(maxi(0, _hits.size() - 1), _sel + 1)
	elif event.is_action_pressed(&"ui_accept"):
		_activate(_sel)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo:
		var k: int = event.physical_keycode - KEY_1
		if k >= 0 and k < 9 and (_panel == "choice" or _panel == "event"):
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
		"choice":
			_draw_choice()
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
		_text(GameData.t("hud.biome.sagrato"), VIEW_W - 8, 4, CREAM, 1, 2)
		_text("%s %d" % [GameData.t("hud.echi"), echi], 8, 4, "#c4a6ff")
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
	var vl := GameData.t("hud.voices")
	_text(vl, 40, 23, "#8c95bd")
	for i in w.voices.size():
		_c.draw_rect(Rect2(42 + vl.length() * 4 + i * 6, 23, 4, 5), _col(Fx.voice_color(i) if w.voices[i].active else "#2a2f4d"))

	# Inventario compatto: doni e reliquie, trasparente quando la Corifea ci passa sotto.
	var per_row := 12
	var step := 14
	var inv_y := 31
	var near := p.x < 4 + per_row * step + 12 and p.y < inv_y + 2 * step + 18
	var mod := Color(1, 1, 1, 0.3 if near else 1.0)
	var boon_ids := []
	var levels := []
	for b in w.boons:
		boon_ids.append(b.id)
		levels.append(b.level)
	_inv_row(boon_ids, "boon", inv_y, levels, mod, per_row, step)
	_inv_row(w.relics, "relic", inv_y + step if not w.boons.is_empty() else inv_y, [], mod, per_row, step)

	if w.mode == "run":
		_text("%s  %s %d/%d" % [GameData.t("hud.biome.%s" % w.biome.id), GameData.t("hud.room"), int(w.node.layer) + 1, w.total_rooms], VIEW_W - 8, 4, CREAM, 1, 2)
	_text("%s %d" % [GameData.t("hud.kills"), w.kills], VIEW_W - 8, 12, "#8c95bd", 1, 2)
	_text("%s %d" % [GameData.t("hud.chords"), w.chords], VIEW_W - 8, 20, "#ffcf5c", 1, 2)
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
	for i in 4:
		var on := i == beat
		var size := 5 + roundi(fx.beat_pulse * 2) if on else 5
		_c.draw_rect(Rect2(roundi(VIEW_W / 2.0 - 18 + i * 10 - (size - 5) / 2.0), roundi(my - (size - 5) / 2.0), size, size), _col("#ffcf5c" if on else "#2a2f4d"))
	_c.draw_rect(Rect2(VIEW_W / 2 - 18, my + 7, 35, 1), _col("#4a5488"))
	_c.draw_rect(Rect2(roundi(VIEW_W / 2.0 - 18 + ph * 34), my + 6, 2, 3), _col("#ffcf5c"))
	if w.stress:
		_text("%s %d/%d" % [GameData.t("hud.stress"), w.enemies.size(), w.projectiles.size()], VIEW_W / 2, 30, "#ff5a7a", 1, 1)
	if fx.banner_life > 0:
		var k := fx.banner_life / fx.banner_max
		var a := minf(1, minf(k * 3, (1 - k) * 8 + 0.1))
		_text(fx.banner, VIEW_W / 2, 52, Color(fx.banner_color, a), 3, 1)


func _inv_row(ids: Array, kind: String, y: int, levels: Array, mod: Color, per_row: int, step: int) -> void:
	var fits := per_row - 1 if ids.size() > per_row else ids.size()
	for i in fits:
		var gx := 4 + i * step
		_c.draw_texture(PixelArt.item_icon(kind, ids[i]), Vector2(gx, y), mod)
		var lv: int = levels[i] if i < levels.size() else 1
		for l in range(1, lv):
			_c.draw_rect(Rect2(gx + 12, y + 13 - l * 2, 2, 1), Color(1, 1, 1, mod.a))
	if fits < ids.size():
		_text("+%d" % (ids.size() - fits), 4 + fits * step + 1, y + 4, Color(_col(CREAM), mod.a))


# ─── Pannelli ──────────────────────────────────────────────────────────

func _frame(r: Rect2, border: Color, fill := Color(0.04, 0.05, 0.1, 0.94)) -> void:
	_c.draw_rect(r.grow(1), INK)
	_c.draw_rect(r, fill)
	_c.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2.ONE), border, false, 1.0)


static func boon_desc(opt: Dictionary) -> String:
	var def: Dictionary = GameData.BOON_BY_ID[opt.id]
	var power := GameData.boon_power("rare" if opt.rarity == "duo" else opt.rarity, int(opt.level))
	var params := {}
	for k in def.get("show", {}):
		var v: float = def.show[k] * power
		params[k] = str(int(round(v))) if absf(v - round(v)) < 0.05 or v >= 10 else "%.1f" % v
	return PixelArt.plain(GameData.t("boon.%s.desc" % opt.id, params))


func _draw_choice() -> void:
	var ch: Dictionary = w.choice
	_c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(INK, 0.72))
	var tcol: String = GameData.TIMBRO_COLOR.get(ch.timbro, CREAM)
	PixelArt.big_text(_c, GameData.t("choice.title.%s" % ch.timbro), VIEW_W / 2, 26, tcol, 2, 1)
	var n: int = ch.options.size()
	var cw := 140
	var gap := 10
	var x0 := VIEW_W / 2 - (n * cw + (n - 1) * gap) / 2
	for i in n:
		var opt: Dictionary = ch.options[i]
		var r := Rect2(x0 + i * (cw + gap), 60, cw, 150)
		_hits.append(r)
		var rc := _col(GameData.BOON_RARITY_COLOR.get(opt.rarity, "#c8d0ff"))
		var sel := i == _sel
		_frame(r, rc if sel else Color(rc, 0.45), Color(0.07, 0.07, 0.15, 0.97) if sel else Color(0.04, 0.05, 0.1, 0.94))
		if sel:
			_c.draw_rect(Rect2(r.position.x, r.position.y - 3, r.size.x, 2), rc)
		PixelArt.text_shadow(_c, str(i + 1), r.position.x + 5, r.position.y + 4, "#8c95bd")
		var icon := PixelArt.item_icon("boon", opt.id)
		_c.draw_texture_rect(icon, Rect2(r.position.x + cw / 2 - 16, r.position.y + 8, 32, 32), false)
		var y := r.position.y + 46
		for line in PixelArt.wrap(GameData.t("boon.%s.name" % opt.id), cw - 12):
			PixelArt.big_text(_c, line, r.position.x + cw / 2, y, rc, 1, 1)
			y += 11
		var tag := GameData.t("rarity.%s" % opt.rarity)
		if opt.level > 1:
			tag += "  Lv %d" % opt.level
		PixelArt.big_text(_c, tag, r.position.x + cw / 2, y, "#8c95bd", 1, 1)
		y += 13
		if opt.get("replaces") != null:
			PixelArt.big_text(_c, "> " + GameData.t("boon.%s.name" % opt.replaces), r.position.x + cw / 2, y, "#ffab6b", 1, 1)
			y += 13
		for line in PixelArt.wrap(boon_desc(opt), cw - 12):
			if y > r.end.y - 12:
				break
			PixelArt.big_text(_c, line, r.position.x + 6, y, CREAM)
			y += 11
	PixelArt.text_shadow(_c, "1-3 / CLIC", VIEW_W / 2, 240, "#4a5488", 1, 1)


func _draw_event() -> void:
	var ev: Dictionary = w.event
	_c.draw_rect(Rect2(0, 0, VIEW_W, VIEW_H), Color(INK, 0.72))
	var panel := Rect2(40, 24, 400, 222)
	_frame(panel, _col("#c4a6ff", 0.6))
	PixelArt.big_text(_c, GameData.t("event.%s.title" % ev.id), VIEW_W / 2, 32, "#c4a6ff", 2, 1)
	var y := 60.0
	for line in PixelArt.wrap(PixelArt.plain(GameData.t("event.%s.text" % ev.id)), 380):
		PixelArt.big_text(_c, line, VIEW_W / 2, y, CREAM, 1, 1)
		y += 11
	y = maxf(y + 8, 130)
	for i in ev.options.size():
		var opt: Dictionary = ev.options[i]
		var label := "%d. %s" % [i + 1, PixelArt.plain(GameData.t("event.%s.%s" % [ev.id, opt.id]))]
		var cost = opt.get("cost")
		if cost is Dictionary and not cost.is_empty():
			var parts := []
			if cost.get("notes"):
				parts.append(GameData.t("event.cost.notes", {"n": int(cost.notes)}))
			if cost.get("hp"):
				parts.append(GameData.t("event.cost.hp", {"n": int(cost.hp)}))
			if cost.get("relic"):
				parts.append(GameData.t("event.cost.relic"))
			label += "  (" + ", ".join(parts) + ")"
		var lines := PixelArt.wrap(label, 372)
		var r := Rect2(50, y, 380, lines.size() * 11 + 6)
		_hits.append(r)
		var ok := RunEvents.option_valid(w, opt)
		var sel = i == _sel
		_frame(r, _col("#c4a6ff") if sel and ok else _col("#4a5488"), Color(0.08, 0.07, 0.16, 0.97) if sel else Color(0.04, 0.05, 0.1, 0.94))
		var ly := y + 3
		for line in lines:
			PixelArt.big_text(_c, line, r.position.x + 4, ly, CREAM if ok else "#4a5488")
			ly += 11
		y = r.end.y + 4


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
