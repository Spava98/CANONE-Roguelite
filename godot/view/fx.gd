class_name Fx
extends RefCounted
## Solo presentazione: particelle, numeri, anelli, scossa, lampi, rallentatore, cartelli, effetti sonori e musica
## (porting di fx.ts). Senza `audio` (test, strumenti) resta muto.
## Consuma gli eventi della simulazione e non la influenza mai (usa un RNG suo).

const VOICE_COLORS := ["#6fd6ff", "#ff9de0", "#9dff9a", "#ffd27a", "#c4a6ff"]
const PLAYER_SPARK := "#fff3c4"
const MAX_PARTICLES := 2500
const MAX_NUMBERS := 48
const MAX_RINGS := 60

## Particelle: {x, y, vx, vy, life, max, size, color, add, drag}.
var parts: Array = []
var numbers: Array = []
var rings: Array = []
var arcs: Array = []
var beams: Array = []
var ghosts: Array = []
var bolts: Array = []
var pulses: Array = []
var trauma := 0.0
var slowmo := 0.0
var beat_pulse := 0.0
var flash_a := 0.0
var flash_color := Color.WHITE
var fade := 0.0
var banner := ""
var banner_color := Color("#f1e6c0")
var banner_life := 0.0
var banner_max := 1.0
var hp_lag := float(T.player_max_hp)
var _rng := Rng.new(0xc0ffee)
## AudioEngine e musica adattiva; null: niente suoni.
var audio: AudioEngine = null
var music: Music = null
## Campane per frame: con tante Voci se ne sentono al massimo tre.
var _bell_sounds := 0


func rand() -> float:
	return _rng.next()


static func voice_color(i: int) -> String:
	return VOICE_COLORS[i % VOICE_COLORS.size()]


func _trauma(v: float) -> void:
	trauma = minf(1.0, trauma + v * T.shake_scale)


func _flash(color: Variant, a: float) -> void:
	flash_color = PixelArt.col(color)
	flash_a = maxf(flash_a, a * T.flash_scale)


func _spawn(x: float, y: float, vx: float, vy: float, life: float, size: int, color: Variant, add: bool, drag: float) -> void:
	if parts.size() >= MAX_PARTICLES:
		return
	parts.append({"x": x, "y": y, "vx": vx, "vy": vy, "life": life, "max": life, "size": size, "color": PixelArt.col(color), "add": add, "drag": drag})


## Raffica di particelle; con `spread` < PI escono in un cono attorno a (dx, dy).
func _burst(x: float, y: float, n: int, s0: float, s1: float, life: float, color: Variant, add: bool, dx := 0.0, dy := 0.0, spread := PI) -> void:
	var base := 0.0 if dx == 0 and dy == 0 else atan2(dy, dx)
	for i in n:
		var a := base + (rand() * 2 - 1) * spread
		var s := s0 + rand() * (s1 - s0)
		_spawn(x, y, cos(a) * s, sin(a) * s, life * (0.5 + rand() * 0.7), 2 if rand() < 0.3 else 1, color, add, 4)


func _banner(text: String, life: float, color: Variant = "#f1e6c0") -> void:
	banner = text
	banner_color = PixelArt.col(color)
	banner_life = life
	banner_max = life


func _popup(x: float, y: float, text: String, color: Variant, life := 0.8) -> void:
	numbers.append({"x": x, "y": y, "life": life, "max": life, "text": text, "color": PixelArt.col(color), "scale": 1})


func _ring(x: float, y: float, r0: float, r1: float, life: float, color: Variant) -> void:
	rings.append({"x": x, "y": y, "r0": r0, "r1": r1, "life": life, "max": life, "color": PixelArt.col(color)})


func clear_all() -> void:
	parts.clear()
	numbers.clear()
	rings.clear()
	arcs.clear()
	beams.clear()
	ghosts.clear()
	bolts.clear()
	pulses.clear()


