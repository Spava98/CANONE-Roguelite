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
## Stanchezza della scossa, 0–1: sale a ogni colpo del combattimento e scende da sola. Più è alta, meno i colpi
## muovono lo schermo: il primo Accordo si sente, una raffica di Accordi lascia l'immagine ferma e leggibile.
var tired := 0.0
const TIRED_GAIN := 0.5
const TIRED_DECAY := 0.7
## Tetto della scossa dei colpi, da riposata a stanca (la scossa in pixel è 7 × trauma²: 1,75 e 0,3).
const HIT_CAP := 0.5
const HIT_CAP_TIRED := 0.2
## Accordi ravvicinati: una scritta sola che conta, invece di una pila di «ACCORDO!».
const CHORD_CHAIN := 0.7
var _chord_popup: Variant = null
var chord_run := 0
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


## Scossa dei colpi che nel combattimento arrivano a raffica (colpi, Accordi, reazioni, uccisioni): ha un tetto e
## si stanca. Parate, ferite e mosse dei boss usano `_trauma`: sono avvisi e devono sentirsi sempre.
func _hit_trauma(v: float) -> void:
	var cap := lerpf(HIT_CAP, HIT_CAP_TIRED, tired) * T.shake_scale
	trauma = maxf(trauma, minf(cap, trauma + v * (1 - 0.8 * tired) * T.shake_scale))
	tired = minf(1, tired + v * TIRED_GAIN)