static func _t(key: String, params := {}) -> String:
	return GameData.t(key, params)


## Da chiamare dopo ogni tick di simulazione, prima di svuotare w.events.
func consume(w: World) -> void:
	var active_voices := 0
	if audio != null:
		for v in w.voices:
			if v.active:
				active_voices += 1
	for ev in w.events:
		if audio != null:
			_sound(w, ev, active_voices)
		match ev.type:
			"beat":
				if not ev.get("half", false):
					beat_pulse = 1.0
			"swing":
				var mine: bool = ev.voice < 0
				arcs.append({"x": ev.x, "y": ev.y, "ang": atan2(ev.dy, ev.dx), "range": ev.range, "arc": ev.arc, "life": 0.14, "max": 0.14,
					"color": PixelArt.col("#fff6d8" if mine else voice_color(ev.voice))})
			"parryStart":
				_ring(ev.x, ev.y - 3, 14, 8, 0.15, "#ffffff")
			"parry":
				_flash("#ffffff", 0.35)
				_trauma(0.4)
				_ring(ev.x, ev.y - 3, 6, 40, 0.3, "#ffffff")
				_burst(ev.x, ev.y - 3, 24, 60, 240, 0.4, "#ffffff", true)
				_popup(ev.x, ev.y - 22, _t("banner.parry"), "#ffffff", 0.8)
			"fire":
				var mine: bool = ev.voice < 0
				var c: String = "#d8ffd0" if mine else voice_color(ev.voice)
				_burst(ev.x + ev.dx * 8, ev.y - 3 + ev.dy * 8, 4 + roundi(ev.charge * 8), 30, 120, 0.25, c, true, ev.dx, ev.dy, 0.4)
				if mine and ev.charge >= 0.95:
					_trauma(0.12)
			"detonate":
				if ev.count > 0:
					_trauma(0.2 + ev.count * 0.05)
			"bellPlace":
				_ring(ev.x, ev.y, 2, 12, 0.2, "#ffd27a")
			"bellRing":
				var mine: bool = ev.voice < 0
				_ring(ev.x, ev.y, 3, ev.r, 0.22, "#ffd27a" if mine else voice_color(ev.voice))
				_trauma(0.06 if mine else 0.02)
			"pulse":
				var mine: bool = ev.voice < 0
				var c: String = ("#ffffff" if ev.streak >= 4 else "#6fd6ff") if mine else voice_color(ev.voice)
				pulses.append({"x": ev.x, "y": ev.y, "dx": ev.dx, "dy": ev.dy, "len": ev.len, "life": 0.18, "max": 0.18, "color": PixelArt.col(c), "width": 1 + ev.streak})
				if mine:
					_trauma(0.05 * ev.streak)
			"battuta":
				_ring(ev.x, ev.y, 4, ev.r, 0.25, "#6fd6ff" if ev.voice < 0 else voice_color(ev.voice))
				_burst(ev.x, ev.y, 16, 60, 200, 0.3, "#bff4ff", true)
				_trauma(0.35 if ev.voice < 0 else 0.1)
			"hit":
				if ev.kind == "status":
					numbers.append({"x": ev.x + rand() * 8 - 4, "y": ev.y - 8, "life": 0.45, "max": 0.45, "text": str(int(ev.damage)), "color": PixelArt.col("#ffab6b"), "scale": 1})
					_burst(ev.x, ev.y - 3, 2, 10, 40, 0.3, "#ff8a3d", true, 0, -1, 0.6)
					continue
				var mine: bool = ev.voice < 0
				var direct: bool = ev.kind == "weapon" or ev.kind == "dash"
				var heavy: bool = ev.get("heavy", false)
				var crit: bool = ev.get("crit", false)
				var color: String = PLAYER_SPARK if mine else voice_color(ev.voice)
				_burst(ev.x, ev.y, 12 if heavy else (7 if direct else 4), 50, 240 if heavy else 170, 0.28, color, true, ev.dx, ev.dy, 0.7)
				var num: String = "#ff6b6b" if crit else ("#ffcf5c" if ev.kind == "chord" else (color if not mine else ("#ffcf5c" if heavy else ("#ffffff" if direct else "#c8d0ff"))))
				numbers.append({"x": ev.x + rand() * 8 - 4, "y": ev.y - 10, "life": 0.6, "max": 0.6, "text": str(int(ev.damage)), "color": PixelArt.col(num), "scale": 2 if (heavy and mine) or crit else 1})
				if crit:
					_popup(ev.x, ev.y - 22, _t("banner.crit"), "#ff6b6b", 0.6)
				if ev.get("onBeat", false):
					_popup(ev.x, ev.y - 22, _t("banner.onbeat"), "#9dff9a", 0.6)
				_trauma((0.34 if heavy else (0.15 if direct else 0.06)) * (1.0 if mine else 0.4))
			"chord":
				_ring(ev.x, ev.y, 4, ev.r + 10, 0.32, "#ffcf5c")
				_ring(ev.x, ev.y, 2, ev.r * 0.6, 0.22, "#ffffff")
				_burst(ev.x, ev.y, 28, 60, 260, 0.45, "#ffcf5c", true)
				_trauma(0.5)
				_flash("#ffe9a8", 0.16)
				_popup(ev.x, ev.y - 20, _t("banner.chord"), "#ffcf5c", 0.9)
			"dash":
				var mine: bool = ev.voice < 0
				_burst(ev.x, ev.y + 3, 7, 20, 90, 0.3, "#9fb0e0" if mine else voice_color(ev.voice), false, -ev.dx, -ev.dy, 0.6)
			"hurt":
				_trauma(0.7)
				_flash("#ff3050", 0.3)
				_burst(ev.x, ev.y, 16, 60, 220, 0.4, "#ff5a7a", true)
				numbers.append({"x": ev.x, "y": ev.y - 14, "life": 0.8, "max": 0.8, "text": "-%d" % int(ev.damage), "color": PixelArt.col("#ff5a7a"), "scale": 1})
			"death":
				slowmo = 1.3
				_trauma(1)
				_burst(ev.x, ev.y, 50, 40, 300, 0.9, "#f1e6c0", true)
			"enemyDie":
				if ev.get("boss", false):
					slowmo = 1.6
					_trauma(1)
					_flash("#ffffff", 0.6)
					_burst(ev.x, ev.y, 120, 40, 360, 1.2, ev.color, true)
					_burst(ev.x, ev.y, 60, 20, 200, 1.4, "#ffcf5c", true)
					for i in 4:
						_ring(ev.x, ev.y, 10 + i * 10, 80 + i * 40, 0.5 + i * 0.15, "#ffcf5c" if i % 2 else "#7fb0ff")
					continue
				_burst(ev.x, ev.y, roundi(10 + ev.r * 1.6), 40, 200 + ev.r * 8, 0.4, ev.color, true)
				_burst(ev.x, ev.y, 5, 20, 80, 0.5, "#ffffff", false)
				_ring(ev.x, ev.y, ev.r, ev.r * 3 + 6, 0.2, ev.color)
				_trauma(0.1 + ev.r * 0.02)
			"slam":
				_ring(ev.x, ev.y, 6, ev.r + 4, 0.26, "#ffb347")
				_burst(ev.x, ev.y, 20, 40, 200, 0.4, "#d8b27a", false)
				_trauma(0.45)
			"shield":
				beams.append({"x1": ev.x, "y1": ev.y, "x2": ev.tx, "y2": ev.ty, "life": 0.3, "max": 0.3, "color": PixelArt.col("#7ff0de")})
			"spawn":
				_ring(ev.x, ev.y, 12, 2, 0.18, "#c8d0ff")
			"projHit":
				var refl: bool = ev.get("reflect", false)
				var defl: bool = ev.get("deflect", false)
				_burst(ev.x, ev.y, 6 if defl else 3, 30, 120, 0.2, "#ffcf5c" if refl else ("#ffffff" if defl else "#ff5a7a"), true)
			"status":
				_burst(ev.x, ev.y - 4, 3, 20, 60, 0.25, GameData.STATUSES[ev.status].color, true, 0, -1, 1)
			"partitura":
				var pc: String = GameData.PARTITURA_BY_ID.get(ev.id, {}).get("color", "#ffffff")
				_flash(pc, 0.35)
				_banner(_t("hud.partitura.%s" % ev.id), 1.2, pc)
				for i in 3:
					_ring(ev.x, ev.y, 6, 40 + i * 20, 0.3 + i * 0.1, pc)
				_trauma(0.3)
			"secretOpen":
				_ring(ev.x, ev.y, 4, 40, 0.4, "#ffcf5c")
				_burst(ev.x, ev.y, 30, 30, 160, 0.6, "#d8c38a", false)
				_banner(_t("banner.secret"), 1.4, "#ffcf5c")
				_trauma(0.5)
			"fusion":
				_flash("#ffffff", 0.3)
				_banner(_t("toast.fusion").to_upper(), 1.4, "#ffffff")
			"reaction":
				_popup(ev.x, ev.y - 26, _t("banner.reaction.%s" % ev.id), ev.color, 0.9)
				_ring(ev.x, ev.y, 4, 30, 0.3, ev.color)
				_burst(ev.x, ev.y, 18, 40, 180, 0.4, ev.color, true)
				_trauma(0.2)
			"lightning":
				bolts.append({"pts": (ev.pts as Array).duplicate(), "life": 0.2, "max": 0.2})
				var pts: Array = ev.pts
				for i in range(2, pts.size(), 2):
					_burst(pts[i], pts[i + 1], 6, 30, 140, 0.25, "#fff27a", true)
				_trauma(0.14)
				_flash("#fff6c0", 0.06)
			"explode":
				_ring(ev.x, ev.y, 3, ev.r, 0.24, "#ffcf5c")
				_burst(ev.x, ev.y, 18, 40, 200, 0.4, "#ffb347", true)
				_trauma(0.25)
			"pickup":
				match ev.kind:
					"relic":
						_burst(ev.x, ev.y, 30, 40, 180, 0.6, "#ffcf5c", true)
						_ring(ev.x, ev.y, 4, 40, 0.4, "#ffcf5c")
					"pile":
						_burst(ev.x, ev.y, 20, 30, 140, 0.5, "#ffd27a", true)
						_popup(ev.x, ev.y - 12, "+%d" % int(ev.value), "#ffd27a")
					"score":
						_burst(ev.x, ev.y, 24, 40, 160, 0.5, "#9be7ff", true)
					"key":
						_burst(ev.x, ev.y, 18, 30, 140, 0.5, "#ffcf5c", true)
						_popup(ev.x, ev.y - 16, _t("popup.key"), "#ffcf5c")
			"heal":
				_burst(ev.x, ev.y, 16, 20, 90, 0.6, "#9dff9a", true, 0, -1, 1.2)
				_popup(ev.x, ev.y - 16, "+%d" % int(ev.amount), "#9dff9a")
			"roomEnter":
				clear_all()
				fade = 1.0
				if ev.kind == "shop":
					_banner(_t("banner.shop"), 1.4, "#ffd27a")
				elif ev.kind == "fountain":
					_banner(_t("banner.fountain"), 1.4, "#6fd6ff")
				elif (ev.kind == "boss" or ev.kind == "miniboss") and w.boss != null and w.boss.boss != null:
					_banner(_t(GameData.BOSSES[w.boss.boss.id].hudKey), 2.2, "#7fb0ff" if ev.kind == "boss" else "#c89aff")
			"roomClear":
				slowmo = T.slowmo_seconds
				_banner(_t("banner.clear"), 1.2)
			"formGain":
				# Tre oggetti dello stesso Timbro: la Forma, col suo nome a tutto schermo.
				var tc: String = GameData.TIMBRO_COLOR[ev.timbro]
				_flash(tc, 0.18)
				_burst(ev.x, ev.y, 48, 50, 200, 0.9, tc, true)
				_ring(ev.x, ev.y, 6, 70, 0.6, tc)
				_banner(_t("form.gain", {"name": _t("form.%s.name" % ev.timbro)}), 2.0, tc)
			"buy":
				_burst(ev.x, ev.y, 16, 30, 140, 0.5, "#ffd27a", true)
			"denied":
				_popup(ev.x, ev.y - 22, _t("banner.denied"), "#ff6b6b")
			"doorLocked":
				# Scritta un passo dentro la stanza, così non esce dallo schermo.
				var inw := World.door_inward(ev.side)
				_popup(ev.x + inw.x * 44, ev.y + inw.y * 22 - (10 if inw.y == 0 else 0), _t("popup.locked"), "#ff6b6b")
				_burst(ev.x, ev.y, 6, 20, 70, 0.25, "#ffd27a", false)
				_trauma(0.12)
			"fountain":
				_burst(ev.x, ev.y, 40, 30, 160, 0.8, "#6fd6ff", true, 0, -1, 0.8)
			"hazardHit":
				var hk: String = ev.kind
				_ring(ev.x, ev.y, 2, ev.r + 6, 0.25, "#7fd6b0" if hk == "emerge" else ("#c9b37a" if hk == "pipe" else "#ffb347"))
				_burst(ev.x, ev.y, 14, 40, 190, 0.4, "#bff4ff" if hk == "emerge" else "#d8c38a", false, 0, -1, 1.2)
				_trauma(0.22 if hk == "pipe" else 0.3)
			"waveGo":
				_trauma(0.2)
			"submerge", "emerge":
				_burst(ev.x, ev.y, 12, 20, 110, 0.4, "#bff4ff", true, 0, -1, 1)
			"summon":
				_ring(ev.x, ev.y, 4, 26, 0.3, "#9a6fd0")
			"bossPhase":
				slowmo = 1.1
				_flash("#6fd6ff", 0.5)
				_trauma(1)
				if ev.get("banner") != null:
					_banner(_t(ev.banner), 2.2, "#6fd6ff")
				for i in 3:
					_ring(ev.x, ev.y, 10, 120 + i * 60, 0.6 + i * 0.2, "#6fd6ff")
			"organ":
				_ring(ev.x, ev.y - 10, 4, 18, 0.25, "#fff0a0" if ev.get("tuned", false) else "#ffb85c")
			"steal":
				_popup(ev.x, ev.y - 16, _t("banner.steal"), "#b090ff", 0.9)
				_ring(ev.x, ev.y, 18, 4, 0.3, "#b090ff")
			"voiceFree":
				_popup(ev.x, ev.y - 16, _t("banner.free"), "#f1e6c0", 0.9)
				_ring(ev.x, ev.y, 4, 26, 0.35, "#f1e6c0")
			"toll":
				_trauma(0.25)
			"pitOpen":
				_trauma(0.3)
				_burst(ev.x, ev.y, 14, 20, 90, 0.5, "#4a4440", false)
			"countdown":
				if ev.get("win", false):
					_banner(_t("banner.countdownWin"), 1.4, "#ffcf5c")
				else:
					_banner(_t("banner.countdownLost"), 1.6, "#ff5a7a")
			"tune":
				_popup(ev.x, ev.y - 30, _t("banner.tune"), "#fff0a0", 0.8)
				_ring(ev.x, ev.y - 10, 20, 6, 0.3, "#fff0a0")
			"biome":
				_banner(_t("hud.biome.%s" % ev.biome), 2.2, "#f1e6c0")
			"victory":
				_banner(_t("banner.victory"), 3, "#ffcf5c")
			"charged":
				_ring(ev.x, ev.y, 16, 4, 0.25, "#ffffff")

	# Scie dello scatto: una sagoma per tick, per il giocatore e per ogni Voce.
	var p := w.player
	if p.state == "dash":
		ghosts.append({"x": p.x, "y": p.y, "face": p.face, "life": 0.22, "max": 0.22, "color": PixelArt.col("#ffab6b" if w.dash_strike != null else "#f1e6c0")})
	for i in w.voices.size():
		var v = w.voices[i]
		if v.active and v.dashing:
			ghosts.append({"x": v.x, "y": v.y, "face": v.face, "life": 0.18, "max": 0.18, "color": PixelArt.col(voice_color(i))})


## Effetti sonori e musica di un evento (gli stessi di fx.ts).
func _sound(w: World, ev: Dictionary, active_voices: int) -> void:
	var a := audio
	var mine: bool = ev.get("voice", -1) < 0
	match ev.type:
		"beat":
			if music != null:
				music.set_context(w.biome.id, (w.boss.boss.phase if w.boss.boss != null else 1) if w.boss != null and not w.boss.dead else 0)
				music.on_beat(int(ev.n), ev.half, active_voices, 2 if w.boss != null else (0 if w.cleared else 1))
		"swing":
			a.play("swingHeavy" if ev.get("heavy", false) else "swing", 1.0 if mine else 1.3, 1.0 if mine else 0.45)
		"parryStart":
			a.play("parryStart")
		"parry":
			a.play("parry")
		"fire":
			a.play("bow", 1.0 + ev.charge * 0.3 if mine else 1.4, 1.0 if mine else 0.45)
		"detonate":
			if ev.count > 0:
				a.play("boom", 1.2)
		"bellPlace":
			a.play("bellPlace")
		"bellRing":
			if _bell_sounds < 3:
				_bell_sounds += 1
				a.play("bell", 1.0 if mine else 1.5 + ev.voice * 0.25, 0.9 if mine else 0.4)
		"beam":
			if ev.get("on", false):
				a.play("beamOn", 1.0 if mine else 1.3, 1.0 if mine else 0.4)
		"pulse":
			a.play("pulse", 0.8 + ev.streak * 0.15, 1.0 if mine else 0.45)
		"battuta":
			a.play("slam", 1.3 if mine else 1.6, 0.8 if mine else 0.35)
		"hit":
			if ev.kind == "status":
				if ev.get("kill", false):
					a.play("kill", 1.3)
			elif ev.kind == "weapon" or ev.kind == "dash" or ev.kind == "reflect":
				a.play("shieldHit" if ev.get("shield", false) else ("hitHeavy" if ev.get("heavy", false) else "hit"), 1.0 if mine else 1.3, 1.0 if mine else 0.55)
				if music != null:
					music.hit_note(int(ev.get("combo", 0)), not mine)
		"chord":
			if music != null:
				music.chord_stab()
		"dash":
			a.play("dash", 1.0 if mine else 1.4, 1.0 if mine else 0.4)
		"hurt":
			a.play("hurt")
		"death":
			a.play("death")
		"enemyDie":
			if ev.get("boss", false):
				a.play("bossPhase", 1.5)
			else:
				a.play("kill", 1.45 - ev.r * 0.07)
		"windup":
			a.play("windupHeavy" if ev.ai == "slammer" or ev.ai == "boss" else "windup")
		"lunge":
			a.play("lunge")
		"shoot":
			a.play("shoot")
		"slam":
			a.play("slam")
		"shield":
			a.play("shield")
		"spawn":
			a.play("spawn")
		"projHit":
			if ev.get("reflect", false) and ev.get("deflect", false):
				a.play("reflect")
			elif ev.get("deflect", false):
				a.play("deflect")
		"status":
			if ev.status == "burn":
				a.play("burn")
		"partitura":
			a.play("choose", 0.8)
			a.play("bossPhase", 2.0)
		"eventOpen":
			a.play("relic", 0.7)
		"eventDone":
			a.play("choose")
		"secretOpen":
			a.play("doors", 1.3)
		"fusion":
			a.play("relic", 1.3)
			a.play("choose")
		"reaction":
			a.play("charge", 0.8)
		"lightning":
			a.play("zap")
		"explode":
			a.play("boom")
		"pickup":
			match ev.kind:
				"note":
					a.play("note", 1.0 + rand() * 0.25)
				"relic":
					a.play("relic")
				"pile":
					a.play("coins")
				"score":
					a.play("relic", 1.2)
				"key":
					a.play("buy", 1.25)
					a.play("shieldHit", 1.3)
		"heal":
			a.play("heal")
		"roomClear":
			if music != null:
				music.fanfare()
			a.play("doors")
		"formGain":
			a.play("choose")
		"buy":
			a.play("buy")
		"denied":
			a.play("denied")
		"doorLocked":
			a.play("shieldHit", 0.6)
			a.play("denied", 0.8)
		"doorUnlock":
			a.play("shieldHit", 1.2)
			a.play("doors", 1.4)
		"fountain":
			a.play("water")
		"hazardWarn":
			if ev.kind == "pipe":
				a.play("pipeWarn")
		"hazardHit":
			a.play("pipe" if ev.kind == "pipe" else ("splash" if ev.kind == "emerge" else "slam"))
		"waveWarn":
			a.play("waveWarn")
		"waveGo":
			a.play("wave")
		"submerge", "emerge":
			a.play("splash", 1.0 if ev.type == "emerge" else 0.8)
		"summon":
			a.play("spawn", 0.8)
		"bossPhase":
			a.play("bossPhase")
		"organ":
			a.play("pulse", 0.9 if ev.get("tuned", false) else 0.6)
		"steal":
			a.play("denied", 0.8)
		"voiceFree":
			a.play("relic", 0.6)
		"toll":
			a.play("bell", 0.9)
		"pitOpen":
			a.play("slam", 0.7)
		"tune":
			a.play("parry", 0.7)
		"biome":
			a.play("bell", 0.6)
		"victory":
			if music != null:
				music.fanfare()
		"charged":
			a.play("charge")