func _chord_text(x: float, y: float) -> void:
	if _chord_popup != null and _chord_popup.life > 0 and _chord_popup.max - _chord_popup.life < CHORD_CHAIN and numbers.has(_chord_popup):
		chord_run += 1
		_chord_popup.merge({"x": x, "y": y, "life": _chord_popup.max, "text": "%s ×%d" % [_t("banner.chord"), chord_run]}, true)
		return
	chord_run = 1
	_popup(x, y, _t("banner.chord"), "#ffcf5c", 0.9)
	_chord_popup = numbers[-1]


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
	if audio != null and OttonaioView.note_due(w):
		# La tromba dello stampo: una nota sola, piena, e basta.
		audio.tone(349.23, 2.4, "triangle", 0.2)
		audio.tone(698.46, 2.4, "triangle", 0.06)
	if audio != null:
		for n in TrombettiereView.notes(w) + VentilabroView.notes(w) + TimpanistaView.notes(w) + FanfaraView.notes(w) + BibliotecarioView.notes(w) + RilegatoreView.notes(w) + AmanuenseView.notes(w) + PalinsestoView.notes(w) + IndiceView.notes(w) + CampanoneView.notes(w) + ContrappesoView.notes(w) + CarillonistaView.notes(w) + OrologioView.notes(w) + ScampanioView.notes(w) + SilenzioView.notes(w) + PrimaVoceView.notes(w):
			audio.tone(n[0], n[1], n[2], n[3])
	if FanfaraView.title_due(w):
		_banner(_t("banner.fanfara3"), 2.2, "#6fd6ff")
	if BibliotecarioView.title_due(w):
		_banner(_t("banner.bibliotecario3"), 2.2, "#6fd6ff")
	var title := PalinsestoView.title_due(w)
	if title != "":
		_banner(_t(title), 2.2, "#ffcf5c" if title.ends_with("3") else "#f1e6c0")
	title = CampanoneView.title_due(w)
	if title != "":
		_banner(_t(title), 2.2, "#dba070" if title.ends_with("2") else "#a9a294")
	title = OrologioView.title_due(w)
	if title != "":
		_banner(_t(title), 2.2, "#ffcf5c" if title.ends_with("3") else "#a8c0d0")
		_trauma(0.3)
		if title.ends_with("3"):
			_burst(240, 106, 40, 40, 190, 0.7, "#d0dce0", false)
	title = ScampanioView.title_due(w)
	if title != "":
		_banner(_t(title), 2.2, "#e6a648" if title.ends_with("2") else "#a8c0d0")
	title = SilenzioView.title_due(w)
	if title == "":
		title = PrimaVoceView.title_due(w)
	if title != "":
		_banner(_t(title), 2.2, "#fffaf0")
	title = IndiceView.title_due(w)
	if title != "":
		_banner(_t(title), 2.2, "#f0926c")
		_trauma(0.35)
	var active_voices := 0
	if audio != null:
		for v in w.voices:
			if v.active:
				active_voices += 1
	if audio != null and Tolls.rings_home(w):
		audio.play("bell", 0.55)
	var still := CampanoneView.silent(w)
	for ev in w.events:
		if audio != null and not still:
			_sound(w, ev, active_voices)
		if CampanoneView.effects(self, w, ev) or ContrappesoView.here(w) and ContrappesoView.effects(self, w, ev) or CarillonistaView.here(w) and CarillonistaView.effects(self, w, ev) or OrologioView.here(w) and OrologioView.effects(self, w, ev) or ScampanioView.here(w) and ScampanioView.effects(self, w, ev) or SilenzioView.here(w) and SilenzioView.effects(self, w, ev) or PrimaVoceView.here(w) and PrimaVoceView.effects(self, w, ev):
			continue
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
					_hit_trauma(0.12)
			"detonate":
				if ev.count > 0:
					_hit_trauma(0.2 + ev.count * 0.05)
			"bellPlace":
				pass # il volo lo disegna CampaneView
			"bellLand":
				_ring(ev.x, ev.y, 4, ev.r, 0.28, "#fff2c4")
				_burst(ev.x, ev.y + 2, 8, 30, 90, 0.3, "#c9b37a", true)
				_hit_trauma(0.08)
			"bellBack":
				_burst(ev.x, ev.y - 6, 10, 20, 80, 0.35, "#ffd27a", true)
			"bellRing":
				var mine: bool = ev.voice < 0
				_ring(ev.x, ev.y, 3, ev.r, 0.22, "#ffd27a" if mine else voice_color(ev.voice))
				_hit_trauma(0.06 if mine else 0.02)
			"pulse":
				var mine: bool = ev.voice < 0
				var c: String = ("#ffffff" if ev.streak >= int(w.weapon.maxStreak) else MetronomoView.color(w)) if mine else voice_color(ev.voice)
				pulses.append({"x": ev.x, "y": ev.y, "dx": ev.dx, "dy": ev.dy, "len": ev.len, "life": 0.18, "max": 0.18, "color": PixelArt.col(c), "width": 1 + mini(5, ev.streak)})
				if mine:
					_hit_trauma(0.05 * ev.streak)
			"battuta":
				_ring(ev.x, ev.y, 4, ev.r, 0.25, MetronomoView.color(w) if ev.voice < 0 else voice_color(ev.voice))
				_burst(ev.x, ev.y, 16, 60, 200, 0.3, "#bff4ff", true)
				_hit_trauma(0.35 if ev.voice < 0 else 0.1)
			"hit":
				if ev.kind == "status":
					numbers.append({"x": ev.x + rand() * 8 - 4, "y": ev.y - 8, "life": 0.45, "max": 0.45, "text": str(int(ev.damage)), "color": PixelArt.col("#ffab6b"), "scale": 1})
					_burst(ev.x, ev.y - 3, 2, 10, 40, 0.3, "#ff8a3d", true, 0, -1, 0.6)
					continue
				SilenzioEnv.strike(w, ev.x, ev.y, ev.get("heavy", false))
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
				_hit_trauma((0.34 if heavy else (0.15 if direct else 0.06)) * (1.0 if mine else 0.4))
			"chord":
				BibliotecaEnv.hear(w, ev.x, ev.y)
				_ring(ev.x, ev.y, 4, ev.r + 10, 0.32, "#ffcf5c")
				_ring(ev.x, ev.y, 2, ev.r * 0.6, 0.22, "#ffffff")
				_burst(ev.x, ev.y, roundi(lerpf(28, 10, tired)), 60, 260, 0.45, "#ffcf5c", true)
				_flash("#ffe9a8", 0.16 * (1 - tired))
				_hit_trauma(0.5)
				_chord_text(ev.x, ev.y - 20)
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
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "ottonaio":
					# Niente esplosione: lascia cadere le mani e cammina verso lo stampo.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y, 16, 10, 60, 0.9, "#ffb040", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "trombettiere":
					# Resta in piedi: raddrizza la tromba e suona l'alt.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y - 14, 18, 15, 80, 0.8, "#f1e6c0", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "ventilabro":
					# Nessuna esplosione: prende l'ultimo fiato, e lo tiene.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y, 14, 10, 60, 0.9, "#e6ae78", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "timpanista":
					# Nessuna esplosione: smette di battere.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y - 10, 14, 10, 60, 0.9, "#e6c79a", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "bibliotecario":
					# Nessuna esplosione: la sala tace.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y - 24, 14, 10, 60, 0.9, "#f1e6c0", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "palinsesto":
					# Nessuna esplosione: l'inchiostro scivola via.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y, 14, 10, 60, 0.9, "#ffcf5c", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "amanuense":
					# Nessuna esplosione: gli cade la penna.
					slowmo = 0.5
					_trauma(0.15)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "contrappeso":
					# Non esplode: si va a posare (ContrappesoView.draw_death).
					_burst(ev.x, ev.y, 16, 20, 110, 0.6, "#a39c8c", false)
					_trauma(0.35)
					slowmo = 0.5
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id in ["silenzio", "prima_voce"]:
					# Non esplode niente: scende l'ultima linea (SilenzioView), o viene a cantare con te (PrimaVoceView).
					slowmo = 0.5
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "scampanio":
					# Non esplode: si siede (ScampanioView.draw_death).
					_burst(ev.x, ev.y - 20, 12, 20, 90, 0.6, "#dcae50", false)
					_trauma(0.2)
					slowmo = 0.5
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "orologio":
					# Non esplode: si ferma tutto (OrologioView.draw_death).
					_trauma(0.2)
					slowmo = 0.5
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "carillonista":
					# Non esplode: ha ancora il suo Motivo da finire (CarillonistaView.draw_death).
					_burst(ev.x, ev.y - 10, 14, 20, 110, 0.6, "#f6d888", false)
					_trauma(0.3)
					slowmo = 0.5
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "campanone":
					# Nessuna esplosione: le corde scendono a riprenderla.
					slowmo = 0.5
					_trauma(0.3)
					_burst(ev.x, ev.y, 14, 10, 60, 0.9, "#a9a294", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "indice":
					# Nessuna esplosione: cerca ancora qualcuno da indicare.
					slowmo = 0.5
					_trauma(0.2)
					_burst(ev.x, ev.y - 24, 14, 10, 60, 0.9, "#f1e6c0", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "rilegatore":
					# Nessuna esplosione: il filo si sfila.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y - 10, 14, 10, 60, 0.9, "#f1e6c0", false)
					continue
				if ev.get("boss", false) and w.boss != null and w.boss.boss.id == "fanfara":
					# Nessuna esplosione: marcia fino al centro della piazza e dà l'alt.
					slowmo = 0.5
					_trauma(0.25)
					_burst(ev.x, ev.y - 10, 14, 10, 60, 0.9, "#e6c79a", false)
					continue
				if ev.get("boss", false):
					slowmo = 1.6
					_trauma(1)
					_flash("#ffffff", 0.6)
					_burst(ev.x, ev.y, 120, 40, 360, 1.2, ev.color, true)
					_burst(ev.x, ev.y, 60, 20, 200, 1.4, "#ffcf5c", true)
					for i in 4:
						_ring(ev.x, ev.y, 10 + i * 10, 80 + i * 40, 0.5 + i * 0.15, "#ffcf5c" if i % 2 else "#7fb0ff")
					continue
				if SilenzioEnv.here(w):
					# Si sfanno in righe (SilenzioEnv.draw_death): niente scoppio.
					_burst(ev.x, ev.y, 6, 10, 50, 0.6, "#d8d4c8", false)
					_hit_trauma(0.1 + ev.r * 0.02)
					continue
				_burst(ev.x, ev.y, roundi(10 + ev.r * 1.6), 40, 200 + ev.r * 8, 0.4, ev.color, true)
				_burst(ev.x, ev.y, 5, 20, 80, 0.5, "#ffffff", false)
				_ring(ev.x, ev.y, ev.r, ev.r * 3 + 6, 0.2, ev.color)
				_hit_trauma(0.1 + ev.r * 0.02)
			"slam":
				_ring(ev.x, ev.y, 6, ev.r + 4, 0.26, "#ffb347")
				_burst(ev.x, ev.y, 20, 40, 200, 0.4, "#d8b27a", false)
				_trauma(0.45)
			"bandRun":
				_trauma(0.3)
				_burst(ev.x, ev.y + 8, 14, 20, 110, 0.4, "#b8a48c", false)
			"bassDrum":
				_ring(ev.x, ev.y - 8, 8, 60 if ev.strong else 30, 0.25, "#ffe9a0")
				_trauma(0.35 if ev.strong else 0.12)
			"bandListen":
				_ring(ev.x, ev.y - 10, 30, 8, 0.4, "#6fd6ff")
				numbers.append({"x": ev.x, "y": ev.y - 44, "life": 0.9, "max": 0.9, "text": _t("banner.listen"), "color": PixelArt.col("#6fd6ff"), "scale": 1})
			"lastCall":
				_burst(ev.x, ev.y - 8, 8, 30, 120, 0.3, "#ffcf5c", true)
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
				_hit_trauma(0.2)
			"lightning":
				bolts.append({"pts": (ev.pts as Array).duplicate(), "life": 0.2, "max": 0.2})
				var pts: Array = ev.pts
				for i in range(2, pts.size(), 2):
					_burst(pts[i], pts[i + 1], 6, 30, 140, 0.25, "#fff27a", true)
				_flash("#fff6c0", 0.06 * (1 - tired))
				_hit_trauma(0.14)
			"explode":
				_ring(ev.x, ev.y, 3, ev.r, 0.24, "#ffcf5c")
				_burst(ev.x, ev.y, 18, 40, 200, 0.4, "#ffb347", true)
				_hit_trauma(0.25)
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
				elif ev.kind == "reliquary":
					_banner(_t("banner.reliquary"), 1.8, "#8affc8")
				elif ev.kind == "offering":
					_banner(_t("banner.offering"), 1.4, "#ffa95c")
				elif ev.kind == "meet" and w.meeting != null:
					_banner(_t("banner.meet." + w.meeting.who), 1.8, MeetingView.NAMES[w.meeting.who])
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
			"ambush":
				_banner(_t("banner.ambush"), 1.6, "#ff6b6b")
				_trauma(0.5)
			"meetTalk":
				banner_life = 0.0  # La battuta prende il posto della scritta d'ingresso.
			"bookWrong":
				_burst(ev.x, ev.y - 28, 16, 20, 90, 0.5, "#8a7f70", false)
				_trauma(0.25)
			"bookNote":
				_popup(ev.x, ev.y - 40, "~", "#ffe9a0", 0.7)
			"ringPass":
				_popup(ev.x, ev.y - 22, "%d/%d" % [ev.n, Meeting.RINGS], "#ffcf5c", 0.8)
				_burst(ev.x, ev.y, 10, 20, 90, 0.4, "#ffcf5c", true)
			"met":
				banner_life = 0.0
				_ring(ev.x, ev.y - 16, 6, 60, 0.7, MeetingView.NAMES[ev.who])
				_burst(ev.x, ev.y - 16, 30, 30, 130, 0.8, "#ffe9a0", true, 0, -1, 1.0)
			"caseOpen":
				_ring(ev.x, ev.y - 10, 4, 44, 0.45, "#8affc8")
				_burst(ev.x, ev.y - 10, 30, 30, 150, 0.6, "#ffe08a", true)
			"offering":
				_burst(ev.x, ev.y - 16, 12, 20, 90, 0.4, "#ffd27a", true)
				if ev.gift == "relic":
					_ring(ev.x, ev.y - 10, 4, 50, 0.5, "#ffa95c")
					_burst(ev.x, ev.y - 10, 30, 30, 150, 0.6, "#ffe08a", true)
				elif ev.gift == "key":
					_popup(ev.x, ev.y - 42, _t("popup.key"), "#ffcf5c")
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
				if hk == "passo" or hk == "copia":
					_burst(ev.x, ev.y, 4 if hk == "passo" else 8, 20, 80, 0.3, "#26305a", false, 0, -1, 1)
					_trauma(0.02 if hk == "passo" else 0.1)
				elif hk in PalinsestoView.INK_KINDS:
					# Inchiostro: solo la goccia schizza; pagine e parole passano a decine.
					if hk == "blot":
						_burst(ev.x, ev.y, 6, 20, 80, 0.3, "#3a3f5e", false, 0, -1, 1)
						_trauma(0.06)
					elif hk == "blade":
						_trauma(0.2)
					continue
				if hk in IndiceView.KINDS:
					if hk == "timbro":
						_burst(ev.x, ev.y, 8, 20, 90, 0.3, "#a02c3c", false)
						_trauma(0.08)
					elif hk == "scheda":
						_burst(ev.x, ev.y, 10, 30, 120, 0.4, "#f1e6c0", false)
						_trauma(0.08)
					elif hk == "vietato":
						_trauma(0.1)
					continue
				if hk == "melt" or hk == "pour":
					_burst(ev.x, ev.y, 8, 20, 90, 0.4, "#ffb040", true, 0, -1, 1.2)
					_trauma(0.08)
					continue
				if hk == "cane":
					_burst(ev.x, ev.y, 16, 30, 130, 0.45, "#ffb040", true, 0, -1, 1.2)
					_trauma(0.18)
					continue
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
				if ev.get("banner") in ["banner.bibliotecario2", "banner.bibliotecario3"]:
					# Niente scoppio: è uno che abbassa la voce. Il titolo dell'ultima fase aspetta il primo cassetto.
					slowmo = 0.5
					_trauma(0.3)
					if ev.banner == "banner.bibliotecario2":
						_banner(_t(ev.banner), 2.2, "#b090e0")
					continue
				if ev.get("banner") in ["banner.palinsesto2", "banner.palinsesto3"]:
					# Lo raschiano ancora: niente scoppio. I titoli aspettano (PalinsestoView.title_due).
					slowmo = 0.5
					_trauma(0.25)
					continue
				if ContrappesoView.here(w):
					# Si spezza una fascia: niente scoppio, solo il titolo.
					slowmo = 0.5
					_trauma(0.3)
					_banner(_t(ev.banner), 2.2, "#cdc5b0")
					continue
				if OrologioView.here(w) or ScampanioView.here(w) or SilenzioView.here(w) and (SilenzioView.boss(w) != null or PrimaVoceView.here(w)):
					# Il titolo arriva a metà del cambio (OrologioView.title_due).
					slowmo = 0.5
					_trauma(0.25)
					continue
				if CarillonistaView.here(w):
					slowmo = 0.5
					_trauma(0.35)
					_banner(_t(ev.banner), 2.2, "#e07a50")
					continue
				if CampanoneView.here(w):
					# Niente scoppio: il titolo arriva con lo schianto, o quando finisce il silenzio (CampanoneView.title_due).
					slowmo = 0.4
					_trauma(0.3)
					continue
				if ev.get("banner") in ["banner.indice2", "banner.indice3"]:
					# Niente scoppio: sfoglia, e il titolo arriva con la X (IndiceView.title_due).
					slowmo = 0.5
					_trauma(0.25)
					continue
				if ev.get("banner") in ["banner.rilegatore2", "banner.amanuense2"]:
					# Il rocchetto è vuoto, il calamaio anche: niente scoppio, solo il titolo.
					slowmo = 0.5
					_trauma(0.25)
					_banner(_t(ev.banner), 2.2, "#f1e6c0")
					continue
				if ev.get("banner") == "banner.fanfara3":
					# La banda si scioglie: niente scoppio, il titolo arriva quando sono caduti tutti.
					slowmo = 0.5
					_flash("#6fd6ff", 0.2)
					_trauma(0.4)
					continue
				slowmo = 1.1
				_flash("#6fd6ff", 0.5)
				_trauma(1)
				if ev.get("banner") != null:
					_banner(_t(ev.banner), 2.2, "#6fd6ff")
				for i in 3:
					_ring(ev.x, ev.y, 10, 120 + i * 60, 0.6 + i * 0.2, "#6fd6ff")
			"breathOut":
				_trauma(0.7 if ev.get("strong", false) else 0.2)
				_ring(ev.x, ev.y, 20, 260 if ev.get("strong", false) else 120, 0.5, "#fff6d8")
			"gulp":
				_ring(ev.x, ev.y, 16, 4, 0.2, "#6fd6ff" if ev.tuned else "#e6c79a")
			"shelterDust":
				_burst(ev.x, ev.y - 14, 34, 10, 90, 0.7, "#b4924c", false)
				_burst(ev.x, ev.y, 16, 10, 60, 0.9, "#e6c79a", false)
			"caneDown":
				OttonaioView.cane_gone(w, ev.x, ev.y)
				_burst(ev.x, ev.y, 8, 15, 60, 0.4, "#69666c", false)
			"quench":
				_burst(ev.x, ev.y - 46, 40, 40, 190, 0.7, "#c9f0dc", false, 0, -1, 2.0)
				_ring(ev.x, ev.y - 20, 8, 150, 0.7, "#b4bcd0")
				_trauma(0.15)
			"jet":
				_trauma(0.12)
			"drum":
				if ev.tuned:
					_ring(ev.x, ev.y, 6, 34, 0.35, "#6fd6ff")
					_burst(ev.x, ev.y - 4, 14, 30, 130, 0.4, "#6fd6ff", true)
				else:
					_ring(ev.x, ev.y, 8, 30, 0.2, "#ffe9a0")
					_burst(ev.x, ev.y - 4, 10, 30, 110, 0.35, "#d8b27a", false)
					_trauma(0.3)
			"drumGround":
				_burst(ev.x, ev.y + 8, 16, 40, 160, 0.4, "#d8b27a", false)
				for i in 6:
					# I bulloni saltano dalla lamiera.
					_burst(lerpf(w.ax0 + 20, w.ax1 - 20, rand()), lerpf(w.ay0 + 30, w.ay1 - 10, rand()), 2, 20, 60, 0.35, "#dabe74", false, 0, -1, 1.2)
				_trauma(0.35)
			"drumRoll":
				_trauma(0.1 + 0.06 * int(ev.n))
			"boilerVent":
				_burst(ev.x, ev.y - 34, 30, 30, 140, 0.8, "#c9d6dc", false, 0, -1, 1.6)
			"tempoLost":
				_popup(ev.x, ev.y - 50, _t("banner.tempo"), "#6fd6ff", 1.1)
				_ring(ev.x, ev.y, 6, 60, 0.4, "#6fd6ff")
				_trauma(0.3)
			"breathBreak":
				_popup(ev.x, ev.y - 50, _t("banner.breath"), "#6fd6ff", 1.1)
				_burst(ev.x, ev.y - 20, 30, 40, 180, 0.6, "#c9f0dc", false)
				for i in 2:
					_ring(ev.x, ev.y - 16, 6, 40 + i * 26, 0.4 + i * 0.15, "#6fd6ff")
				_trauma(0.3)
			"organ":
				_ring(ev.x, ev.y - 10, 4, 18, 0.25, "#6fd6ff" if ev.get("tuned", false) else "#ffb85c")
			"steal":
				_popup(ev.x, ev.y - 16, _t("banner.steal"), "#b090ff", 0.9)
				_ring(ev.x, ev.y, 18, 4, 0.3, "#b090ff")
			"librarianMute":
				_ring(ev.x, ev.y - 20, 40, 6, 0.4, "#b090e0")
				_ring(ev.x, ev.y - 20, 30, 4, 0.55, "#c9bcf0")
				_burst(ev.x, ev.y - 36, 12, 10, 50, 0.6, "#f1e6c0", false)
				_trauma(0.12)
			"stitch":
				_burst(ev.x, ev.y, 7, 20, 80, 0.3, "#f1e6c0", false)
				_trauma(0.08)
			"knot":
				_ring(ev.x, ev.y, 3, 18, 0.35, "#6fd6ff")
				_burst(ev.x, ev.y, 8, 20, 90, 0.4, "#6fd6ff", true)
			"stitchPull", "webPull":
				_trauma(0.16 if ev.type == "stitchPull" else 0.28)
			"noteRead":
				_ring(ev.x, ev.y, 3, 20, 0.35, "#6fd6ff")
				_burst(ev.x, ev.y, 8, 20, 90, 0.4, "#6fd6ff", true)
			"bossRead":
				_ring(ev.x, ev.y - 20, 10, 90, 0.7, "#6fd6ff")
				_flash("#6fd6ff", 0.15)
			"copyNote":
				_burst(ev.x + 6, ev.y - 20, 4, 10, 40, 0.3, "#465490", false)
			"inkStain":
				_burst(ev.x, ev.y - 14, 26, 30, 140, 0.6, "#26305a", false, 0, -1, 1)
				_ring(ev.x, ev.y - 10, 6, 40, 0.35, "#6fd6ff")
				_trauma(0.3)
			"noteGiven":
				_ring(ev.x, ev.y - 60, 6, 80, 0.7, "#ffcf5c")
				_burst(ev.px, ev.py - 10, 10, 20, 90, 0.4, "#ffe9a0", true)
				_flash("#ffcf5c", 0.12)
			"noteLost":
				_ring(ev.x, ev.y - 60, 14, 3, 0.3, "#8ea4c4")
			"voiceFaded":
				_burst(ev.x, ev.y - 8, 10, 20, 80, 0.4, "#f1e6c0", false)
			"voicesSewn":
				for sewn in w.voices:
					if sewn.active:
						_ring(sewn.x, sewn.y - 8, 16, 4, 0.3, "#f1e6c0")
			"tangled":
				_ring(ev.x, ev.y - 6, 44, 8, 0.35, "#f1e6c0")
				_trauma(0.1)
			"seize":
				_ring(ev.tx, ev.ty - 6, 22, 6, 0.35, "#6fd6ff")
			"bookHit":
				_burst(ev.x, ev.y - 8, 10, 30, 120, 0.35, "#f1e6c0", false)
				_ring(ev.x, ev.y - 6, 4, 16, 0.2, "#d2f4ff")
				_trauma(0.12)
			"bookOpen":
				_ring(ev.x, ev.y - 6, 4, 34 if ev.broken else 24, 0.4, "#6fd6ff")
				_burst(ev.x, ev.y - 8, 26 if ev.broken else 10, 30, 150, 0.6, "#6fd6ff", true)
				if ev.broken:
					_burst(ev.x, ev.y - 8, 18, 20, 110, 0.8, "#f1e6c0", false)
					_trauma(0.35)
				if ev.voice >= 0:
					_popup(ev.x, ev.y - 26, _t("banner.free"), "#f1e6c0", 0.9)
			"outcry":
				_ring(ev.x, ev.y - 20, 6, 50, 0.4, "#6fd6ff")
				_trauma(0.12)
			"voiceFree":
				_popup(ev.x, ev.y - 16, _t("banner.free"), "#f1e6c0", 0.9)
				_ring(ev.x, ev.y, 4, 26, 0.35, "#f1e6c0")
			"toll":
				_trauma(0.25)
			"pitOpen":
				_trauma(0.3)
				_burst(ev.x, ev.y, 14, 20, 90, 0.5, "#64544a", false)
			"countdown":
				if ev.get("win", false):
					_banner(_t("banner.countdownWin"), 1.4, "#ffcf5c")
				else:
					_banner(_t("banner.countdownLost"), 1.6, "#ff5a7a")
			"hiddenNote":
				_ring(ev.x, ev.y, 3, 16, 0.35, "#ffe9a0")
			"nameVoice":
				_ring(ev.x, ev.y, 4, 26, 0.35, "#f1e6c0")
				if ev.on:
					_popup(ev.x, ev.y - 16, _t("banner.name"), "#f1e6c0", 0.9)
			"spared":
				_ring(ev.x, ev.y - 20, 5, 34, 0.7, "#ffe9a0")
				_burst(ev.x, ev.y - 20, 12, 10, 40, 0.8, "#ffcf5c", true)
			"rested":
				_ring(ev.x, ev.y, 16, 5, 0.3, "#ffcf5c")
			"encore":
				_ring(ev.x, ev.y, 4, 14, 0.25, voice_color(ev.voice))
			"goldOn":
				_ring(ev.x, ev.y - 2, 3, 14, 0.25, "#ffcf5c")
			"goldAnswer":
				_ring(ev.x, ev.y - 2, 5, 28, 0.35, "#6fd6ff")
				_burst(ev.x, ev.y - 2, 12, 25, 100, 0.45, "#ffcf5c", true)
			"goldOff":
				_burst(ev.x, ev.y - 2, 5, 8, 30, 0.4, "#8c8a86", false)
			"tune":
				_popup(ev.x, ev.y - 30, _t("banner.tune"), "#6fd6ff", 0.8)
				_ring(ev.x, ev.y - 10, 20, 6, 0.3, "#6fd6ff")
			"passage":
				# Il pavimento si apre: polvere, un cerchio di luce del bioma di sotto e il suo nome.
				var pc: String = Passages.color(ev.to)
				_ring(ev.x, ev.y, 6, 60, 0.6, pc)
				_ring(ev.x, ev.y, 2, 90, 0.9, pc)
				_burst(ev.x, ev.y, 34, 30, 150, 0.7, "#8a7f70", false, 0, -1, 2.4)
				_burst(ev.x, ev.y, 20, 20, 90, 1.0, pc, true, 0, -1, 1.0)
				_banner(_t("passage.%s.name" % ev.to), 2.2, pc)
				_trauma(0.45)
			"dive":
				# L'entrata: acqua nella pozza e nella Canna Maestra, pagine, faville della campana; nella Pausa niente schizza, è il buio che si chiude.
				var dc: String = Passages.color(ev.to)
				if ev.to == "silenzio":
					_ring(ev.x, ev.y, 46, 2, 0.4, dc)
				else:
					var spray: String = {"navata": "#c9f0dc", "canneto": "#9fe6ee", "biblioteca": "#f1e6c0"}.get(ev.to, dc)
					_burst(ev.x, ev.y, 26, 40, 130, 0.55, spray, false, 0, -1, 1.0)
					_burst(ev.x, ev.y, 12, 20, 80, 0.6, dc, true, 0, -1, 1.3)
					_ring(ev.x, ev.y, 4, 34, 0.45, dc)
				_trauma(0.22)
			"descend":
				_ring(ev.x, ev.y, 40, 4, 0.5, Passages.color(ev.to))
			"biome":
				# Dopo una discesa il nome l'ha già detto la scena (view/descent_scene.gd): qui resta il giro da capo.
				if ev.has("from"):
					continue
				_banner(_t("hud.biome.%s" % ev.biome), 2.2, "#f1e6c0")
			"victory":
				_banner(_t("banner.victory"), 3, "#ffcf5c")
			"charged":
				_ring(ev.x, ev.y, 16, 4, 0.25, "#ffffff")

	# Scie dello scatto: una sagoma per tick, per il giocatore e per ogni Voce.
	var p := w.player
	if p.state == "dash":
		ghosts.append({"x": p.x, "y": p.y, "face": Facing.side(p), "dir": Facing.row(p), "life": 0.22, "max": 0.22, "color": PixelArt.col("#ffab6b" if w.dash_strike != null else "#f1e6c0")})
	for i in w.voices.size():
		var v = w.voices[i]
		if v.active and v.dashing:
			ghosts.append({"x": v.x, "y": v.y, "face": Facing.side(v), "dir": Facing.row(v), "life": 0.18, "max": 0.18, "color": PixelArt.col(voice_color(i))})


## Effetti sonori e musica di un evento (gli stessi di fx.ts).
func _sound(w: World, ev: Dictionary, active_voices: int) -> void:
	var a := audio
	var mine: bool = ev.get("voice", -1) < 0
	if SilenzioEnv.hushes(w, ev):
		return
	match ev.type:
		"beat":
			if music != null:
				music.set_context(w.biome.id, (w.boss.boss.phase if w.boss.boss != null else 1) if w.boss != null and not w.boss.dead else 0)
				if w.mode != "hub" and not VentilabroView.hushed(w) and not TimpanistaView.hushed(w) and not FanfaraView.hushed(w) and not BibliotecarioView.hushed(w) and not RilegatoreView.hushed(w) and not AmanuenseView.hushed(w) and not IndiceView.hushed(w) and not CampanoneView.hushed(w) and not ContrappesoView.hushed(w) and not CarillonistaView.hushed(w) and not OrologioView.hushed(w) and not ScampanioView.hushed(w) and not SilenzioView.hushed(w) and not PrimaVoceView.hushed(w): # nel Sagrato c'è l'inno, lontano
					music.on_beat(int(ev.n), ev.half, active_voices, 2 if w.boss != null else (0 if w.cleared else 1))
		"swing":
			a.play("swingHeavy" if ev.get("heavy", false) else "swing", 1.0 if mine else 1.3, 1.0 if mine else 0.45)
		"parryStart":
			a.play("parryStart")
		"parry":
			a.play("parry")
		"fire":
			# Arpeggio: ogni nota è più acuta della precedente (terza, quinta, ottava).
			var pitch: float = [1.0, 1.25, 1.5, 2.0][mini(int(ev.get("step", 0)), 3)]
			a.play("harp", pitch if mine else pitch * 1.5, 1.0 if mine else 0.4)
		"detonate":
			if ev.count > 0:
				a.play("boom", 1.2)
		"bellPlace":
			a.play("bellPlace")
		"bellLand":
			a.play("bell", 0.8)
		"bellBack":
			a.play("bellBack")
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
				a.play("bossPhase", 0.7 if w.boss != null and w.boss.boss.id in ["ottonaio", "trombettiere", "ventilabro", "timpanista", "fanfara", "bibliotecario"] else 1.5, 0.6 if w.boss != null and w.boss.boss.id in ["ottonaio", "trombettiere", "ventilabro", "timpanista", "fanfara", "bibliotecario"] else 1.0)
			else:
				a.play("kill", 1.45 - ev.r * 0.07)
				if w.biome_index == 3:
					a.play("bell", 0.62 - ev.r * 0.02, 0.35)  # Campanile: chi muore è un rintocco basso che se ne va.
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
		"ambush":
			a.play("doors", 0.7)
			a.play("denied", 0.7)
		"meetTalk":
			a.play("choose", 0.8, 0.5)
		"bookWrong":
			a.play("doors", 0.8)
			a.play("denied", 0.7)
		"bookNote":
			for i in MeetingView.SONG.size():
				a.tone(MeetingView.SONG[i], SagratoView.CHORD_DUR, "triangle", 0.1, i * 0.22)
		"ringPass":
			a.play("parry", 0.9 + 0.15 * ev.n)
		"ringMiss":
			a.play("denied", 0.6)
		"met":
			var chord: Array = SagratoView.CHORDS[ev.who]
			for i in chord.size():
				a.tone(chord[i], SagratoView.CHORD_DUR, "triangle", 0.12, i * 0.14)
		"caseOpen":
			a.play("shieldHit", 1.4)
			a.play("doors", 1.3)
		"offering":
			a.play("coins")
			if ev.gift == "relic":
				a.play("choose")
			elif ev.gift == "key":
				a.play("shieldHit", 1.3)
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
		"passage":
			a.play("doors", 0.55)
			a.play("slam", 0.6)
		"descend":
			a.play("choose", 0.7)
		"dive":
			# Nel Sagrato il tonfo lo fa la pozza (SagratoView._dive).
			if ev.to == "canneto":
				a.play("splash", 0.8)
			elif ev.to == "campanile":
				a.play("bell", 0.6)
			elif ev.to != "navata":
				a.play("dash", 0.6)
		"hazardWarn":
			if ev.kind == "pipe":
				a.play("pipeWarn")
		"hazardHit":
			if ev.kind == "clapper":
				a.play("slam", 0.7)
				return
			if ev.kind in PalinsestoView.INK_KINDS or ev.kind == "passo" or ev.kind in IndiceView.KINDS:
				return
			a.play("pipe" if ev.kind in ["pipe", "cane"] else ("splash" if ev.kind == "emerge" else "slam"))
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
		"quench":
			a.play("splash", 0.6)
		"drumGround":
			a.play("slam", 0.7, 0.5)
		"boilerVent":
			a.play("splash", 1.3, 0.5)
		"tempoLost":
			a.play("denied", 0.7)
		"breathBreak":
			a.play("denied", 0.7)
		"organ":
			a.play("pulse", 0.9 if ev.get("tuned", false) else 0.6)
		"steal":
			a.play("denied", 0.8)
		"voiceFree":
			a.play("relic", 0.6)
		"toll":
			a.play("bell", 0.6 if CampanoneView.here(w) else 0.9)  # La campana grande suona una quinta più giù.
		"pitOpen":
			a.play("slam", 0.7)
		"tune":
			a.play("parry", 0.7)
		"hiddenNote":
			match ev.id:
				"muro":
					a.play("bell", [1.0, 1.25, 1.12, 1.5][ev.n], ev.vol)
				"ora":
					a.play("bell", 0.75, ev.vol)
				"giro":
					a.play("parry", 0.7 + 0.1 * ev.n, ev.vol)
				_:
					a.play("pulse", 1.0 + 0.06 * ev.n, ev.vol * 0.5)
		"hiddenWrong":
			a.play("denied", 0.8)
		"spared":
			a.play("bell", 1.5, 0.8)
		"goldOn":
			a.tone(1174.66, 0.5, "sine", 0.05)
		"goldAnswer":
			for q in [587.33, 739.99, 880.0]:
				a.tone(q, 0.7, "sine", 0.07)
		"rested":
			a.play("charge", 1.2, 0.5)
		"nameVoice":
			a.play("relic" if ev.on else "denied", 0.7)
		"biome":
			a.play("bell", 0.6)
		"victory":
			if music != null:
				music.fanfare(true)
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
	# Nel Campanile capovolto schegge e scintille salgono finché si combatte.
	var lift := 150.0 * dt if CampanileEnv.lifts(w) else 0.0
	for p in parts:
		p.life -= dt
		if p.life <= 0:
			continue
		p.x += p.vx * dt
		p.y += p.vy * dt
		var k := maxf(0, 1 - p.drag * dt)
		p.vx *= k
		p.vy = p.vy * k - lift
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
	tired = maxf(0, tired - dt * TIRED_DECAY)
	beat_pulse = maxf(0, beat_pulse - dt * 4)
	flash_a = maxf(0, flash_a - dt * 1.4)
	fade = maxf(0, fade - dt * 3)
	if banner_life > 0:
		banner_life -= dt
	if slowmo > 0:
		slowmo -= dt
	var hp := w.player.hp
	hp_lag = maxf(hp, hp_lag - 45 * dt) if hp_lag > hp else hp