static func _decay(list: Array, dt: float) -> Array:
	var out := []
	for o in list:
		o.life -= dt
		if o.life > 0:
			out.append(o)
	return out


## Avanza gli effetti in tempo reale (continuano anche durante l'hitstop).
func update(dt: float, w: World) -> void:
	_bell_sounds = 0
	var alive := []
	for p in parts:
		p.life -= dt
		if p.life <= 0:
			continue
		p.x += p.vx * dt
		p.y += p.vy * dt
		var k := maxf(0, 1 - p.drag * dt)
		p.vx *= k
		p.vy *= k
		alive.append(p)
	parts = alive
	for n in numbers:
		n.life -= dt
		n.y -= 26 * dt * (n.life / n.max)
	numbers = _decay(numbers, 0)
	if numbers.size() > MAX_NUMBERS:
		numbers = numbers.slice(numbers.size() - MAX_NUMBERS)
	rings = _decay(rings, dt)
	if rings.size() > MAX_RINGS:
		rings = rings.slice(rings.size() - MAX_RINGS)
	arcs = _decay(arcs, dt)
	beams = _decay(beams, dt)
	ghosts = _decay(ghosts, dt)
	bolts = _decay(bolts, dt)
	pulses = _decay(pulses, dt)
	trauma = maxf(0, trauma - dt * 1.9)
	beat_pulse = maxf(0, beat_pulse - dt * 4)
	flash_a = maxf(0, flash_a - dt * 1.4)
	fade = maxf(0, fade - dt * 3)
	if banner_life > 0:
		banner_life -= dt
	if slowmo > 0:
		slowmo -= dt
	var hp := w.player.hp
	hp_lag = maxf(hp, hp_lag - 45 * dt) if hp_lag > hp else hp
